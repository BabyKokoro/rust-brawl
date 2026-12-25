class_name PlayerDriver
extends Driver
## Turns the keyboard into car commands.

const STEER_SPEED := 5.0
const STEER_RETURN_SPEED := 8.0

var _steer: float = 0.0


func drive(_car: Car, input: DriverInput, delta: float) -> void:
	input.throttle = Input.get_axis(&"brake", &"accelerate")
	var wanted := Input.get_axis(&"steer_left", &"steer_right")
	var rate := STEER_RETURN_SPEED if is_zero_approx(wanted) else STEER_SPEED
	_steer = move_toward(_steer, wanted, rate * delta)
	input.steer = _steer
	input.drift = Input.is_action_pressed(&"drift")
	input.turbo = Input.is_action_pressed(&"turbo")
	input.unstick = Input.is_action_pressed(&"unstick")
