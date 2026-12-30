class_name Pilot
extends RefCounted
## Drives a car to a place like a person would: around obstacles, slower before tight turns,
## and out of a dead end by backing up, turning away and trying another side.
## Every bot uses this. The numbers live in data/driving.json.

const FEELERS := [0.0, 14.0, -14.0, 28.0, -28.0, 45.0, -45.0, 65.0, -65.0, 88.0, -88.0]
const TURN_SPEED := 7.0  ## Below this speed, in m/s, the turning circle does not get any smaller.
const DETOUR_COST := 0.55
const COMMIT_BONUS := 0.4
const TRIES_BEFORE_RISK := 3
const RISK_TIME := 6.0  ## Seconds it dares to drive over a mine to get out of a dead end.

enum Mode { DRIVE, BACK }

var eyes: PilotEyes
var routes: RouteMap:  ## Without a map the pilot only uses what is right in front of it.
	get: return eyes.routes
	set(value): eyes.routes = value
var speed_limit: float = INF  ## km/h
var saves_turbo: bool = false  ## Keeps its turbo for an escape.
var is_fleeing: bool = false  ## Uses every bit of turbo.
var is_exact: bool = false  ## It has to hit the place itself, such as an item. Then it brakes for the turn.
var mode := Mode.DRIVE
var tries: int = 0  ## How often it had to back up at this place.

var _rules := Rules.read("driving")
var _route: PilotRoute
var _sense_wait: float = randf() * 0.1
var _heading: float = 0.0  ## The chosen direction, in radians to the right of the nose.
var _room: float = INF
var _ahead: float = INF  ## Free distance straight in front of the nose.
var _shore: float = INF  ## Free distance to the water in the direction it moves.
var _turn_open: bool = true  ## The car can turn to its heading without backing up.
var _turn_limit: float = INF
var _beside_time: float = 0.0
var _still: float = 0.0
var _hanging: float = 0.0
var _drifting: bool = false
var _drift_rest: float = 0.0  ## Seconds until it may slide again.
var _risk: float = 0.0
var _side: float = 1.0
var _commit: float = 0.0
var _backing: float = 0.0
var _back_from := Vector3.ZERO
var _trouble_at := Vector3.INF


## A better driver looks farther and plans its corners. The changes come from data/bots.json.
func _init(changes: Dictionary = {}) -> void:
	_rules = _rules.merged(changes, true)
	eyes = PilotEyes.new(_rules)
	_route = PilotRoute.new(_rules)


func drive_to(car: Car, input: DriverInput, goal: Vector3, delta: float) -> void:
	_commit = maxf(_commit - delta, 0.0)
	_route.update(delta)
	_sense_wait -= delta
	_risk = RISK_TIME if tries > TRIES_BEFORE_RISK else _risk - delta
	eyes.takes_risks = _risk > 0.0
	if _trouble_at != Vector3.INF and RouteMap.flat(car.global_position).distance_to(_trouble_at) > _rules["new_place_distance"]:
		tries = 0
		_trouble_at = Vector3.INF
	# Hanging on an edge with its wheels in the air, only the button helps.
	_hanging = _hanging + delta if car.grounded_wheels < 2 and car.linear_velocity.length() < 1.0 else 0.0
	if _hanging > 1.5:
		tries = maxi(tries, int(_rules["tries_before_unstick"]))
		_trouble_at = RouteMap.flat(car.global_position)
	if tries >= int(_rules["tries_before_unstick"]) and _call_for_help(car, input):
		return
	var next := _route.next_point(car, goal, routes)
	var wanted := car.angle_to(next)
	if mode == Mode.BACK:
		_back_up(car, input, wanted, delta)
		return
	if _sense_wait <= 0.0:
		_sense_wait = _rules["sense_interval"]
		_choose_heading(car, wanted)
	if not _turn_open and _ahead < float(_rules["nose_length"]) + _gap() and car.speed_kmh() < _rules["slowest_turn_kmh"]:
		_start_backing(car, wanted)
		return
	_fit_turn(car, next, wanted)
	# Still beside it after a while: a short way back makes room for the turn.
	var beside := absf(wanted) > 0.7 and RouteMap.flat(car.global_position).distance_to(RouteMap.flat(next)) < 12.0
	_beside_time = _beside_time + delta if beside else maxf(_beside_time - delta, 0.0)
	if _beside_time > (1.5 if is_exact else 3.0):
		_beside_time = 0.0
		_start_backing(car, wanted)
		return
	_go(car, input)
	# Pushing without moving means something is in the way.
	var pushing: bool = input.throttle > 0.3 and absf(car.speed_kmh()) < _rules["stuck_kmh"] and car.grounded_wheels > 1
	_still = _still + delta if pushing else 0.0
	if _still > _rules["stuck_time"]:
		_start_backing(car, wanted)


## A place close by and to the side lies inside the turning circle. Without this the car would
## drive around it forever. It slows down for a tighter turn, or drives on a bit and comes back.
func _fit_turn(car: Car, next: Vector3, wanted: float) -> void:
	_turn_limit = INF
	var distance := RouteMap.flat(car.global_position).distance_to(RouteMap.flat(next))
	if absf(wanted) < 0.25 or distance > 22.0:
		return
	# A near miss is enough, so the circle may pass beside the place.
	var needed := (distance + 1.5) / (2.0 * sin(minf(absf(wanted), PI / 2.0)))
	var tightest := TURN_SPEED / car.data.turn_rate * 1.15
	if needed < tightest and _ahead > 9.0:
		_heading = 0.0
		_room = _ahead
		_turn_open = true
	else:
		_turn_limit = maxf(car.data.turn_rate * (0.5 if is_exact else 0.8) * needed, float(_rules["slowest_turn_kmh"]) / Car.KMH)


## Looks ahead with feelers and takes the open direction that is closest to the wanted one.
func _choose_heading(car: Car, wanted: float) -> void:
	var need := clampf(absf(car.forward_speed()) * float(_rules["look_time"]), _rules["look_min"], _rules["look_max"] if not is_fleeing else maxf(_rules["look_flee"], _rules["look_max"]))
	var base := clampf(wanted, -1.75, 1.75)
	var best_score := -INF
	for degrees: float in FEELERS:
		var angle := base + deg_to_rad(degrees)
		if absf(angle) > 2.0:
			continue
		var room := eyes.look(car, angle, need)
		var score := minf(room / need, 1.0) - absf(degrees) / 88.0 * DETOUR_COST
		if _commit > 0.0 and angle * _side > 0.1:
			score += COMMIT_BONUS
		if score > best_score:
			best_score = score
			_heading = angle
			_room = room
		if degrees == 0.0 and room >= need and _commit <= 0.0:
			break
	_ahead = eyes.look(car, 0.0, _rules["room_to_go"])
	var way := RouteMap.flat(car.linear_velocity)
	_shore = INF
	if way.length() > 4.0:
		var reach := way.length() * 1.6 + 4.0
		var free := eyes.floor_ahead(car.global_position, way.normalized(), reach)
		_shore = free if free < reach else INF
	_turn_open = absf(_heading) < 0.5 or eyes.can_turn(car, _heading)


func _go(car: Car, input: DriverInput) -> void:
	var speed := car.forward_speed()
	var turn := absf(_heading)
	input.steer = clampf(_heading * 2.2, -1.0, 1.0)
	var limit := minf(minf(speed_limit / Car.KMH, _route.corner_limit), _turn_limit)
	if turn > 0.3:
		# The faster the car, the wider its turn.
		var reach := clampf(_room, 6.0, 26.0 if is_fleeing else 14.0)
		limit = minf(limit, maxf(car.data.turn_rate * 0.8 * reach / (2.0 * sin(minf(turn, PI / 2.0))), float(_rules["slowest_turn_kmh"]) / Car.KMH))
	var space_left := maxf(_room - float(_rules["nose_length"]) - 1.0, 0.0)
	if not _turn_open:
		limit = minf(limit, float(_rules["slowest_turn_kmh"]) / Car.KMH)
		space_left = minf(space_left, maxf(_ahead - float(_rules["nose_length"]) - 0.2, 0.0))
	limit = minf(limit, 2.5 + sqrt(2.0 * car.data.brake_deceleration * 0.55 * space_left))
	if _shore < INF:
		limit = minf(limit, 2.0 + sqrt(2.0 * car.data.brake_deceleration * 0.6 * maxf(_shore - 4.0, 0.0)))
	if speed > limit * 1.2 + 0.5:
		input.throttle = -1.0
	elif speed > limit:
		input.throttle = 0.0
	else:
		input.throttle = 1.0
	_drift(car, input, limit)
	input.turbo = not saves_turbo and speed_limit == INF and turn < (0.25 if is_fleeing else 0.12) \
		and _room >= float(_rules["look_max"]) * (0.7 if is_fleeing else 1.0) and (car.turbo.charge > 0.5 or (is_fleeing and car.turbo.charge > 0.05))


## Slides through a sharp bend with the gas held, which keeps more speed than braking and fills the turbo faster.
## The car goes on in its old direction for a moment, so there must be room on that side.
func _drift(car: Car, input: DriverInput, limit: float) -> void:
	var turn := absf(_heading)
	var is_going := _drifting
	_drifting = false
	_drift_rest -= 1.0 / Engine.physics_ticks_per_second
	if not _rules["uses_drift"] or is_exact or not _turn_open or car.grounded_wheels < 4:
		return
	var speed := car.forward_speed()
	if turn < (_rules["drift_end"] if is_going else _rules["drift_turn"]) or speed * Car.KMH < car.data.top_speed * float(_rules["drift_speed"]) or speed > maxf(limit, 1.0) * _rules["drift_over"]:
		return
	if not is_going and (_drift_rest > 0.0 or minf(_shore, eyes.look(car, 0.0, speed * float(_rules["drift_room"]))) < speed * float(_rules["drift_room"])):
		return
	_drift_rest = _rules["drift_rest"]
	_drifting = true
	input.drift = true
	input.throttle = 1.0
	input.steer = signf(_heading)


## In a narrow place it uses every bit of room.
func _gap() -> float:
	return _rules["nose_gap"] if tries < 2 else _rules["nose_gap_tight"]


func _start_backing(car: Car, wanted: float) -> void:
	mode = Mode.BACK
	tries += 1
	_still = 0.0
	_backing = 0.0
	_back_from = car.global_position
	_trouble_at = RouteMap.flat(car.global_position)
	# Swinging to the wanted side several times turns a car around in a narrow place.
	# When that does not help, it tries the other side for a while.
	if absf(wanted) > 0.35:
		_side = signf(wanted)
	else:
		_side = 1.0 if eyes.look(car, 1.0, 14.0) >= eyes.look(car, -1.0, 14.0) else -1.0
	if (tries - 1) / int(_rules["tries_per_side"]) % 2 == 1:
		_side = -_side


func _back_up(car: Car, input: DriverInput, wanted: float, delta: float) -> void:
	_backing += delta
	input.throttle = -1.0
	# In reverse the wheels point the other way to swing the nose to the chosen side.
	input.steer = -_side
	var far := car.global_position.distance_to(_back_from)
	var enough := float(_rules["back_distance"]) + float(_rules["back_distance_step"]) * float((tries - 1) % int(_rules["tries_per_side"]))
	var way_out := clampf(wanted if wanted * _side > 0.0 else 0.0, -0.8, 0.8) + _side * 0.15
	_still = _still + delta if absf(car.speed_kmh()) < _rules["stuck_kmh"] and _backing > 0.4 else 0.0
	var done: bool = far > enough and eyes.look(car, way_out, _rules["room_to_go"]) >= _rules["room_to_go"]
	if done and absf(wanted) > 0.5:
		done = eyes.can_turn(car, minf(absf(wanted), PI / 2.0) * _side)
	var blocked: bool = _backing > 0.2 and eyes.floor_ahead(car.global_position, RouteMap.flat(car.global_transform.basis.z).normalized(), 6.0) < 5.0
	blocked = blocked or _backing > 0.2 and eyes.look(car, PI, 6.0) < float(_rules["nose_length"]) + minf(_gap(), 0.7)
	if done or blocked or _still > 0.35 or _backing > _rules["back_time"]:
		mode = Mode.DRIVE
		_still = 0.0
		_commit = _rules["commit_time"]
		_sense_wait = 0.0
		_route.hurry()


## Straight back between two walls, with the tail towards the side that has more room.
func back_out(car: Car, input: DriverInput) -> void:
	mode = Mode.DRIVE
	_still = 0.0
	input.throttle = -1.0
	var right := eyes.look(car, PI - 0.3, 12.0)
	var left := eyes.look(car, PI + 0.3, 12.0)
	input.steer = clampf((right - left) * 0.25, -0.6, 0.6)


## The last word on the commands, whoever gave them. In a place without another way it takes the risk.
func keep_off_dangers(car: Car, input: DriverInput) -> void:
	if not eyes.dangers.is_empty() and not eyes.takes_risks and car.grounded_wheels > 1:
		DangerGuard.apply(car, input, eyes.dangers, _rules)


## The same button a player has, with the same limits.
func _call_for_help(car: Car, input: DriverInput) -> bool:
	if car.recovery.cooldown > 0.0 or car.recovery.is_locked():
		tries = 0
		return false
	input.brake = true
	input.unstick = true
	return true


