class_name WheelSet
extends Node3D
## Draws the four wheels of a car. Equal wheels share one draw call.

const STEER_ANGLE := 0.42
const STEER_SPEED := 14.0
const FALL := 20.0

var car: Car
var _wheels: Array[MultiMesh] = []  ## The mesh that draws each wheel.
var _slots: Array[int] = []  ## The place of each wheel in that mesh.
var _steer: float = 0.0
var _spin: float = 0.0
## Only for the lost wheels of a wreck.
var _speeds: Array[Vector3] = []
var _places: Array[Transform3D] = []
var _floor: float = 0.0


func _init(owner_car: Car) -> void:
	car = owner_car
	var data := car.data
	if data.front_wheel_scene:
		_add_wheels(data.front_wheel_scene, data.front_wheel_texture, 2)
		_add_wheels(data.wheel_scene, data.wheel_texture, 2)
	else:
		_add_wheels(data.wheel_scene, data.wheel_texture, 4)


func _add_wheels(scene: PackedScene, texture: Texture2D, count: int) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = ModelTools.body_mesh(scene)
	multi.instance_count = count
	for slot in count:
		_wheels.append(multi)
		_slots.append(slot)
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = ModelTools.painted(texture, null, true)
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(node)


## Turns, steers and moves the wheels with the suspension.
func roll(delta: float) -> void:
	_spin = wrapf(_spin - car.forward_speed() / car.data.wheel_radius * delta, -PI, PI)
	_steer = lerp_angle(_steer, -car.input.steer * STEER_ANGLE, 1.0 - exp(-STEER_SPEED * delta))
	for i in 4:
		_draw_wheel(i, Transform3D(Basis(Vector3.UP, _steer if i < 2 else 0.0), _middle(i)))


## The wheels of a wreck fly off. Only for the eyes.
func break_off(floor_height: float) -> void:
	_floor = floor_height
	_speeds.clear()
	_places.clear()
	for i in 4:
		var away := car.global_transform.basis.x * _side(i) * randf_range(3.0, 7.0)
		_speeds.append(away + car.linear_velocity * 0.6 + Vector3.UP * randf_range(5.0, 11.0))
		_places.append(car.global_transform * Transform3D(Basis.IDENTITY, _middle(i)))


## Lost wheels bounce and roll out.
func fly(delta: float) -> void:
	var to_local := global_transform.affine_inverse()
	var radius := car.data.wheel_radius
	for i in _speeds.size():
		var speed := _speeds[i]
		var at := _places[i]
		speed.y -= FALL * delta
		at.origin += speed * delta
		if at.origin.y < _floor + radius and speed.y < 0.0:
			at.origin.y = _floor + radius
			speed = Vector3(speed.x * 0.7, -speed.y * 0.45, speed.z * 0.7)
		var flat := Vector3(speed.x, 0.0, speed.z)
		if flat.length() > 0.3:
			at.basis = Basis(flat.normalized().cross(Vector3.DOWN).normalized(), flat.length() / radius * delta) * at.basis
		_speeds[i] = speed
		_places[i] = at
		_draw_wheel(i, to_local * at)


func _side(index: int) -> float:
	return -1.0 if index % 2 == 0 else 1.0


func _middle(index: int) -> Vector3:
	var at := car.data.wheel_place(index)
	at.y = car.data.wheel_radius_at(index) - car.wheel_drop[index]
	return at


## The wheels on the right are the same model, turned around.
func _draw_wheel(index: int, at: Transform3D) -> void:
	var side := _side(index)
	var angle := -_spin * side * car.data.wheel_radius / car.data.wheel_radius_at(index)
	var turn := Basis(Vector3.UP, PI if side > 0.0 else 0.0) * Basis(Vector3.RIGHT, angle)
	_wheels[index].set_instance_transform(_slots[index], at * Transform3D(turn, Vector3.ZERO))
