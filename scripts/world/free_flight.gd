class_name FreeFlight
extends RefCounted
## Flies the camera around while watching: the driving keys move it, and dragging the mouse turns it.

const SPEED := 22.0
const FAST := 2.6
const TURN := 0.0045  ## Radians for every pixel.
const LOWEST := 1.2
const HIGHEST := 70.0
const ROOM := 1.15  ## How far past the edge of the map it may go.

var _reach: float
var _yaw: float
var _pitch: float
var _last_mouse := Vector2.INF


func _init(camera: Camera3D, half_size: float) -> void:
	_reach = half_size * ROOM
	_yaw = camera.global_rotation.y
	_pitch = camera.global_rotation.x


func move(camera: Camera3D, delta: float) -> void:
	var mouse := camera.get_viewport().get_mouse_position()
	if (Input.is_action_pressed(&"fire") or Input.is_action_pressed(&"fire_slot")) and _last_mouse != Vector2.INF:
		_yaw -= (mouse.x - _last_mouse.x) * TURN
		_pitch = clampf(_pitch - (mouse.y - _last_mouse.y) * TURN, -1.5, 1.2)
	_last_mouse = mouse
	var look := Basis.from_euler(Vector3(_pitch, _yaw, 0.0))
	var way := look * Vector3(Input.get_axis(&"steer_left", &"steer_right"), 0.0, Input.get_axis(&"accelerate", &"brake"))
	way.y += Input.get_axis(&"look_back", &"drift")
	# Watching at double speed must not make the camera faster.
	var speed := SPEED * (FAST if Input.is_action_pressed(&"turbo") else 1.0) / Engine.time_scale
	var at := camera.global_position + way * speed * delta
	at = Vector3(clampf(at.x, -_reach, _reach), clampf(at.y, LOWEST, HIGHEST), clampf(at.z, -_reach, _reach))
	camera.global_transform = Transform3D(look, at)
