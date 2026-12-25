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
var _body: Node3D
var _gun: Node3D
var _tail: Node3D
var _tail_angle: float = 0.0
var _kick: float = 0.0
var _wrecked: bool = false
var _flying: Array[Vector3] = []
var _wheel_places: Array[Transform3D] = []


func _init(owner_car: Car) -> void:
	car = owner_car


func _ready() -> void:
	# Also placed while the menu is open, so the chosen car can be seen there.
	process_mode = Node.PROCESS_MODE_ALWAYS
	var data := car.data
	_body = ModelTools.build(data.body_scene, data.body_texture, null, true, car.paint_hue)
	add_child(_body)
	_gun = ModelTools.build(data.gun_scene, data.gun_texture, null, true, car.paint_hue)
	_gun.position = data.gun_pivot
	add_child(_gun)
	car.gun.fired.connect(func(_from: Vector3, _to: Vector3, _hit: Dictionary) -> void: _kick = 1.0)
	if data.tail_scene:
		_tail = ModelTools.build(data.tail_scene, data.tail_texture, null, true, car.paint_hue)
		_tail.position = data.tail_pivot
		add_child(_tail)
	for i in 4:
		var pivot := Node3D.new()
		var side := -1.0 if i % 2 == 0 else 1.0
		pivot.position = data.wheel_place(i)
		var front := i < 2 and data.front_wheel_scene != null
		var spinner := ModelTools.build(data.front_wheel_scene if front else data.wheel_scene, data.front_wheel_texture if front else data.wheel_texture, null, true)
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
	if car.health.alive == _wrecked:
		_set_wrecked(not car.health.alive)
	if _wrecked:
		_fly_wheels(delta)
		_blob.global_position = Vector3(transform_now.origin.x, 0.03, transform_now.origin.z)
		return
	# Blink while protected after a respawn.
	visible = get_tree().paused or car.health.protection <= 0.0 or fmod(car.health.protection, 0.24) > 0.09
	_kick = move_toward(_kick, 0.0, delta * 14.0)
	_gun.basis = Basis(Vector3.UP, car.gun.yaw) * Basis(Vector3.RIGHT, car.gun.pitch)
	_gun.position = car.data.gun_pivot + _gun.basis.z * _kick * 0.10
	_move_tail(delta)
	_spin = wrapf(_spin - car.forward_speed() / car.data.wheel_radius * delta, -PI, PI)
	for i in 4:
		var pivot := _wheels[i]
		pivot.position.y = car.data.wheel_radius_at(i) - car.wheel_drop[i]
		if i < 2:
			pivot.rotation.y = lerp_angle(pivot.rotation.y, -car.input.steer * 0.42, 1.0 - exp(-14.0 * delta))
		var turner := pivot.get_child(0) as Node3D
		var direction := -1.0 if i % 2 == 1 else 1.0
		(turner.get_child(0) as Node3D).rotation.x = _spin * direction * car.data.wheel_radius / car.data.wheel_radius_at(i)
	for puff in _smoke:
		puff.emitting = car.drifting and Graphics.effects
	for flame in _flames:
		flame.emitting = car.turbo.active
	_blob.visible = transform_now.origin.y < 3.0
	_blob.global_position = Vector3(transform_now.origin.x, transform_now.origin.y + 0.03, transform_now.origin.z)


## The tail sways while driving, winds up for the warning and then strikes forward.
func _move_tail(delta: float) -> void:
	if _tail == null:
		return
	var goal := sin(Time.get_ticks_msec() * 0.003) * 0.04
	var speed := 8.0
	if car.ability.state == Ability.State.WARNING:
		goal = 0.42
		speed = 11.0
	elif car.ability.is_active():
		goal = -0.50
		speed = 34.0
	_tail_angle = lerpf(_tail_angle, goal, 1.0 - exp(-speed * delta))
	_tail.basis = Basis(Vector3.UP, car.gun.yaw * 0.6) * Basis(Vector3.RIGHT, _tail_angle)


func _set_wrecked(now: bool) -> void:
	_wrecked = now
	visible = true
	ModelTools.repaint(_body, car.data.body_texture, car.paint_hue, now)
	ModelTools.repaint(_gun, car.data.gun_texture, car.paint_hue, now)
	if _tail:
		ModelTools.repaint(_tail, car.data.tail_texture, car.paint_hue, now)
	for puff in _smoke + _flames:
		puff.emitting = false
	_flying.clear()
	_wheel_places.clear()
	for i in 4:
		var pivot := _wheels[i]
		pivot.top_level = now
		if now:
			var side := -1.0 if i % 2 == 0 else 1.0
			var away := car.global_transform.basis.x * side * randf_range(3.0, 7.0)
			_flying.append(away + car.linear_velocity * 0.6 + Vector3.UP * randf_range(5.0, 11.0))
			_wheel_places.append(car.global_transform * Transform3D(Basis.IDENTITY, pivot.position))
		else:
			pivot.transform = Transform3D(Basis.IDENTITY, car.data.wheel_place(i))


## The wheels of a wreck fly off, bounce and roll out. Only for the eyes.
func _fly_wheels(delta: float) -> void:
	for i in _flying.size():
		var speed := _flying[i]
		speed.y -= 20.0 * delta
		var at := _wheel_places[i]
		at.origin += speed * delta
		if at.origin.y < car.data.wheel_radius and speed.y < 0.0:
			at.origin.y = car.data.wheel_radius
			speed = Vector3(speed.x * 0.7, -speed.y * 0.45, speed.z * 0.7)
		var flat := Vector3(speed.x, 0.0, speed.z)
		if flat.length() > 0.3:
			at.basis = Basis(flat.normalized().cross(Vector3.DOWN).normalized(), flat.length() / car.data.wheel_radius * delta) * at.basis
		_flying[i] = speed
		_wheel_places[i] = at
		_wheels[i].global_transform = at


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
