class_name Crosshair
extends Node
## Where the player aims on the screen, and the mouse that moves it. The mouse itself is locked into
## the game, so the crosshair has a place of its own: it stops at its limits and comes back at once.

const WAKE := 3.0  ## Pixels the mouse must move before it takes over the aim.
const NOTCH_GAP := 150  ## Milliseconds. One turn of a smooth wheel sends many notches.
const NOTCH_LIFE := 100  ## Milliseconds until a notch nobody could use is forgotten.

var car: Car
var spot := Vector2.ZERO
var is_used: bool = false  ## Without the mouse the gun points straight ahead.

var _mouse: MouseLock
var _moved: float = 0.0
var _notch_at: int = -NOTCH_GAP
var _has_notch: bool = false


func _init(mouse: MouseLock) -> void:
	_mouse = mouse
	process_priority = 10  # After the camera.


## A new match starts in the middle.
func start(new_car: Car) -> void:
	car = new_car
	put_away()


func put_away() -> void:
	is_used = false
	_moved = 0.0


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if _mouse.is_locked:
			move(motion.relative)
		else:
			move(motion.position - spot if is_used else motion.relative)
	elif event.is_action_pressed(&"next_item") and Time.get_ticks_msec() - _notch_at > NOTCH_GAP:
		_notch_at = Time.get_ticks_msec()
		_has_notch = true


func move(way: Vector2) -> void:
	_moved += way.length()
	is_used = is_used or _moved > WAKE
	spot += way
	_keep_inside()


## True once for every turn of the wheel.
func take_notch() -> bool:
	var has := _has_notch and Time.get_ticks_msec() - _notch_at < NOTCH_LIFE
	_has_notch = false
	return has


func _process(_delta: float) -> void:
	_keep_inside()


func _keep_inside() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(car):
		return
	var at := car.get_global_transform_interpolated()
	spot = AimView.keep_inside(car, at, camera, spot if is_used else AimView.forward_spot(car, at, camera))
