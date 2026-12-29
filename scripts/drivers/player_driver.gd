class_name PlayerDriver
extends Driver
## Turns the keyboard and the mouse into car commands.

const STEER_SPEED := 5.0
const STEER_RETURN_SPEED := 8.0
const MOUSE_REACH := 120.0
const HOLD_TIME := 0.15  ## Seconds until a press of the skill button counts as holding it.

var _crosshair: Crosshair  ## Without it the car aims straight ahead.
var _steer: float = 0.0
var _trigger_ready: bool = false  ## The click that started the game must not fire.
var _held: float = -1.0  ## Seconds the button has been down to aim a special move, or below 0.
var _item_was_down: bool = false
var _item_waits: bool = false  ## The press that cancelled the aiming must not use an item as well.
var _first_point := Vector3.ZERO  ## What was under the crosshair when the button went down.
var _first_car: Car = null


func _init(crosshair: Crosshair = null) -> void:
	_crosshair = crosshair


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
	input.next_item = _crosshair != null and _crosshair.take_notch()
	input.unstick = Input.is_action_pressed(&"unstick")
	_aim(car, input)
	var pressed := input.fire_slot and not _item_was_down
	_item_was_down = input.fire_slot
	_item_waits = _item_waits and input.fire_slot
	if car.ability is AimedAbility:
		_use_aimed_skill(car, input, pressed, delta)
	else:
		input.ability = _tapped(&"ability")
	if _item_waits:
		input.fire_slot = false


## A very short tap can start and end between two steps.
func _tapped(action: StringName) -> bool:
	return Input.is_action_pressed(action) or Input.is_action_just_pressed(action)


## Forgets the click that closed the menu.
func wake() -> void:
	_trigger_ready = false
	_held = -1.0


## A short press fires at what was under the crosshair. Holding the button shows where the move would land,
## and letting go fires it there. The item button cancels: the meter stays full and the item stays too.
func _use_aimed_skill(car: Car, input: DriverInput, item_pressed: bool, delta: float) -> void:
	if _held < 0.0:
		if not Input.is_action_just_pressed(&"ability") or not car.ability.is_ready() or car.shocked > 0.0:
			return
		_held = 0.0
		_look_at_skill_point(car, input)
		_first_point = input.skill_point
		_first_car = input.skill_car
	if item_pressed or not car.health.alive or car.shocked > 0.0:
		_item_waits = item_pressed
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
	if _uses_mouse():
		var camera := car.get_viewport().get_camera_3d()
		direction = camera.project_ray_normal(_crosshair.spot)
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


func _uses_mouse() -> bool:
	return _crosshair != null and _crosshair.is_used


## The mouse aims. Without a mouse, J fires straight ahead.
func _aim(car: Car, input: DriverInput) -> void:
	var click := Input.is_action_pressed(&"fire")
	var key := Input.is_action_pressed(&"fire_auto")
	_trigger_ready = _trigger_ready or not click
	if key and _crosshair:
		_crosshair.put_away()
	input.fire = key or (click and _trigger_ready)
	input.aiming = _uses_mouse()
	if input.aiming:
		input.aim_point = _point_under(car, car.get_viewport().get_camera_3d(), _crosshair.spot)


func _point_under(car: Car, camera: Camera3D, spot: Vector2) -> Vector3:
	var direction := camera.project_ray_normal(spot)
	# Start beyond the player's own car, so nothing beside the camera is in the way.
	var start := camera.global_position + direction * (camera.global_position.distance_to(car.global_position) + 2.0)
	var hit := Gun.cast(car, start, direction, MOUSE_REACH)
	return hit.position if not hit.is_empty() else start + direction * MOUSE_REACH
