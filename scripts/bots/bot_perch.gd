class_name BotPerch
extends RefCounted
## How WARDEN keeps its distance: it picks places with more than one way out, and leaves before anyone is close.

const TRIES := 16
const TURN_COST := 0.75  ## Turning around takes seconds that it does not have, so it leaves to the side.
const WAYS := 8
const WAY_LENGTH := 16.0  ## So much free road counts as a way out.
const DANGER := 42.0  ## For places to go to.
const RUSH := 1.4  ## Somebody at full speed is close sooner than it looks.
const WARNING_TIME := 4.0  ## It leaves when a car could be here in so many seconds.
const KITE_FROM := 20.0
const KITE_TO := 55.0

var spot := Vector3.INF

var _car: Car
var _info: Dictionary
var _pilot: Pilot
var _senses: BotSenses
var _left: float = 0.0
var _is_escape: bool = false


func _init(car: Car, info: Dictionary, pilot: Pilot, senses: BotSenses) -> void:
	_car = car
	_info = info
	_pilot = pilot
	_senses = senses


func reset() -> void:
	spot = Vector3.INF
	_left = 0.0


func update(delta: float) -> void:
	_left -= delta


## It is on its way to a place and has not arrived yet.
func is_moving() -> bool:
	return spot != Vector3.INF and _left > 0.0 and _car.global_position.distance_to(spot) > 7.0


func is_escaping() -> bool:
	return _is_escape and is_moving()


## The car that comes too close, or null. The minimap also warns of cars behind a corner.
func threat() -> BotSenses.Sighting:
	var worst: BotSenses.Sighting = null
	var least := WARNING_TIME
	for one in _senses.rivals():
		if one.age > 1.0:
			continue
		var offset := _flat(_car.global_position - one.place)
		var distance := offset.length()
		var closing := one.velocity.dot(offset.normalized())
		var time := (distance - 8.0) / maxf(closing, 0.1)
		if distance > Bots.rule("too_close") and time > RUSH:
			# Far enough away. It goes on shooting.
			continue
		if distance < Bots.rule("too_close"):
			time = minf(time, distance / DANGER)
		if time < least:
			least = time
			worst = one
	return worst


func leave(target: BotSenses.Sighting, from: BotSenses.Sighting) -> Vector3:
	_is_escape = from != null
	spot = _pick(target.place if target else from.place)
	_left = 5.0 if _is_escape else 3.5
	return spot


## Someone comes straight at it, and there is free road behind: it rolls back and keeps firing.
func wants_to_back_up(one: BotSenses.Sighting) -> bool:
	var distance := _car.global_position.distance_to(one.place)
	return distance > KITE_FROM and distance < KITE_TO and one.age < 0.3 \
		and absf(BotMoves.angle_to(_car, one.place)) < 0.4 and _car.speed_kmh() < 30.0 \
		and _pilot.room_to_side(_car, PI, 14.0) >= 13.0


## How close the others are to a place, from 0 upwards.
func crowd_at(at: Vector3) -> float:
	var crowd := 0.0
	for one in _senses.rivals():
		crowd += clampf(1.0 - _flat(at).distance_to(_flat(one.place)) / 45.0, 0.0, 1.0)
	return crowd


## Far from everyone, in sight of the target, with ways out, and not past an enemy.
func _pick(around: Vector3) -> Vector3:
	var routes := _pilot.routes
	var here := _flat(_car.global_position)
	var near := float(_info["range_min"]) + 6.0
	var far := float(_info["range_max"]) - 5.0
	var space := _car.get_world_3d().direct_space_state
	var best := here - _car.global_transform.basis.z * 20.0
	var best_score := -INF
	for i in TRIES:
		var at := _flat(around) + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(near, far)
		if _is_escape and i % 2 == 0:
			# Also places that lie to its left and right.
			var side := -_car.global_transform.basis.z.rotated(Vector3.UP, randf_range(-1.5, 1.5))
			at = here + _flat(side).normalized() * randf_range(30.0, 60.0)
		if routes and (not routes.covers(at) or not routes.is_free(at)):
			continue
		var way := at - here
		var score := (0.0 if _is_escape else -way.length() / 70.0) - absf(BotMoves.angle_to(_car, at)) * (TURN_COST if _is_escape else 0.22)
		score -= crowd_at(at) * 1.4
		if _is_escape and routes and routes.is_open(here, at):
			# A straight road is the fastest.
			score += 0.7
		for one in _senses.rivals():
			var place := _flat(one.place)
			# The way there must not lead past somebody.
			var to_car := place - here
			if to_car.length() < way.length() + 8.0 and to_car.angle_to(way) < 0.5:
				score -= 1.0
		score += minf(_ways_out(at, around), 3.0) * 0.35
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.6, around + Vector3.UP * 1.4, BotSenses.WALLS)
		if space.intersect_ray(ray).is_empty():
			score += 0.2 if _is_escape else 0.8
		if score > best_score:
			best_score = score
			best = at
	return best


## Counts the free directions that do not lead to the target. Two of them side by side are one way.
func _ways_out(at: Vector3, enemy: Vector3) -> int:
	var routes := _pilot.routes
	if routes == null:
		return 2
	var count := 0
	var last_open := false
	for i in WAYS:
		var direction := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / WAYS)
		var is_open := direction.angle_to(_flat(enemy) - at) > 0.9 and routes.is_open(at, at + direction * WAY_LENGTH)
		if is_open and not last_open:
			count += 1
		last_open = is_open
	return count


static func _flat(value: Vector3) -> Vector3:
	return Vector3(value.x, 0.0, value.z)
