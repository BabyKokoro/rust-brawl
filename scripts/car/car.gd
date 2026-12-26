class_name Car
extends RigidBody3D
## Arcade car: four rays act as suspension, and grip is applied to the whole body.

## Surface is "metal", "concrete", "wood", "barrel", "rubber" or "car".
signal hit(strength: float, surface: String)
## A light prop was knocked over. Speed is in metres per second.
signal bumped(speed: float, surface: String)
signal rammed(victim: Car, damage: float)

const KMH := 3.6
const SUSPENSION_LENGTH := 0.42
const SUSPENSION_FREQUENCY := 2.3
const SUSPENSION_DAMPING := 0.62
const RAY_START := 0.9
const MIN_HIT_SPEED := 3.0
const WRECK_DAMP := 0.8  ## A wreck scrapes over the ground and soon lies still.

@export var data: CarData

var driver: Driver
var input := DriverInput.new()
var turbo := Turbo.new()
var recovery: Recovery
var health: CarHealth
var gun: Gun
var ability: Ability
var slot: WeaponSlot
var collects_items: bool = true  ## Practice targets leave them to the player.
var shocked: float = 0.0  ## Seconds without turbo and weapons.
var poison := Poison.new(self)
var hit_area := Area3D.new()  ## What bullets can hit. It covers the wheels and the roof too.
var title: String = ""
var paint_hue: float = 0.0  ## Turns the paint into another color, 0 to 1.
var grounded_wheels: int = 0
var drifting: bool = false
var wheel_drop := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])

var _last_velocity := Vector3.ZERO
var _touched_surface: String = ""
var _touched_car: Car = null
var _bump_speed: float = 0.0
var _bump_surface: String = ""
var _ram_wait: float = 0.0
var _kicker: PropKicker
var _speed_before_crash := Vector3.ZERO
var _wheel_offsets: PackedVector3Array
var _spring: float = 0.0
var _damping: float = 0.0


func _ready() -> void:
	add_to_group(&"cars")
	recovery = Recovery.new(self)
	health = CarHealth.new(data)
	health.car = self
	ability = Ability.create(data.ability_id, self)
	health.damaged.connect(func(amount: float, _attacker: Car) -> void: _charge_from(amount))
	gun = Gun.new(self, data.weapon)
	slot = WeaponSlot.new(self)
	health.destroyed.connect(_on_destroyed)
	_kicker = PropKicker.new(self)
	_add_hit_area()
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
	collision_mask = 7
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


func _add_hit_area() -> void:
	var box := BoxShape3D.new()
	box.size = data.hit_size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = data.hit_size.y * 0.5
	hit_area.add_child(shape)
	hit_area.collision_layer = 8
	hit_area.collision_mask = 0
	hit_area.monitoring = false
	add_child(hit_area)


func place(at: Transform3D) -> void:
	recovery.reset(at)
	teleport(at)


func teleport(at: Transform3D) -> void:
	global_transform = at
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_last_velocity = Vector3.ZERO
	wheel_drop.fill(0.0)
	reset_physics_interpolation()


func forward_speed() -> float:
	return -global_transform.basis.z.dot(linear_velocity)


func speed_kmh() -> float:
	return forward_speed() * KMH


func _physics_process(delta: float) -> void:
	input.clear()
	health.update(delta)
	poison.update(delta)
	_detect_hits(delta)
	if not health.alive:
		_last_velocity = linear_velocity
		drifting = false
		turbo.active = false
		return
	if driver:
		driver.drive(self, input, delta)
	shocked = maxf(shocked - delta, 0.0)
	if shocked > 0.0:
		input.fire = false
		input.fire_slot = false
		input.turbo = false
	if ability:
		ability.update(delta)
		if ability.is_active() and ability is Stampede:
			input.steer *= ability.rules["steering"]
			input.drift = false
	_apply_suspension()
	drifting = input.drift and grounded_wheels > 1 and absf(speed_kmh()) > 12.0
	turbo.update(data, input.turbo and input.throttle > 0.0 and not input.drift and not input.brake, drifting and absf(input.steer) > 0.2, delta)
	if grounded_wheels > 0:
		if ability is Stampede and ability.is_active():
			(ability as Stampede).drive(delta)
		else:
			_apply_engine(delta)
		_apply_grip(delta)
		_apply_steering(delta)
	else:
		_apply_air_control(delta)
	if ability is Stampede and ability.is_active():
		# Heavy and low: the charging car does not climb over what it hits.
		angular_velocity.x *= 0.8
		angular_velocity.z *= 0.8
		if linear_velocity.y > 1.5:
			linear_velocity.y = 1.5
	recovery.update(delta)
	gun.update(delta)
	slot.update(delta)
	_kicker.update()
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
	if input.drift or input.brake:
		change = -signf(speed) * minf(_braking_power(), absf(speed) / delta)
	elif input.throttle > 0.0:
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


func _braking_power() -> float:
	if input.brake:
		return data.brake_deceleration
	var turning := clampf(absf(input.steer) * 1.5, 0.0, 1.0) if drifting else 0.0
	var sliding := data.drift_gas_deceleration if input.throttle > 0.0 else data.drift_deceleration
	return lerpf(data.handbrake_deceleration, sliding, turning)


func _apply_grip(delta: float) -> void:
	var right := global_transform.basis.x
	var sideways := right.dot(linear_velocity)
	var strength := data.drift_grip if drifting else data.grip
	var removed := sideways * (1.0 - exp(-strength * delta)) * grounded_wheels / 4.0
	apply_central_impulse(-right * removed * mass)
	if drifting and input.throttle > 0.0 and forward_speed() > 0.0:
		# With gas, a slide is carried into the new direction. The total speed never grows.
		var flat := Vector2(forward_speed(), sideways)
		var left_over := sideways - removed
		var limit := sqrt(maxf(flat.length_squared() - left_over * left_over, 0.0))
		var gained := minf(absf(removed) * data.drift_carry, maxf(limit - flat.x, 0.0))
		apply_central_impulse(-global_transform.basis.z * gained * mass)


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


## Brings a destroyed car back with full HP.
func revive(at: Transform3D) -> void:
	health.reset(Rules.combat("spawn_protection"))
	gun.reset()
	shocked = 0.0
	poison.clear()
	if ability:
		ability.reset()
	linear_damp = 0.0
	turbo.charge = 1.0
	place(at)


func _charge_from(amount: float) -> void:
	if ability:
		ability.on_damage_taken(amount)


func deal_damage(victim: Car, amount: float) -> float:
	if data.rear_bonus > 0.0 and is_behind(victim):
		amount *= 1.0 + data.rear_bonus
	var dealt := victim.health.take(amount, self)
	if ability:
		ability.on_damage_dealt(dealt)
	return dealt


## True when this car sits in the back quarter of the other one.
func is_behind(other: Car) -> bool:
	var offset := (global_position - other.global_position).normalized()
	return offset.dot(other.global_transform.basis.z) > 0.7


func _on_destroyed(_attacker: Car) -> void:
	poison.clear()
	slot.clear()
	linear_damp = WRECK_DAMP
	linear_velocity = linear_velocity * 0.5 + Vector3.UP * Rules.combat("wreck_jump")
	angular_velocity = Vector3(randf_range(-2.5, 2.5), randf_range(-1.5, 1.5), randf_range(-3.0, 3.0))


func _detect_hits(delta: float) -> void:
	_ram_wait = maxf(_ram_wait - delta, 0.0)
	if _touched_car and _ram_wait <= 0.0 and health.alive:
		_ram(_touched_car)
	if _bump_speed > 2.0:
		bumped.emit(_bump_speed, _bump_surface)
	var change := (linear_velocity - _last_velocity)
	change.y = 0.0
	if change.length() > MIN_HIT_SPEED and _last_velocity != Vector3.ZERO and not _touched_surface.is_empty():
		hit.emit(change.length(), _touched_surface)
		if ability is Stampede and ability.is_active() and _touched_surface != "car" and change.length() > 8.0:
			(ability as Stampede).hit_wall()


## The car that drives into the other one deals the damage. Head-on, both share it.
func _ram(other: Car) -> void:
	if ability is Stampede and ability.is_active():
		(ability as Stampede).strike(other)
		return
	var direction := (other.global_position - global_position).normalized()
	var closing := (_speed_before_crash - other._speed_before_crash).dot(direction)
	if closing <= 0.0:
		return
	var share := maxf(_speed_before_crash.dot(direction), 0.0) / closing
	var damage := CarHealth.ram_damage(closing * KMH, share, data.ram_multiplier)
	if damage <= 0.0:
		return
	_ram_wait = Rules.combat("ram_repeat_delay")
	rammed.emit(other, deal_damage(other, damage))


## Runs for every car before any car moves on, so both sides still know their speed before the crash.
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	_speed_before_crash = _last_velocity
	_touched_surface = ""
	_touched_car = null
	_bump_speed = 0.0
	for i in state.get_contact_count():
		# Landing on the ground is not a crash.
		if absf(state.get_contact_local_normal(i).y) > 0.7:
			continue
		var other := state.get_contact_collider_object(i)
		if other is Car:
			_touched_surface = "car"
			_touched_car = other
		elif other is LooseBody:
			var speed := (_last_velocity - (other as LooseBody).linear_velocity).length()
			if speed > _bump_speed:
				_bump_speed = minf(speed, _last_velocity.length())
				_bump_surface = other.get_meta(&"surface")
		elif other:
			_touched_surface = other.get_meta(&"surface", "concrete")
