class_name ChaseCamera
extends Camera3D
## Follows a car from behind and stays out of walls.

const DISTANCE := 8.2
const HEIGHT := 3.5
const LOOK_HEIGHT := 1.35
const LOOK_AHEAD := 4.0
const BASE_FOV := 62.0
const SPEED_FOV := 14.0
const WALL_MARGIN := 0.4

var target: Car
var flight: FreeFlight = null  ## Set while someone flies around freely.
var holds_still: bool = false  ## While paused, the picture behind the menu does not move.
var orbit_distance: float = 10.0
var orbit_side: float = 0.45  ## The car stands between the two menu columns.
var _heading := Vector3.FORWARD
var _shake: float = 0.0
var _orbit_angle: float = 3.6


func _ready() -> void:
	far = 900.0
	near = 0.15
	fov = BASE_FOV
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_mode = Node.PROCESS_MODE_ALWAYS


func follow(car: Car) -> void:
	if is_instance_valid(target) and target.hit.is_connected(_on_hit):
		target.hit.disconnect(_on_hit)
	target = car
	target.hit.connect(_on_hit)
	_heading = -car.global_transform.basis.z
	_place(1.0)


## A slow look around the car while a menu is open.
func orbit(delta: float) -> void:
	_orbit_angle += delta * 0.18
	var center := target.global_position + Vector3.UP * 1.1
	var side := Vector3(sin(_orbit_angle), 0.0, cos(_orbit_angle))
	global_position = _avoid_walls(center, center + side * orbit_distance + Vector3.UP * 1.5)
	fov = 52.0
	h_offset = orbit_side
	look_at(center)


func _process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	if get_tree().paused:
		if not holds_still:
			orbit(delta)
		return
	h_offset = 0.0
	if flight:
		flight.move(self, delta)
		return
	_place(delta)


func _place(delta: float) -> void:
	var at := target.get_global_transform_interpolated()
	var forward := -at.basis.z
	forward.y = 0.0
	if Input.is_action_pressed(&"look_back"):
		forward = -forward
	if forward.length_squared() > 0.01:
		var blend := 1.0 - exp(-(14.0 if Input.is_action_pressed(&"look_back") else 5.5) * delta)
		var wanted := atan2(-forward.x, -forward.z)
		var turn := lerp_angle(atan2(-_heading.x, -_heading.z), wanted, blend) if _heading.dot(forward.normalized()) > -0.98 else wanted
		_heading = Vector3(-sin(turn), 0.0, -cos(turn))
	var focus := at.origin + Vector3.UP * LOOK_HEIGHT
	var spot := at.origin - _heading * DISTANCE + Vector3.UP * HEIGHT
	global_position = _avoid_walls(focus, spot)
	_shake = move_toward(_shake, 0.0, delta * 1.6)
	var jitter := Vector3(randf() - 0.5, randf() - 0.5, 0.0) * _shake * 0.35
	look_at(focus + _heading * LOOK_AHEAD + jitter)
	var speed_part := clampf(absf(target.speed_kmh()) / target.data.turbo_speed, 0.0, 1.0)
	fov = lerpf(fov, BASE_FOV + SPEED_FOV * speed_part * speed_part, 1.0 - exp(-4.0 * delta))


func _avoid_walls(from: Vector3, to: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		return to
	return result.position + result.normal * WALL_MARGIN


## Strength from 0 to 1. Values below zero do nothing.
func shake(strength: float) -> void:
	_shake = clampf(maxf(_shake, strength), 0.0, 1.0)


func _on_hit(strength: float, _surface: String) -> void:
	_shake = clampf(_shake + strength * 0.04, 0.0, 1.0)
