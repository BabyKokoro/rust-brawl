class_name Gun
extends RefCounted
## The basic weapon of a car. It turns with the driver's aim, but only in front of the car.
## It never picks or follows a target by itself.

signal fired(from: Vector3, to: Vector3, hit: Dictionary)
signal overheated

## Walls, loose props and the hit areas of cars.
const HIT_LAYERS := 13
const BUMPER_HEIGHT := 0.9
## The crosshair limit is measured at 25 m. Closer things need a slightly wider turn.
const CLOSE_EXTRA := 6.0
## Many small steps of heat may add up to just below 1.
const HEAT_MARGIN := 0.001

var car: Car
var data: WeaponData
var heat: float = 0.0  ## 0 to 1.
var cooling: bool = false  ## Overheated and unable to fire.
var firing: bool = false
var yaw: float = 0.0  ## Radians from the front of the car, positive to the left.
var pitch: float = 0.0
var shows_aim: bool = false  ## Only the player's crosshair needs the value below.
var on_target: bool = false  ## The next shot would hit a car.

var _wait: float = 0.0
var _left_barrel: bool = false


func _init(owner_car: Car, weapon: WeaponData) -> void:
	car = owner_car
	data = weapon


func reset() -> void:
	heat = 0.0
	cooling = false
	firing = false
	yaw = 0.0
	pitch = 0.0
	on_target = false


func pivot() -> Vector3:
	return car.global_transform * car.data.gun_pivot


func update(delta: float) -> void:
	var from := pivot()
	if car.input.aiming:
		_turn_towards(car.input.aim_point - from, delta)
	elif car.input.fire or shows_aim:
		_turn_towards(_point_ahead() - from, delta)
	var aim := direction()
	if shows_aim:
		var ahead := cast(car, from, aim, data.max_range)
		on_target = not ahead.is_empty() and ahead.collider is Car
	_update_trigger(delta, car.input.fire, from, aim)


func direction() -> Vector3:
	return car.global_transform.basis * (Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Vector3.FORWARD)


## One extra shot outside the normal rhythm and heat, used by Bullet Storm.
func shoot_once(damage: float) -> void:
	_shoot(pivot(), direction(), damage)


## Straight ahead at the height of a bumper, for firing without a mouse.
func _point_ahead() -> Vector3:
	var forward := -car.global_transform.basis.z
	var start := car.global_position + car.global_transform.basis.y * BUMPER_HEIGHT
	var hit := cast(car, start, forward, data.max_range)
	return hit.position if not hit.is_empty() else start + forward * data.max_range


func _turn_towards(offset: Vector3, delta: float) -> void:
	var local := car.global_transform.basis.inverse() * offset
	var limit := deg_to_rad(data.aim_limit + CLOSE_EXTRA)
	var tilt := deg_to_rad(data.pitch_limit)
	var step := deg_to_rad(data.turn_speed) * delta
	yaw = move_toward(yaw, clampf(atan2(-local.x, -local.z), -limit, limit), step)
	pitch = move_toward(pitch, clampf(atan2(local.y, Vector2(local.x, local.z).length()), -tilt, tilt), step)


func _update_trigger(delta: float, wanted: bool, from: Vector3, direction: Vector3) -> void:
	# What is left of a tick counts for the next shot, so the fire rate is exact.
	_wait = maxf(_wait - delta, -delta)
	firing = wanted and not cooling
	if _wait > 0.0:
		return
	# The gun only cools down once it could have fired again, so quick single clicks heat it as much as holding.
	if not firing:
		heat = maxf(heat - delta / data.cooldown, 0.0)
		cooling = cooling and heat > 0.0
		return
	_wait += 1.0 / data.fire_rate
	heat += data.heat_per_shot()
	_shoot(from, direction, 0.0)
	if heat >= 1.0 - HEAT_MARGIN:
		heat = 1.0
		cooling = true
		overheated.emit()


## Damage 0 means the normal damage of the weapon.
func _shoot(from: Vector3, direction: Vector3, damage: float) -> void:
	_left_barrel = not _left_barrel
	var barrel := car.data.gun_muzzle * Vector3(-1.0 if _left_barrel else 1.0, 1.0, 1.0)
	var muzzle := car.global_transform * (car.data.gun_pivot + Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * barrel)
	var side := direction.cross(Vector3.UP).normalized()
	var spread := deg_to_rad(data.spread_degrees)
	for i in data.pellets:
		var aim := direction.rotated(Vector3.UP, randf_range(-spread, spread)).rotated(side, randf_range(-spread, spread) * 0.6)
		var hit := cast(car, from, aim, data.max_range)
		if not hit.is_empty():
			_strike(hit, from, aim, damage)
		fired.emit(muzzle, hit.position if not hit.is_empty() else from + aim * data.max_range, hit)


func _strike(hit: Dictionary, from: Vector3, direction: Vector3, damage: float) -> void:
	var target: Object = hit.collider
	if target is Car:
		var victim := target as Car
		var amount := damage if damage > 0.0 else data.damage_at(from.distance_to(hit.position))
		car.deal_damage(victim, amount * victim.health.bullet_guard)
	elif target is RigidBody3D:
		var body := target as RigidBody3D
		if body is LooseBody and (body as LooseBody).explodes:
			(body as LooseBody).explode(car)
			return
		body.apply_impulse(direction * 60.0 + Vector3.UP * 14.0, hit.position - body.global_position)


## Finds the first thing a bullet of this car would hit. A hit area is reported as its car.
static func cast(shooter: Car, from: Vector3, direction: Vector3, distance: float) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * distance, HIT_LAYERS, [shooter.hit_area.get_rid()])
	query.collide_with_areas = true
	var hit := shooter.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit.collider is Area3D:
		hit.collider = (hit.collider as Area3D).get_parent()
	return hit
