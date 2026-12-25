class_name Gun
extends RefCounted
## The basic weapon of a car. It turns with the driver's aim, but only in front of the car.

signal fired(from: Vector3, to: Vector3, hit: Dictionary)
signal overheated

const HIT_LAYERS := 7
const WALLS := 1
const CAR_CENTER := Vector3(0.0, 0.95, 0.0)
const BARREL := Vector3(0.106, 0.30, -1.62)

var car: Car
var data: WeaponData
var heat: float = 0.0  ## 0 to 1.
var cooling: bool = false  ## Overheated and unable to fire.
var firing: bool = false
var yaw: float = 0.0  ## Radians from the front of the car, positive to the left.
var pitch: float = 0.0
var locked: Car = null  ## The car that the next shot is corrected towards.
var aim_point := Vector3.ZERO  ## Where the next shot would land.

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
	locked = null


func pivot() -> Vector3:
	return car.global_transform * car.data.gun_pivot


func update(delta: float) -> void:
	var input := car.input
	var from := pivot()
	var goal := input.aim_point
	if input.auto_aim:
		var nearest := _nearest_target(from)
		goal = nearest.global_transform * CAR_CENTER if nearest else car.global_transform * Vector3(0.0, 0.9, -data.max_range)
	_turn_towards(goal - from, delta)

	var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var direction := car.global_transform.basis * (turn * Vector3.FORWARD)
	locked = _find_assist(from, direction)
	if locked:
		direction = (locked.global_transform * CAR_CENTER - from).normalized()
	var ahead := _cast(from, direction)
	aim_point = ahead.position if not ahead.is_empty() else from + direction * data.max_range
	_update_trigger(delta, input.fire, from, direction)


func _turn_towards(offset: Vector3, delta: float) -> void:
	var local := car.global_transform.basis.inverse() * offset
	var limit := deg_to_rad(data.aim_limit)
	var tilt := deg_to_rad(data.pitch_limit)
	var step := deg_to_rad(data.turn_speed) * delta
	yaw = move_toward(yaw, clampf(atan2(-local.x, -local.z), -limit, limit), step)
	pitch = move_toward(pitch, clampf(atan2(local.y, Vector2(local.x, local.z).length()), -tilt, tilt), step)


func _update_trigger(delta: float, wanted: bool, from: Vector3, direction: Vector3) -> void:
	_wait = maxf(_wait - delta, 0.0)
	firing = wanted and not cooling
	if not firing:
		heat = maxf(heat - delta / data.cooldown, 0.0)
		cooling = cooling and heat > 0.0
		return
	heat += delta / data.heat_limit
	if _wait <= 0.0:
		_wait += 1.0 / data.fire_rate
		_shoot(from, direction)
	if heat >= 1.0:
		heat = 1.0
		cooling = true
		overheated.emit()


func _shoot(from: Vector3, direction: Vector3) -> void:
	_left_barrel = not _left_barrel
	var barrel := BARREL * Vector3(-1.0 if _left_barrel else 1.0, 1.0, 1.0)
	var muzzle := car.global_transform * (car.data.gun_pivot + Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * barrel)
	for i in data.pellets:
		var spread := deg_to_rad(data.spread_degrees)
		var side := direction.cross(Vector3.UP).normalized()
		var aim := direction.rotated(Vector3.UP, randf_range(-spread, spread)).rotated(side, randf_range(-spread, spread) * 0.6)
		var hit := _cast(from, aim)
		if not hit.is_empty():
			_strike(hit, from, aim)
		fired.emit(muzzle, hit.position if not hit.is_empty() else from + aim * data.max_range, hit)


func _strike(hit: Dictionary, from: Vector3, direction: Vector3) -> void:
	var target: Object = hit.collider
	if target is Car:
		(target as Car).health.take(data.damage_at(from.distance_to(hit.position)), car)
	elif target is RigidBody3D:
		var body := target as RigidBody3D
		body.apply_impulse(direction * 60.0 + Vector3.UP * 14.0, hit.position - body.global_position)


func _cast(from: Vector3, direction: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * data.max_range, HIT_LAYERS, [car.get_rid()])
	return car.get_world_3d().direct_space_state.intersect_ray(query)


## The closest visible car in front, for driving without a mouse.
func _nearest_target(from: Vector3) -> Car:
	var best: Car = null
	var best_distance := data.max_range
	for other: Car in _others():
		var offset := other.global_transform * CAR_CENTER - from
		if offset.length() < best_distance and _angle_to(offset) <= deg_to_rad(data.aim_limit) and _can_see(from, other):
			best = other
			best_distance = offset.length()
	return best


func _find_assist(from: Vector3, direction: Vector3) -> Car:
	var best: Car = null
	var best_angle := INF
	for other: Car in _others():
		var offset := other.global_transform * CAR_CENTER - from
		var distance := offset.length()
		if distance > data.max_range:
			continue
		# A car that is close fills more of the view.
		var angle := maxf(direction.angle_to(offset) - atan(1.2 / distance), 0.0)
		if angle > deg_to_rad(data.assist) or angle >= best_angle or _angle_to(offset) > deg_to_rad(data.aim_limit + data.assist):
			continue
		if _can_see(from, other):
			best = other
			best_angle = angle
	return best


func _angle_to(offset: Vector3) -> float:
	var local := car.global_transform.basis.inverse() * offset
	return absf(atan2(-local.x, -local.z))


func _can_see(from: Vector3, other: Car) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, other.global_transform * CAR_CENTER, WALLS)
	return car.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _others() -> Array:
	return car.get_tree().get_nodes_in_group(&"cars").filter(func(other: Car) -> bool: return other != car and other.health.alive)
