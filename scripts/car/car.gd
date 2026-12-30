class_name Car
extends RigidBody3D
## A car and everything it carries. How it drives is in CarMotion, and its looks are in CarVisual.

## Surface is "metal", "concrete", "wood", "barrel", "rubber" or "car".
signal hit(strength: float, surface: String)
## A light prop was knocked over. Speed is in metres per second.
signal bumped(speed: float, surface: String)
signal rammed(victim: Car, damage: float)

const KMH := 3.6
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
var frozen: bool = false  ## Before the start and after the end of a match.
var poison := Poison.new(self)
var hit_area := Area3D.new()  ## What bullets can hit. It covers the wheels and the roof too.
var title: String = ""
var is_mine: bool = false  ## The car of the person at the keyboard, also when a bot drives it.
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
var _motion: CarMotion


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
	# Whoever attacks gives up the protection after a respawn.
	gun.fired.connect(func(_from: Vector3, _to: Vector3, _hit: Dictionary) -> void: health.protection = 0.0)
	slot.launched.connect(func(_shot: Node3D) -> void: health.protection = 0.0)
	ability.started.connect(func() -> void: health.protection = 0.0)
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
	_motion = CarMotion.new(self)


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


## Radians from the nose to a place, positive to the right.
func angle_to(at: Vector3) -> float:
	var local := global_transform.affine_inverse() * at
	return atan2(local.x, -local.z)


## Metres to a place, without the height.
func gap_to(at: Vector3) -> float:
	return RouteMap.flat(global_position).distance_to(RouteMap.flat(at))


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
	if frozen:
		input.brake = true
	elif driver:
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
	_motion.apply_suspension()
	drifting = input.drift and grounded_wheels > 1 and absf(speed_kmh()) > 12.0
	turbo.update(data, input.turbo and input.throttle > 0.0 and not input.drift and not input.brake, drifting and absf(input.steer) > 0.2, delta)
	_move(delta)
	recovery.update(delta)
	gun.update(delta)
	slot.update(delta)
	_kicker.update()
	_last_velocity = linear_velocity


func _move(delta: float) -> void:
	var charge := ability as Stampede if ability is Stampede and ability.is_active() else null
	if grounded_wheels > 0:
		if charge:
			charge.drive(delta)
		else:
			_motion.apply_engine(delta)
		_motion.apply_grip(delta)
		_motion.apply_steering(delta)
	else:
		_motion.apply_air_control(delta)
	if charge:
		# Heavy and low: the charging car does not climb over what it hits.
		angular_velocity.x *= 0.8
		angular_velocity.z *= 0.8
		# Only when needed: setting the speed takes back the push of this step.
		if linear_velocity.y > 1.5:
			linear_velocity.y = 1.5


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
