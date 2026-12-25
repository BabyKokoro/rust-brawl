class_name LoopDriver
extends Driver
## Follows a closed path. Used by the FPS test and by automated tests.
## It is not a bot: it does not see or react to anything.

const LOOK_AHEAD := 11.0
const STUCK_TIME := 1.2
const REVERSE_TIME := 1.1

var path: PackedVector3Array
var speed_limit: float = INF  ## km/h
var fire: bool = false
var _index: int = 0
var _stuck: float = 0.0
var _reverse: float = 0.0


func _init(points: PackedVector3Array, start_index: int = 0) -> void:
	path = points
	_index = start_index


func drive(car: Car, input: DriverInput, delta: float) -> void:
	var here := car.global_position
	here.y = 0.0
	while here.distance_to(path[_index]) < LOOK_AHEAD:
		_index = (_index + 1) % path.size()
	var local := car.global_transform.affine_inverse() * path[_index]
	var angle := atan2(local.x, -local.z)
	input.steer = clampf(angle * 2.2, -1.0, 1.0)
	input.throttle = 1.0 if absf(angle) < 0.7 else 0.55
	input.drift = absf(angle) > 0.55 and car.speed_kmh() > 60.0
	input.turbo = absf(angle) < 0.12 and car.turbo.charge > 0.5 and speed_limit == INF
	input.fire = fire
	if car.speed_kmh() > speed_limit:
		input.throttle = 0.0

	_stuck = _stuck + delta if absf(car.speed_kmh()) < 4.0 else 0.0
	if _stuck > STUCK_TIME:
		_reverse = REVERSE_TIME
		_stuck = 0.0
	if _reverse > 0.0:
		_reverse -= delta
		input.throttle = -1.0
		input.steer = -input.steer
		input.turbo = false
