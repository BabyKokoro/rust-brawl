class_name BotJump
extends RefCounted
## Fetches an item that hangs in the air: drives to the run-up, lines up, and jumps over the ramp.
## Once it is close to the ramp it does not stop any more.

const LINED_UP := 0.7  ## Radians. On the way to the ramp it still finds the middle.
const BESIDE := 4.5  ## Metres it may be off the middle when the run begins. The ramps are 11 m wide.
const SHORTEST_RUN := 9.0
const LONGEST_RUN := 42.0
const TURN_ROOM := 8.0
const LOOK_AHEAD := 11.0
const LONGEST := 6.0  ## Seconds. Something is in the way.

var _car: Car
var _pilot: Pilot
var _jump: RouteMap.Jump = null
var _pad: ItemField.Place = null
var _runs: bool = false
var _time: float = 0.0
var _speed: float = Rules.read("driving")["jump_kmh"]


func _init(car: Car, pilot: Pilot) -> void:
	_car = car
	_pilot = pilot


## The ramp that is quickest to reach from here.
static func best_for(car: Car, routes: RouteMap, pad: ItemField.Place) -> RouteMap.Jump:
	var best: RouteMap.Jump = null
	var least := INF
	for jump: RouteMap.Jump in routes.jumps_to(pad.at):
		var way := jump.start - car.global_position
		var cost := way.length() + absf((-car.global_transform.basis.z).signed_angle_to(jump.way, Vector3.UP)) * 4.0
		if cost < least:
			least = cost
			best = jump
	return best


func reset() -> void:
	_pad = null
	_runs = false


func is_running() -> bool:
	return _runs


## The place to drive to before the run. INF when the run has begun.
func approach(pad: ItemField.Place) -> Vector3:
	if pad != _pad:
		_pad = pad
		_jump = best_for(_car, _pilot.routes, pad)
	var to_foot := _jump.foot - _car.global_position
	var before := to_foot.dot(_jump.way)
	var beside := absf(to_foot.dot(_jump.way.cross(Vector3.UP)))
	if before > SHORTEST_RUN and before < LONGEST_RUN and beside < BESIDE and _is_lined_up() and _is_free():
		_runs = true
		_time = 0.0
		return Vector3.INF
	# At the start it still has to turn towards the ramp.
	return _jump.foot if _car.global_position.distance_to(_jump.start) < TURN_ROOM else _jump.start


func _is_lined_up() -> bool:
	return (-_car.global_transform.basis.z).angle_to(_jump.way) < LINED_UP


## Along the middle of the ramp, fast enough to reach the item and slow enough to land before the water.
func run(input: DriverInput, delta: float) -> void:
	_time += delta
	var along := (_car.global_position - _jump.start).dot(_jump.way)
	var end := (_jump.lip - _jump.start).dot(_jump.way)
	var has_landed := along > end + 3.0 and _car.grounded_wheels > 2
	if has_landed or _time > LONGEST or (_time > 1.5 and _car.linear_velocity.length() < 3.0):
		reset()
		return
	if _car.grounded_wheels < 2:
		return
	var goal := _jump.start + _jump.way * (along + LOOK_AHEAD)
	input.steer = clampf(BotMoves.angle_to(_car, Vector3(goal.x, _car.global_position.y, goal.z)) * 3.0, -1.0, 1.0)
	var missing := _speed - _car.speed_kmh()
	input.throttle = 1.0 if missing > 0.0 else (0.0 if missing > -8.0 else -1.0)
	input.turbo = missing > 25.0


## Nobody stands on the run-up.
func _is_free() -> bool:
	return _pilot.room_ahead(_car, 14.0, null) > 9.0
