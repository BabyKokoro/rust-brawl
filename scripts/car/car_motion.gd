class_name CarMotion
extends RefCounted
## How a car drives. Four rays act as suspension, and grip is applied to the whole body.

const SUSPENSION_LENGTH := 0.42
const SUSPENSION_FREQUENCY := 2.3
const SUSPENSION_DAMPING := 0.62
const RAY_START := 0.9

var car: Car
var _wheel_offsets: PackedVector3Array
var _spring: float = 0.0
var _damping: float = 0.0


func _init(owner_car: Car) -> void:
	car = owner_car
	var data := car.data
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


func apply_suspension() -> void:
	car.grounded_wheels = 0
	var space := car.get_world_3d().direct_space_state
	var up := car.global_transform.basis.y
	# At rest the spring is slightly compressed, so the tyre sits on the ground.
	var sag := 9.8 / pow(TAU * SUSPENSION_FREQUENCY, 2.0)
	var ray_length := RAY_START + SUSPENSION_LENGTH * 0.5
	for i in 4:
		var origin := car.global_transform * _wheel_offsets[i]
		var query := PhysicsRayQueryParameters3D.create(origin, origin - up * ray_length, 1)
		var result := space.intersect_ray(query)
		if result.is_empty():
			car.wheel_drop[i] = lerpf(car.wheel_drop[i], SUSPENSION_LENGTH * 0.5, 0.2)
			continue
		car.grounded_wheels += 1
		var distance := origin.distance_to(result.position)
		var compression := RAY_START - distance + sag
		var offset := origin - car.global_position
		var point_velocity := car.linear_velocity + car.angular_velocity.cross(offset - car.global_transform.basis * car.center_of_mass)
		var force := _spring * compression - _damping * point_velocity.dot(up)
		if force > 0.0:
			car.apply_force(up * minf(force, car.mass * 30.0), offset)
		car.wheel_drop[i] = lerpf(car.wheel_drop[i], distance - RAY_START, 0.5)


func apply_engine(delta: float) -> void:
	var forward := -car.global_transform.basis.z
	var speed := car.forward_speed()
	var top := (car.data.turbo_speed if car.turbo.active else car.data.top_speed) / Car.KMH
	var change := 0.0
	if car.input.drift or car.input.brake:
		change = -signf(speed) * minf(_braking_power(), absf(speed) / delta)
	elif car.input.throttle > 0.0:
		if speed < -0.5:
			change = car.data.brake_deceleration
		else:
			var power := car.data.turbo_acceleration if car.turbo.active else car.data.acceleration
			change = power * car.input.throttle * clampf(1.0 - pow(maxf(speed, 0.0) / top, 4.0), -0.25, 1.0)
	elif car.input.throttle < 0.0:
		if speed > 0.5:
			change = -car.data.brake_deceleration
		elif speed > -car.data.reverse_speed / Car.KMH:
			change = -car.data.acceleration * 0.7
	else:
		change = -signf(speed) * minf(car.data.coast_deceleration, absf(speed) / delta)
	var traction := car.grounded_wheels / 4.0
	car.apply_central_force(forward * change * car.mass * traction)


func _braking_power() -> float:
	if car.input.brake:
		return car.data.brake_deceleration
	var turning := clampf(absf(car.input.steer) * 1.5, 0.0, 1.0) if car.drifting else 0.0
	var sliding := car.data.drift_gas_deceleration if car.input.throttle > 0.0 else car.data.drift_deceleration
	return lerpf(car.data.handbrake_deceleration, sliding, turning)


func apply_grip(delta: float) -> void:
	var right := car.global_transform.basis.x
	var sideways := right.dot(car.linear_velocity)
	var strength := car.data.drift_grip if car.drifting else car.data.grip
	var removed := sideways * (1.0 - exp(-strength * delta)) * car.grounded_wheels / 4.0
	car.apply_central_impulse(-right * removed * car.mass)
	if car.drifting and car.input.throttle > 0.0 and car.forward_speed() > 0.0:
		# With gas, a slide is carried into the new direction. The total speed never grows.
		var flat := Vector2(car.forward_speed(), sideways)
		var left_over := sideways - removed
		var limit := sqrt(maxf(flat.length_squared() - left_over * left_over, 0.0))
		var gained := minf(absf(removed) * car.data.drift_carry, maxf(limit - flat.x, 0.0))
		car.apply_central_impulse(-car.global_transform.basis.z * gained * car.mass)


func apply_steering(delta: float) -> void:
	var speed := car.forward_speed()
	var up := car.global_transform.basis.y
	# Turning fades in from standstill and calms down at very high speed.
	var authority := clampf(absf(speed) / 7.0, 0.0, 1.0) * lerpf(1.0, 0.62, clampf(absf(speed) / 40.0, 0.0, 1.0))
	var wanted := -car.input.steer * car.data.turn_rate * authority * signf(speed if absf(speed) > 0.3 else 1.0)
	if car.drifting:
		wanted *= car.data.drift_turn_multiplier
	var current := up.dot(car.angular_velocity)
	car.angular_velocity += up * (wanted - current) * (1.0 - exp(-9.0 * delta))


func apply_air_control(delta: float) -> void:
	var axes := car.global_transform.basis
	car.angular_velocity += axes.y * -car.input.steer * 1.2 * delta
	# Gently level the car so jumps land on the wheels.
	var correction := axes.y.cross(Vector3.UP)
	car.angular_velocity += correction * 3.5 * delta
