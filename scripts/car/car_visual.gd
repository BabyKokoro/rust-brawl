class_name CarVisual
extends Node3D
## Draws a car: body, wheels, sparks of turbo and tyre smoke. Never changes gameplay.


var car: Car
var _wheels: Array[Node3D] = []
var _spin: float = 0.0
var _smoke: Array[CPUParticles3D] = []
var _flames: Array[TurboFlame] = []
var _blob: MeshInstance3D
var _contact: float = 1.0
var _body: Node3D
var _gun: Node3D
var _tail: Node3D
var _exhaust: Node3D
var _tail_angle: float = 0.0
var _kick: float = 0.0
var _wrecked: bool = false
var _wreck_floor: float = 0.0  ## Where the lost wheels bounce.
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
	_exhaust = ModelTools.build(data.exhaust_scene, data.exhaust_texture, null, true)
	add_child(_exhaust)
	for i in data.exhaust_tips.size():
		var flame := TurboFlame.new(data.exhaust_tips[i], data.exhaust_aims[i], data.exhaust_radius)
		_flames.append(flame)
		add_child(flame)
	_blob = ModelTools.car_shadow(data)
	add_child(_blob)


func _process(delta: float) -> void:
	var transform_now := car.get_global_transform_interpolated()
	global_transform = transform_now
	if car.health.alive == _wrecked:
		_set_wrecked(not car.health.alive)
	if _wrecked:
		_fly_wheels(delta)
		_place_shadow(transform_now.origin)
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
		flame.burning = car.turbo.active
	_place_shadow(transform_now.origin)


## The soft shadow stays on the ground below the car, also during a jump and on the crane deck.
func _place_shadow(at: Vector3) -> void:
	var ground := _floor_height(at)
	_blob.visible = at.y - ground < 4.0
	_blob.global_position = Vector3(at.x, (at.y if at.y - ground < 0.4 else ground) + 0.03, at.z)
	var contact := snappedf(clampf(1.0 - (at.y - ground) * 2.0, 0.0, 1.0), 0.05)
	if contact != _contact:
		_contact = contact
		((_blob.mesh as PlaneMesh).material as ShaderMaterial).set_shader_parameter(&"contact", contact)


func _floor_height(at: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP, at + Vector3.DOWN * 9.0, 1, [car.get_rid()])
	var hit := car.get_world_3d().direct_space_state.intersect_ray(query)
	return at.y - 20.0 if hit.is_empty() else hit.position.y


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
	_wreck_floor = _floor_height(car.global_position)
	visible = true
	ModelTools.repaint(_body, car.data.body_texture, car.paint_hue, now)
	ModelTools.repaint(_gun, car.data.gun_texture, car.paint_hue, now)
	if _tail:
		ModelTools.repaint(_tail, car.data.tail_texture, car.paint_hue, now)
	ModelTools.repaint(_exhaust, car.data.exhaust_texture, 0.0, now)
	for puff in _smoke:
		puff.emitting = false
	for flame in _flames:
		flame.burning = false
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
		if at.origin.y < _wreck_floor + car.data.wheel_radius and speed.y < 0.0:
			at.origin.y = _wreck_floor + car.data.wheel_radius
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
