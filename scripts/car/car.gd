class_name Car
extends RigidBody3D
## Arcade car: four rays act as suspension, and grip is applied to the whole body.

## Surface is "metal", "concrete", "wood", "barrel", "rubber" or "car".
signal hit(strength: float, surface: String)

const KMH := 3.6
const SUSPENSION_LENGTH := 0.42
const SUSPENSION_FREQUENCY := 2.3
const SUSPENSION_DAMPING := 0.62
const RAY_START := 0.9
const UPRIGHT_LIMIT := 0.35
const UPRIGHT_DELAY := 2.0
const FALL_HEIGHT := -8.0
const MIN_HIT_SPEED := 3.0

@export var data: CarData

var driver: Driver
var input := DriverInput.new()
var turbo := Turbo.new()
var grounded_wheels: int = 0
var drifting: bool = false
var wheel_drop := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])

var _spawn := Transform3D.IDENTITY
var _flipped_time: float = 0.0
var _last_velocity := Vector3.ZERO
var _touched_surface: String = ""
var _wheel_offsets: PackedVector3Array
var _spring: float = 0.0
var _damping: float = 0.0


func _ready() -> void:
	mass = data.mass
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, 0.42, 0.0)
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp = 1.5
	can_sleep = false
	contact_monitor = true
	max_contacts_reported = 4
	collision_layer = 2
	collision_mask = 3
	var surface := PhysicsMaterial.new()
	surface.friction = 0.15
	surface.bounce = 0.12
	physics_material_override = surface

	var box := BoxShape3D.new()
	box.size = data.collision_size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = 0.55 + data.collision_size.y * 0.5
	add_child(shape)

	_wheel_offsets = PackedVector3Array([
		Vector3(-data.track_half, RAY_START, -data.wheel_base_half),
		Vector3(data.track_half, RAY_START, -data.wheel_base_half),
		Vector3(-data.track_half, RAY_START, data.wheel_base_half),
		Vector3(data.track_half, RAY_START, data.wheel_base_half),
	])
	var quarter := data.mass / 4.0
	var omega := TAU * SUSPENSION_FREQUENCY
	_spring = quarter * omega * omega
	_damping = 2.0 * SUSPENSION_DAMPING * quarter * omega


func place(at: Transform3D) -> void:
	_spawn = at
	respawn()


func respawn() -> void:
	global_transform = _spawn
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_last_velocity = Vector3.ZERO
	_flipped_time = 0.0
	reset_physics_interpolation()


func forward_speed() -> float:
	return -global_transform.basis.z.dot(linear_velocity)


func speed_kmh() -> float:
	return forward_speed() * KMH


func _physics_process(delta: float) -> void:
	input.clear()
	if driver:
		driver.drive(self, input, delta)
	_detect_hits()
	_apply_suspension()
	drifting = input.drift and grounded_wheels > 1 and absf(speed_kmh()) > 25.0
	turbo.update(data, input.turbo and input.throttle > 0.0, drifting, delta)
	if grounded_wheels > 0:
		_apply_engine(delta)
		_apply_grip(delta)
		_apply_steering(delta)
	else:
		_apply_air_control(delta)
	_recover(delta)
	_last_velocity = linear_velocity


func _apply_suspension() -> void:
	grounded_wheels = 0
	var space := get_world_3d().direct_space_state
	var up := global_transform.basis.y
	# At rest the spring is slightly compressed, so the tyre sits on the ground.
	var sag := 9.8 / pow(TAU * SUSPENSION_FREQUENCY, 2.0)
	var ray_length := RAY_START + SUSPENSION_LENGTH * 0.5
	for i in 4:
		var origin := global_transform * _wheel_offsets[i]
		var query := PhysicsRayQueryParameters3D.create(origin, origin - up * ray_length, 1)
		var result := space.intersect_ray(query)
		if result.is_empty():
			wheel_drop[i] = lerpf(wheel_drop[i], SUSPENSION_LENGTH * 0.5, 0.2)
			continue
		grounded_wheels += 1
		var distance := origin.distance_to(result.position)
		var compression := RAY_START - distance + sag
		var offset := origin - global_position
		var point_velocity := linear_velocity + angular_velocity.cross(offset - global_transform.basis * center_of_mass)
		var force := _spring * compression - _damping * point_velocity.dot(up)
		if force > 0.0:
			apply_force(up * minf(force, mass * 30.0), offset)
		wheel_drop[i] = lerpf(wheel_drop[i], distance - RAY_START, 0.5)


func _apply_engine(delta: float) -> void:
	var forward := -global_transform.basis.z
	var speed := forward_speed()
	var top := (data.turbo_speed if turbo.active else data.top_speed) / KMH
	var change := 0.0
	if input.throttle > 0.0:
		if speed < -0.5:
			change = data.brake_deceleration
		else:
			var power := data.turbo_acceleration if turbo.active else data.acceleration
			change = power * input.throttle * clampf(1.0 - pow(maxf(speed, 0.0) / top, 4.0), -0.25, 1.0)
	elif input.throttle < 0.0:
		if speed > 0.5:
			change = -data.brake_deceleration
		elif speed > -data.reverse_speed / KMH:
			change = -data.acceleration * 0.7
	else:
		change = -signf(speed) * minf(data.coast_deceleration, absf(speed) / delta)
	var traction := grounded_wheels / 4.0
	apply_central_force(forward * change * mass * traction)


func _apply_grip(delta: float) -> void:
	var right := global_transform.basis.x
	var sideways := right.dot(linear_velocity)
	var strength := data.drift_grip if drifting else data.grip
	var removed := sideways * (1.0 - exp(-strength * delta)) * grounded_wheels / 4.0
	apply_central_impulse(-right * removed * mass)


func _apply_steering(delta: float) -> void:
	var speed := forward_speed()
	var up := global_transform.basis.y
	# Turning fades in from standstill and calms down at very high speed.
	var authority := clampf(absf(speed) / 7.0, 0.0, 1.0) * lerpf(1.0, 0.62, clampf(absf(speed) / 40.0, 0.0, 1.0))
	var wanted := -input.steer * data.turn_rate * authority * signf(speed if absf(speed) > 0.3 else 1.0)
	if drifting:
		wanted *= data.drift_turn_multiplier
	var current := up.dot(angular_velocity)
	angular_velocity += up * (wanted - current) * (1.0 - exp(-9.0 * delta))


func _apply_air_control(delta: float) -> void:
	var axes := global_transform.basis
	angular_velocity += axes.y * -input.steer * 1.2 * delta
	# Gently level the car so jumps land on the wheels.
	var correction := axes.y.cross(Vector3.UP)
	angular_velocity += correction * 3.5 * delta


func _recover(delta: float) -> void:
	if global_position.y < FALL_HEIGHT:
		respawn()
		return
	var upside_down := global_transform.basis.y.y < UPRIGHT_LIMIT
	_flipped_time = _flipped_time + delta if upside_down else 0.0
	if _flipped_time < UPRIGHT_DELAY:
		return
	var heading := -global_transform.basis.z
	heading.y = 0.0
	if heading.length_squared() < 0.01:
		heading = Vector3.FORWARD
	var place_at := global_position + Vector3.UP * 0.8
	global_transform = Transform3D(Basis.looking_at(heading.normalized()), place_at)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_flipped_time = 0.0
	reset_physics_interpolation()


func _detect_hits() -> void:
	var change := (linear_velocity - _last_velocity)
	change.y = 0.0
	if change.length() > MIN_HIT_SPEED and _last_velocity != Vector3.ZERO and not _touched_surface.is_empty():
		hit.emit(change.length(), _touched_surface)


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	_touched_surface = ""
	for i in state.get_contact_count():
		# Landing on the ground is not a crash.
		if absf(state.get_contact_local_normal(i).y) > 0.7:
			continue
		var other := state.get_contact_collider_object(i)
		if other is Car:
			_touched_surface = "car"
		elif other:
			_touched_surface = other.get_meta(&"surface", "concrete")
