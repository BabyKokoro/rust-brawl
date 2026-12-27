class_name PlayerDriver
extends Driver
## Turns the keyboard and the mouse into car commands.

const STEER_SPEED := 5.0
const STEER_RETURN_SPEED := 8.0
const MOUSE_WAKE := 3.0  ## Pixels the mouse must move before it takes over the aim.
const MOUSE_REACH := 120.0
const HOLD_TIME := 0.15  ## Seconds until a press of F counts as holding it.

var _steer: float = 0.0
var _mouse_aim: bool = false
var _last_mouse := Vector2.INF
var _trigger_ready: bool = false  ## The click that started the game must not fire.
var _held: float = -1.0  ## Seconds F has been down to aim a special move, or below 0.
var _slot_waits: bool = false  ## The click that cancelled the aiming must not fire as well.
var _first_point := Vector3.ZERO  ## What was under the crosshair when F went down.
var _first_car: Car = null


func drive(car: Car, input: DriverInput, delta: float) -> void:
	input.throttle = Input.get_axis(&"brake", &"accelerate")
	input.brake = Input.is_action_pressed(&"brake") and Input.is_action_pressed(&"accelerate")
	var wanted := Input.get_axis(&"steer_left", &"steer_right")
	var rate := STEER_RETURN_SPEED if is_zero_approx(wanted) else STEER_SPEED
	_steer = move_toward(_steer, wanted, rate * delta)
	input.steer = _steer
	input.drift = Input.is_action_pressed(&"drift")
	input.turbo = Input.is_action_pressed(&"turbo")
	input.fire_slot = _tapped(&"fire_slot")
	input.unstick = Input.is_action_pressed(&"unstick")
	_aim(car, input)
	if car.ability is AimedAbility:
		_use_aimed_skill(car, input, delta)
	else:
		input.ability = _tapped(&"ability")


## A very short tap can start and end between two steps.
func _tapped(action: StringName) -> bool:
	return Input.is_action_pressed(action) or Input.is_action_just_pressed(action)


## Forgets the click that closed the menu.
func wake() -> void:
	_trigger_ready = false
	_held = -1.0


## A short press fires at what was under the crosshair. Holding F shows where the move would land,
## and letting go fires it there. The right mouse button cancels, and the meter stays full.
func _use_aimed_skill(car: Car, input: DriverInput, delta: float) -> void:
	if _slot_waits:
		_slot_waits = input.fire_slot
		input.fire_slot = false
	if _held < 0.0:
		if not Input.is_action_just_pressed(&"ability") or not car.ability.is_ready() or car.shocked > 0.0:
			return
		_held = 0.0
		_look_at_skill_point(car, input)
		_first_point = input.skill_point
		_first_car = input.skill_car
	if input.fire_slot or not car.health.alive or car.shocked > 0.0:
		_slot_waits = input.fire_slot
		input.fire_slot = false
		_held = -1.0
		return
	input.has_skill_point = true
	if Input.is_action_pressed(&"ability"):
		_held += delta
		_look_at_skill_point(car, input)
		input.is_aiming_skill = _held > HOLD_TIME
		return
	if _held > HOLD_TIME:
		_look_at_skill_point(car, input)
	else:
		input.skill_point = _first_point
		input.skill_car = _first_car
	input.ability = true
	_held = -1.0


## The point under the crosshair, on the ground or on a car. The sky, and all that is out of reach,
## counts as the place right below the crosshair where the reach ends.
func _look_at_skill_point(car: Car, input: DriverInput) -> void:
	var start := car.gun.pivot()
	var direction := -car.global_transform.basis.z
	if _mouse_aim:
		var camera := car.get_viewport().get_camera_3d()
		direction = camera.project_ray_normal(AimView.mouse_spot(car, car.global_transform, camera, car.get_viewport().get_mouse_position()))
		start = camera.global_position + direction * (camera.global_position.distance_to(car.global_position) + 2.0)
	var hit := Gun.cast(car, start, direction, MOUSE_REACH)
	input.skill_car = hit.collider as Car if not hit.is_empty() else null
	if not hit.is_empty():
		input.skill_point = hit.position
	var reach := float(car.ability.rules["range"]) * 1.01
	var away := Vector2(input.skill_point.x - car.global_position.x, input.skill_point.z - car.global_position.z)
	if hit.is_empty() or away.length() > reach:
		var from := Vector2(start.x - car.global_position.x, start.z - car.global_position.z)
		var way := Vector2(direction.x, direction.z).normalized()
		var along := from.dot(way)
		var end := from + way * (sqrt(maxf(along * along - from.length_squared() + reach * reach, 0.0)) - along)
		input.skill_point = car.global_position + Vector3(end.x, 0.0, end.y)


## The mouse aims. Without a mouse, J fires straight ahead.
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
	input.aiming = _mouse_aim
	if _mouse_aim:
		var camera := car.get_viewport().get_camera_3d()
		input.aim_point = _point_under(car, camera, AimView.mouse_spot(car, car.global_transform, camera, mouse))


func _point_under(car: Car, camera: Camera3D, spot: Vector2) -> Vector3:
	var direction := camera.project_ray_normal(spot)
	# Start beyond the player's own car, so nothing beside the camera is in the way.
	var start := camera.global_position + direction * (camera.global_position.distance_to(car.global_position) + 2.0)
	var hit := Gun.cast(car, start, direction, MOUSE_REACH)
	return hit.position if not hit.is_empty() else start + direction * MOUSE_REACH
