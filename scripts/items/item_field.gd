class_name ItemField
extends Node3D
## All item places of a map. The places are fixed, but what lies there is drawn by lot every time.

signal taken(place: Place, car: Car, kind: String)
signal appeared(place: Place)
signal removed(place: Place)

class Place:
	var at: Vector3  ## The middle of the pad.
	var height: float = 0.0  ## Extra height of the item above its pad.
	var kind: String = ""
	var ammo: int = 0  ## 0 means the normal amount.
	var wait: float = 0.0
	var life: float = INF  ## Only dropped items disappear.
	var dropped: bool = false

	func item_spot() -> Vector3:
		return at + Vector3.UP * height

var places: Array[Place] = []
var offers: Dictionary = {}  ## Cars that stand at an item they can only take with the swap key.
var luck := RandomNumberGenerator.new()

var _held: Dictionary = {}


func _init(spots: Array) -> void:
	for spot: Array in spots:
		var place := Place.new()
		place.at = Vector3(spot[0], spot[2], spot[1])
		place.height = spot[3] if spot.size() > 3 else 0.0
		places.append(place)
	set_physics_process(false)


## Fills every place. Before this, all pads are empty.
func start() -> void:
	set_physics_process(true)
	for place in places:
		_fill(place)


func watch(car: Car) -> void:
	car.health.destroyed.connect(func(_attacker: Car) -> void: _drop_from(car))


func count(kind: String) -> int:
	return places.reduce(func(total: int, place: Place) -> int: return total + int(place.kind == kind), 0)


## Draws a kind by its weight. The limits of data/items.json always hold.
func draw_kind() -> String:
	var rules := Rules.read("items")
	for kind: String in rules["min_on_map"]:
		if count(kind) < int(rules["min_on_map"][kind]):
			return kind
	var total := 0.0
	var allowed := {}
	for kind: String in Items.kinds():
		if count(kind) < int(rules["max_on_map"].get(kind, places.size())):
			allowed[kind] = float(Items.info(kind)["weight"])
			total += allowed[kind]
	var pick := luck.randf() * total
	for kind: String in allowed:
		pick -= allowed[kind]
		if pick <= 0.0:
			return kind
	return allowed.keys()[-1]


func _physics_process(delta: float) -> void:
	offers.clear()
	for place in places.duplicate():
		if place.kind.is_empty():
			place.wait -= delta
			if place.wait <= 0.0:
				_fill(place)
			continue
		place.life -= delta
		if place.life <= 0.0:
			_remove(place)
			continue
		for car: Car in get_tree().get_nodes_in_group(&"cars"):
			if car.collects_items and car.health.alive and _touches(car, place) and _give(place, car):
				break
	for car: Car in get_tree().get_nodes_in_group(&"cars"):
		_held[car] = car.input.swap
	for car: Variant in _held.keys():
		if not is_instance_valid(car):
			_held.erase(car)


func _touches(car: Car, place: Place) -> bool:
	var offset := car.global_position + Vector3.UP * 0.7 - place.item_spot()
	return Vector2(offset.x, offset.z).length() < Items.rule("pickup_radius") and offset.y > -2.2 and offset.y < 2.0


## Returns true when the car got the item.
func _give(place: Place, car: Car) -> bool:
	var kind := place.kind
	if car.slots.take(kind, place.ammo):
		_empty(place)
		taken.emit(place, car, kind)
		_keep_minimum(place)
		return true
	if not car.slots.needs_swap(kind):
		return false
	offers[car] = kind
	if car.input.swap and not _held.get(car, false):
		var old := car.slots.swap(kind, place.ammo)
		place.kind = old[0]
		place.ammo = old[1]
		taken.emit(place, car, kind)
		appeared.emit(place)
		return true
	return false


func _fill(place: Place) -> void:
	place.kind = ""
	place.kind = draw_kind()
	place.ammo = 0
	appeared.emit(place)


func _empty(place: Place) -> void:
	place.kind = ""
	if place.dropped:
		_remove(place)
	else:
		place.wait = Items.rule("respawn_time")


func _remove(place: Place) -> void:
	places.erase(place)
	removed.emit(place)


## The last Repair Kit was taken: another place, away from every car, gets one at once.
func _keep_minimum(last: Place) -> void:
	var least: Dictionary = Rules.read("items")["min_on_map"]
	for kind: String in least:
		if count(kind) >= int(least[kind]):
			continue
		var options := places.filter(func(place: Place) -> bool: return place != last and not place.dropped and _nearest_car(place) > Items.rule("refill_distance"))
		if options.is_empty():
			options = places.filter(func(place: Place) -> bool: return place != last and not place.dropped)
		if options.is_empty():
			continue
		var chosen: Place = options[luck.randi() % options.size()]
		chosen.kind = kind
		chosen.ammo = 0
		appeared.emit(chosen)


func _nearest_car(place: Place) -> float:
	var best := INF
	for car: Car in get_tree().get_nodes_in_group(&"cars"):
		best = minf(best, car.global_position.distance_to(place.at))
	return best


## A destroyed car leaves one item behind for a short time.
func _drop_from(car: Car) -> void:
	var query := PhysicsRayQueryParameters3D.create(car.global_position + Vector3.UP, car.global_position + Vector3.DOWN * 12.0, 1)
	var ground := get_world_3d().direct_space_state.intersect_ray(query)
	if ground.is_empty() or ground.normal.y < 0.7:
		return
	var place := Place.new()
	place.at = ground.position
	place.dropped = true
	place.life = Items.rule("drop_time")
	place.kind = draw_kind()
	places.append(place)
	appeared.emit(place)
