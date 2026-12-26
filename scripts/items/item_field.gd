class_name ItemField
extends Node3D
## All item places of a map. The places are fixed, but what lies there is drawn by lot every time.
## Items never appear anywhere else.

signal taken(place: Place, car: Car, kind: String)
signal appeared(place: Place)

class Place:
	var at: Vector3  ## The middle of the pad.
	var height: float = 0.0  ## Extra height of the item above its pad.
	var kind: String = ""
	var wait: float = 0.0

	func item_spot() -> Vector3:
		return at + Vector3.UP * height

const NEAR := 5.0  ## Larger than any pickup radius.

var places: Array[Place] = []
var luck := RandomNumberGenerator.new()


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


func count(kind: String) -> int:
	return places.reduce(func(total: int, place: Place) -> int: return total + int(place.kind == kind), 0)


## Draws a kind by its weight. The limits of data/items.json always hold.
func draw_kind() -> String:
	var rules := Rules.read("items")
	for kind: String in rules["min_on_map"]:
		if count(kind) < _least(kind):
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
	var cars := get_tree().get_nodes_in_group(&"cars").filter(func(car: Car) -> bool: return car.collects_items and car.health.alive)
	for place in places:
		if place.kind.is_empty():
			place.wait -= delta
			if place.wait <= 0.0:
				_fill(place)
			continue
		for car: Car in cars:
			if _touches(car, place) and car.slot.take(place.kind):
				_empty(place, car)
				break


func _touches(car: Car, place: Place) -> bool:
	var offset := car.global_position - place.at
	# Almost every car is far away, so this comes before everything else.
	if absf(offset.x) > NEAR or absf(offset.z) > NEAR:
		return false
	var above := offset.y + 0.7 - place.height
	return Vector2(offset.x, offset.z).length() < Items.rule("pickup_radius") and above > -2.2 and above < 2.0


func _fill(place: Place) -> void:
	place.kind = ""
	place.kind = draw_kind()
	appeared.emit(place)


func _empty(place: Place, car: Car) -> void:
	var kind := place.kind
	place.kind = ""
	place.wait = Items.rule("respawn_time")
	taken.emit(place, car, kind)
	_keep_minimum(place)


func _least(kind: String) -> int:
	return int(Rules.read("items")["min_on_map"].get(kind, 0))


## The last one of a guaranteed kind was taken: another place, away from every car, gets one at once.
func _keep_minimum(last: Place) -> void:
	for kind: String in Rules.read("items")["min_on_map"]:
		if count(kind) >= _least(kind):
			continue
		# Never replace the last one of another guaranteed kind.
		var options := places.filter(func(place: Place) -> bool: return place != last and (place.kind.is_empty() or count(place.kind) > _least(place.kind)))
		var quiet := options.filter(func(place: Place) -> bool: return _nearest_car(place) > Items.rule("refill_distance"))
		if not quiet.is_empty():
			options = quiet
		if options.is_empty():
			continue
		var chosen: Place = options[luck.randi() % options.size()]
		chosen.kind = kind
		appeared.emit(chosen)


func _nearest_car(place: Place) -> float:
	var best := INF
	for car: Car in get_tree().get_nodes_in_group(&"cars"):
		best = minf(best, car.global_position.distance_to(place.at))
	return best
