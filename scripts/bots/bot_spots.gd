class_name BotSpots
extends RefCounted
## A place a bot drives to for a moment: around another car, or behind something close by.
## It keeps to that place until it arrives or the time is up.

const ARRIVED := 6.0
const TRIES := 12

var at := Vector3.INF

var _car: Car
var _pilot: Pilot
var _left: float = 0.0


func _init(car: Car, pilot: Pilot) -> void:
	_car = car
	_pilot = pilot


func update(delta: float) -> void:
	_left -= delta


func forget() -> void:
	at = Vector3.INF


func is_going() -> bool:
	return at != Vector3.INF and _left > 0.0 and BotMoves.far(_car, at) > ARRIVED


func go_to(place: Vector3, time: float) -> Vector3:
	at = place
	_left = time
	return at


## Another side of a car, in sight of it.
func go_around(target: BotSenses.Sighting, near: float, reach: float, time: float) -> Vector3:
	return go_to(_pick(target.place, near, reach, true, target.place), time)


## Behind something close by, where the watcher cannot see it.
func duck(watcher: Vector3, near: float, reach: float, time: float) -> Vector3:
	return go_to(_pick(_car.global_position, near, reach, false, watcher), time)


## Tries some places. Good ones are free, close by and in sight of the watcher, or out of its sight.
func _pick(around: Vector3, near: float, reach: float, wants_sight: bool, watcher: Vector3) -> Vector3:
	var best := _car.global_position - _car.global_transform.basis.z * 18.0
	var best_score := -INF
	var routes := _pilot.routes
	var space := _car.get_world_3d().direct_space_state
	for i in TRIES:
		var place := BotMoves.flat(around) + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(near, reach)
		if routes and (not routes.covers(place) or not routes.is_free(place)):
			continue
		var way := BotMoves.flat(place - _car.global_position)
		var score := -way.length() / 60.0 - absf(BotMoves.angle_to(_car, place)) * 0.25
		# Not past the other car.
		var past := BotMoves.flat(watcher - _car.global_position)
		if past.length() < way.length() and past.angle_to(way) < 0.35:
			score -= 0.8
		var query := PhysicsRayQueryParameters3D.create(place + Vector3.UP * 1.6, watcher + Vector3.UP * 1.4, BotSenses.WALLS)
		if space.intersect_ray(query).is_empty() == wants_sight:
			score += 0.9
		if score > best_score:
			best_score = score
			best = place
	return best
