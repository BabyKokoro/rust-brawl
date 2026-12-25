class_name PlayerDriver
extends Driver
## Turns the keyboard into car commands.

const STEER_SPEED := 5.0
const STEER_RETURN_SPEED := 8.0
const MOUSE_WAKE := 3.0  ## Pixels the mouse must move before it takes over the aim.
const MOUSE_REACH := 120.0

var _steer: float = 0.0
var _mouse_aim: bool = false
var _last_mouse := Vector2.INF
var _trigger_ready: bool = false  ## The click that started the game must not fire.


func drive(car: Car, input: DriverInput, delta: float) -> void:
	input.throttle = Input.get_axis(&"brake", &"accelerate")
	var wanted := Input.get_axis(&"steer_left", &"steer_right")
	var rate := STEER_RETURN_SPEED if is_zero_approx(wanted) else STEER_SPEED
	_steer = move_toward(_steer, wanted, rate * delta)
	input.steer = _steer
	input.drift = Input.is_action_pressed(&"drift")
	input.turbo = Input.is_action_pressed(&"turbo")
	input.unstick = Input.is_action_pressed(&"unstick")
	_aim(car, input)


## Forgets the click that closed the menu.
func wake() -> void:
	_trigger_ready = false


## The mouse aims. Without a mouse, J fires at the closest car in front.
func _aim(car: Car, input: DriverInput) -> void:
	var mouse := car.get_viewport().get_mouse_position()
	if _last_mouse != Vector2.INF and mouse.distance_to(_last_mouse) > MOUSE_WAKE:
		_mouse_aim = true
	if _last_mouse == Vector2.INF or mouse.distance_to(_last_mouse) > MOUSE_WAKE:
		_last_mouse = mouse
	var click := Input.is_action_pressed(&"fire")
	var key := Input.is_action_pressed(&"fire_auto")
	_trigger_ready = _trigger_ready or not click
	if key:
		_mouse_aim = false
	elif click and _trigger_ready:
		_mouse_aim = true
	input.fire = key or (click and _trigger_ready)
	input.auto_aim = not _mouse_aim
	if _mouse_aim:
		input.aim_point = _point_under_mouse(car, mouse)


func _point_under_mouse(car: Car, mouse: Vector2) -> Vector3:
	var camera := car.get_viewport().get_camera_3d()
	var direction := camera.project_ray_normal(mouse)
	# Start beyond the player's own car, so nothing beside the camera is in the way.
	var start := camera.global_position + direction * (camera.global_position.distance_to(car.global_position) + 2.0)
	var query := PhysicsRayQueryParameters3D.create(start, start + direction * MOUSE_REACH, Gun.HIT_LAYERS, [car.get_rid()])
	var hit := car.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if not hit.is_empty() else start + direction * MOUSE_REACH
