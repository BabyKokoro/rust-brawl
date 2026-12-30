class_name BotSenses
extends RefCounted
## What a bot can notice: everything in sight in front of it, and loud things close by.
## A bot never looks through walls, and it only knows the HP of a car it can see.
## Like a player it has a minimap, which shows where cars close by are, and nothing else.

## What a bot knows about one other car.
class Sighting:
	var car: Car
	var place := Vector3.ZERO  ## Where it was seen last.
	var velocity := Vector3.ZERO
	var ahead := Vector3.FORWARD
	var turn: float = 0.0  ## Radians per second to the left, as it looks from outside.
	var health: float = 1.0
	var age: float = INF  ## Seconds since it was seen.
	var seen_for: float = 0.0  ## Seconds without a break.

	## Where it should be by now. After a moment that is only a guess.
	func guess(more := 0.0) -> Vector3:
		return place + velocity * minf(age + more, 1.2)

const WALLS := 1
const MAP_AGE := 0.7  ## A dot on the minimap is known, but not seen, so nobody aims at it.
const FACING := 0.6  ## Radians
const COMING := 6.0  ## Metres per second towards this car.
const EYES := Vector3(0.0, 1.6, 0.0)

var known: Dictionary = {}  ## Car to Sighting.
var mines := PackedVector3Array()  ## Where the mines lie that it remembers. Its own are always among them.
var items: Dictionary = {}  ## ItemField.Place to {"kind", "age", "empty_for"}, as last seen.

var _car: Car
var _met: Dictionary = {}  ## Every mine it has come across, to true when it remembers it.
var _mine_care: float  ## How likely it notices the mine of somebody else, 0 to 1.
var _wait: float = randf() * 0.2


func _init(car: Car, mine_care := 1.0) -> void:
	_car = car
	_mine_care = mine_care


## Returns true when it looked around.
func update(delta: float, field: ItemField) -> bool:
	for sighting: Sighting in known.values():
		sighting.age += delta
	for place: Variant in items:
		items[place]["age"] += delta
		items[place]["empty_for"] += delta
	_wait -= delta
	if _wait > 0.0:
		return false
	var step := Bots.rule("see_interval")
	_wait += step
	_look_for_cars(step)
	_look_for_mines()
	if field:
		_look_for_items(field)
	return true


func forget_everything() -> void:
	known.clear()
	items.clear()


## The cars it knows about, without wrecks and without what it has forgotten.
func rivals() -> Array[Sighting]:
	var list: Array[Sighting] = []
	for sighting: Sighting in known.values():
		if sighting.age < Bots.rule("forget_after"):
			list.append(sighting)
	return list


func visible_rivals() -> Array[Sighting]:
	return rivals().filter(func(sighting: Sighting) -> bool: return sighting.age < Bots.rule("see_interval") * 1.5)


## The nearest car it knows of right now, or null. The minimap also shows the ones behind it.
func closest() -> Sighting:
	var best: Sighting = null
	for one in rivals():
		if one.age < 1.0 and (best == null or _car.global_position.distance_to(one.place) < _car.global_position.distance_to(best.place)):
			best = one
	return best


## The other car points at this one.
func faces_me(one: Sighting) -> bool:
	return one.ahead.angle_to(_car.global_position - one.place) < FACING


## Somebody close who comes at this car or points at it. That one cannot wait. A dot on the minimap also counts.
func is_pressing(one: Sighting, reach: float) -> bool:
	var offset := _car.global_position - one.place
	var distance := offset.length()
	if one.age > 1.0 or distance > reach or one.car.health.protection > 0.5:
		return false
	return distance < reach * 0.5 or one.velocity.dot(offset.normalized()) > COMING or (one.age < 0.4 and one.ahead.angle_to(offset) < 0.4)


## A hit tells where the attacker is, like the direction of the shot tells a player.
func feel(attacker: Car) -> void:
	if attacker != _car and attacker.health.alive and not (known.has(attacker) and (known[attacker] as Sighting).age < 1.0):
		_note(attacker, 0.0)
		(known[attacker] as Sighting).age = 0.6


func can_see(point: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(eyes(), point, WALLS)
	return _car.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func eyes() -> Vector3:
	return _car.global_transform * EYES


func _look_for_cars(step: float) -> void:
	for car: Variant in known.keys():
		if not is_instance_valid(car) or not (car as Car).health.alive or not (car as Car).is_inside_tree():
			known.erase(car)
	for other: Car in _car.get_tree().get_nodes_in_group(&"cars"):
		if other == _car or not other.health.alive:
			continue
		if _notices(other.global_position + Vector3.UP * 1.2, Bots.rule("sight_range")):
			_note(other, step)
			continue
		if known.has(other):
			(known[other] as Sighting).seen_for = 0.0
		if other.global_position.distance_to(_car.global_position) < Rules.combat("minimap_range"):
			_note_dot(other)


func _note_dot(other: Car) -> void:
	var sighting: Sighting = known.get_or_add(other, Sighting.new())
	if sighting.age < MAP_AGE:
		return
	sighting.car = other
	sighting.place = other.global_position
	sighting.velocity = other.linear_velocity
	sighting.age = MAP_AGE


func _note(other: Car, step: float) -> void:
	var sighting: Sighting = known.get_or_add(other, Sighting.new())
	sighting.car = other
	sighting.seen_for = sighting.seen_for + step if sighting.age < 0.5 else 0.0
	var before := sighting.velocity
	var is_turning := sighting.age < 0.5 and sighting.age > 0.0 and minf(before.length(), other.linear_velocity.length()) > 4.0
	var turned := before.signed_angle_to(other.linear_velocity, Vector3.UP) / sighting.age if is_turning else 0.0
	sighting.turn = clampf(lerpf(sighting.turn, turned, 0.6), -2.0, 2.0)
	sighting.place = other.global_position
	sighting.velocity = other.linear_velocity
	sighting.ahead = -other.global_transform.basis.z
	sighting.health = other.health.ratio()
	sighting.age = 0.0


## A mine blinks, so it is easy to see. Whoever overlooks it once does not think of it later.
func _look_for_mines() -> void:
	for mine: Variant in _met.keys():
		if not is_instance_valid(mine):
			_met.erase(mine)
	mines.clear()
	for mine: Mine in _car.get_tree().get_nodes_in_group(&"mines"):
		if not _met.has(mine):
			if mine.shooter == _car:
				_met[mine] = true
			elif _notices(mine.global_position + Vector3.UP * 0.4, Bots.rule("mine_sight")):
				_met[mine] = randf() < _mine_care
		if _met.get(mine, false):
			mines.append(mine.global_position)


func _look_for_items(field: ItemField) -> void:
	for place in field.places:
		if _notices(place.item_spot() + Vector3.UP, Bots.rule("sight_range") * 0.8):
			var empty_for: float = items[place]["empty_for"] if items.has(place) and items[place]["kind"] == "" else 0.0
			items[place] = {"kind": place.kind, "age": 0.0, "empty_for": empty_for}


func _notices(point: Vector3, reach: float) -> bool:
	var offset := point - eyes()
	var distance := offset.length()
	if distance > reach:
		return false
	if distance > Bots.rule("hear_range") and (-_car.global_transform.basis.z).angle_to(offset) > deg_to_rad(Bots.rule("sight_angle")) * 0.5:
		return false
	return can_see(point)
