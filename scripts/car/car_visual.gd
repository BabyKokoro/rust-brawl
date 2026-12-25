class_name CarVisual
extends Node3D
## Draws a car: body, wheels, sparks of turbo and tyre smoke. Never changes gameplay.

const BLOB_SIZE := Vector2(3.9, 6.4)

var car: Car
var _wheels: Array[Node3D] = []
var _spin: float = 0.0
var _smoke: Array[CPUParticles3D] = []
var _flames: Array[CPUParticles3D] = []
var _blob: MeshInstance3D


func _init(owner_car: Car) -> void:
	car = owner_car


func _ready() -> void:
	var data := car.data
	add_child(ModelTools.build(data.body_scene, data.body_texture, null, true))
	for i in 4:
		var pivot := Node3D.new()
		var side := -1.0 if i % 2 == 0 else 1.0
		var axle := -1.0 if i < 2 else 1.0
		pivot.position = Vector3(side * data.track_half, data.wheel_radius, axle * data.wheel_base_half)
		var spinner := ModelTools.build(data.wheel_scene, data.wheel_texture, null, true)
		var turner := Node3D.new()
		if side > 0.0:
			turner.rotation.y = PI
		turner.add_child(spinner)
		pivot.add_child(turner)
		add_child(pivot)
		_wheels.append(pivot)
	for side: float in [-1.0, 1.0]:
		_smoke.append(_make_smoke(Vector3(side * 0.95, 0.15, 1.5)))
		_flames.append(_make_flame(Vector3(side * 0.62, 2.02, 1.75)))
	_blob = ModelTools.blob_shadow(BLOB_SIZE)
	add_child(_blob)


func _process(delta: float) -> void:
	var transform_now := car.get_global_transform_interpolated()
	global_transform = transform_now
	_spin = wrapf(_spin - car.forward_speed() / car.data.wheel_radius * delta, -PI, PI)
	for i in 4:
		var pivot := _wheels[i]
		pivot.position.y = car.data.wheel_radius - car.wheel_drop[i]
		if i < 2:
			pivot.rotation.y = lerp_angle(pivot.rotation.y, -car.input.steer * 0.42, 1.0 - exp(-14.0 * delta))
		var turner := pivot.get_child(0) as Node3D
		var direction := -1.0 if i % 2 == 1 else 1.0
		(turner.get_child(0) as Node3D).rotation.x = _spin * direction
	for puff in _smoke:
		puff.emitting = car.drifting and Graphics.effects
	for flame in _flames:
		flame.emitting = car.turbo.active
	_blob.visible = not Graphics.shadows and transform_now.origin.y < 3.0
	_blob.global_position = Vector3(transform_now.origin.x, transform_now.origin.y + 0.03, transform_now.origin.z)


func _make_smoke(at: Vector3) -> CPUParticles3D:
	var particles := _make_particles(at, 14, 0.7, 0.34, Color(0.78, 0.7, 0.92, 0.4))
	particles.direction = Vector3(0.0, 0.6, 1.0)
	particles.initial_velocity_min = 0.6
	particles.initial_velocity_max = 1.6
	particles.gravity = Vector3(0.0, 1.0, 0.0)
	particles.scale_amount_curve = ModelTools.curve(0.5, 2.0)
	return particles


func _make_flame(at: Vector3) -> CPUParticles3D:
	var particles := _make_particles(at, 14, 0.13, 0.10, Color(0.35, 0.9, 1.0, 0.95))
	particles.direction = Vector3(0.0, 0.25, 1.0)
	particles.initial_velocity_min = 5.0
	particles.initial_velocity_max = 7.0
	particles.gravity = Vector3.ZERO
	particles.spread = 6.0
	particles.local_coords = true
	particles.scale_amount_curve = ModelTools.curve(1.0, 0.1)
	return particles


func _make_particles(at: Vector3, amount: int, life: float, size: float, color: Color) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.position = at
	particles.amount = amount
	particles.lifetime = life
	particles.emitting = false
	particles.color = color
	particles.color_ramp = ModelTools.fade_out()
	particles.mesh = ModelTools.puff_mesh(size)
	add_child(particles)
	return particles
