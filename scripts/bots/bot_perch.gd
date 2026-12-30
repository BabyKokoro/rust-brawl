class_name BotPerch
extends RefCounted
## How WARDEN keeps its distance: it leaves before anyone is close, and picks places with a free view, more than
## one way out and a long way for the others, for example across the canal.

const TRIES := 24
const FINALISTS := 5  ## Only for these it works out the real ways, because that takes long.
const TURN_COST := 0.6  ## Turning around takes seconds that it does not have, so it leaves to the side.
const TOWARDS := 1.6  ## No way out leads closer to the danger, not even at first.
const DANGER := 42.0  ## For places to go to.
const HUNTING := 0.45  ## Radians. Whoever drives so straight at it is after it, and will get faster.
const RISING := 10.0  ## Metres per second such a car gains before it arrives.
const EARLY := 75.0  ## Farther away nobody is a danger yet.
const WARNING_TIME := 4.0  ## It leaves when a car could be here in so many seconds.
const ANOTHER := 18.0  ## Metres. Closer than this it is still the same place.
const NEXT_TIME := 0.9  ## Seconds before the end of a way out.
const SAFE := 48.0  ## Metres. From here it can turn around and shoot again.
const CLEAR := 54.0
const FAST := 20.0
const SHORTEST := 40.0  ## Metres. A way out that ends sooner is none.
const KITE_FROM := 20.0
const KITE_TO := 55.0
const KITE_SPEED := 11.0  ## Metres per second. From a faster car it cannot roll away backwards.

var spot := Vector3.INF

var _car: Car
var _info: Dictionary
var _pilot: Pilot
var _senses: BotSenses
var _left: float = 0.0
var _is_escape: bool = false
var _way_out: BotWayOut


func _init(car: Car, info: Dictionary, pilot: Pilot, senses: BotSenses) -> void:
	_car = car
	_info = info
	_pilot = pilot
	_senses = senses
	_way_out = BotWayOut.new(pilot.routes, senses)


func reset() -> void:
	_way_out.stop()
	spot = Vector3.INF
	_left = 0.0


func update(delta: float) -> void:
	_left -= delta
	if _way_out.is_busy():
		var better := _way_out.step()
		if better != Vector3.INF and spot != Vector3.INF:
			spot = better


## It is on its way to a place and has not arrived yet.
func is_moving() -> bool:
	return spot != Vector3.INF and _left > 0.0 and _car.global_position.distance_to(spot) > 7.0


func is_escaping() -> bool:
	if not _is_escape or not is_moving():
		return false
	# Still hunted: it chooses the next way before it has to brake for the end of this one.
	return _car.global_position.distance_to(spot) > _car.linear_velocity.length() * NEXT_TIME or _hunter_gap() > SAFE


## Nobody is near any more, so there is no reason to drive on. It turns around and shoots.
func has_escaped() -> bool:
	return _is_escape and is_moving() and _hunter_gap() > CLEAR


func _hunter_gap() -> float:
	var least := INF
	for one in _senses.rivals():
		if one.age < 1.0:
			least = minf(least, RouteMap.flat(_car.global_position).distance_to(RouteMap.flat(one.place)))
	return least


## It drives towards somebody who is close.
func is_cut_off() -> bool:
	var move := RouteMap.flat(_car.linear_velocity)
	if move.length() < 5.0:
		return false
	return _senses.rivals().any(func(one: BotSenses.Sighting) -> bool:
		var offset := RouteMap.flat(one.place - _car.global_position)
		return one.age < 1.0 and offset.length() < 32.0 and offset.angle_to(move) < 0.4)


## The car that comes too close, or null. The minimap also warns of cars behind a corner.
func threat() -> BotSenses.Sighting:
	var worst: BotSenses.Sighting = null
	var least := WARNING_TIME
	for one in _senses.rivals():
		if one.age > 1.0:
			continue
		var offset := RouteMap.flat(_car.global_position - one.place)
		var distance := offset.length()
		var closing := one.velocity.dot(offset.normalized())
		if closing > 4.0 and one.velocity.angle_to(offset) < HUNTING:
			closing += RISING
		var time := (distance - 8.0) / maxf(closing, 0.1)
		if distance > Bots.rule("too_close") and (time > Bots.rule("leave_time") or distance > EARLY):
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
	spot = _pick(target.place if target else from.place, from.place if from else Vector3.INF)
	_left = 6.0 if _is_escape else 3.5
	return spot


## Someone comes straight at it, and there is free road behind: it rolls back and keeps firing.
func wants_to_back_up(one: BotSenses.Sighting) -> bool:
	var distance := _car.global_position.distance_to(one.place)
	var closing := one.velocity.dot(RouteMap.flat(_car.global_position - one.place).normalized())
	return closing < KITE_SPEED and distance > KITE_FROM and distance < KITE_TO and one.age < 0.3 \
		and absf(_car.angle_to(one.place)) < 0.4 and _car.speed_kmh() < 30.0 \
		and _pilot.eyes.look(_car, PI, 14.0) >= 13.0


## How close the others are to a place, from 0 upwards.
func crowd_at(at: Vector3) -> float:
	var crowd := 0.0
	for one in _senses.rivals():
		crowd += clampf(1.0 - RouteMap.flat(at).distance_to(RouteMap.flat(one.place)) / 45.0, 0.0, 1.0)
	return crowd


## Far from everyone, in sight of the target, and not past an enemy. BotWayOut makes the final choice.
func _pick(around: Vector3, danger: Vector3) -> Vector3:
	var routes := _pilot.routes
	var here := RouteMap.flat(_car.global_position)
	var near := float(_info["range_min"]) + 6.0
	var far := float(_info["range_max"]) - 5.0
	var found: Array[BotWayOut.Option] = []
	for i in TRIES:
		var at := RouteMap.flat(around) + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(near, far)
		if _is_escape and i % 2 == 0:
			# Also places that lie to its left and right.
			var side := -_car.global_transform.basis.z.rotated(Vector3.UP, randf_range(-PI, PI))
			at = here + RouteMap.flat(side).normalized() * randf_range(45.0, 100.0)
		if routes and (not routes.covers(at) or not routes.is_free(at)):
			continue
		if at.distance_to(here) < (SHORTEST if _is_escape else ANOTHER):
			continue
		var option := BotWayOut.Option.new()
		option.at = at
		option.score = _judge(at, here, around, danger)
		found.append(option)
	if found.is_empty():
		return here - _car.global_transform.basis.z * 20.0
	found.sort_custom(func(a: BotWayOut.Option, b: BotWayOut.Option) -> bool: return a.score > b.score)
	found.resize(mini(found.size(), FINALISTS))
	# It sets off to the first one now, and may change its mind in the next tenth of a second.
	_way_out.begin(found, _car, around if danger == Vector3.INF else danger, 0.5 if _is_escape else 0.35)
	return found[0].at


## A first guess, without looking at the roads.
func _judge(at: Vector3, here: Vector3, around: Vector3, danger: Vector3) -> float:
	var way := at - here
	var turn_cost := TURN_COST * lerpf(1.0, 3.0, clampf(_car.forward_speed() / FAST, 0.0, 1.0)) if _is_escape else 0.22
	var score := (0.0 if _is_escape else -way.length() / 70.0) - absf(_car.angle_to(at)) * turn_cost
	if _is_escape:
		# Turning right around is a stop.
		score -= maxf(absf(_car.angle_to(at)) - 1.6, 0.0) * TURN_COST * 2.0
	score -= crowd_at(at) * 1.4
	for one in _senses.rivals():
		var place := RouteMap.flat(one.place)
		# The way there must not lead past somebody.
		var to_car := place - here
		if to_car.length() < way.length() + 8.0 and to_car.angle_to(way) < 0.5:
			score -= 1.0
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.6, around + Vector3.UP * 1.4, BotSenses.WALLS)
	if _car.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		score += 0.2 if _is_escape else 0.8
	if danger != Vector3.INF:
		score += minf(RouteMap.flat(danger).distance_to(at) / 50.0, 1.4)
		score -= clampf(1.4 - (RouteMap.flat(danger) - here).angle_to(way), 0.0, 1.0) * TOWARDS
	return score
