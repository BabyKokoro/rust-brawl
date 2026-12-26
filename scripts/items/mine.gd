class_name Mine
extends Node3D
## A mine that lies behind the car that dropped it. After a second it is armed for everyone.

signal burst(at: Vector3)
signal armed

const WALLS := 1
const BEHIND := 4.2  ## Far enough that a parked car does not set off its own mine.
const GRAVITY := 14.0
const LIE_HEIGHT := 0.32

var kind: String = "mine"
var shooter: Car
var info: Dictionary = Items.info("mine")
var age: float = 0.0
var is_armed: bool = false

var _fall: float = 0.0
var _drift: Vector3
var _landed: bool = false


func _init(owner_car: Car) -> void:
	shooter = owner_car


func _ready() -> void:
	add_to_group(&"mines")
	global_position = shooter.global_transform * Vector3(0.0, 0.8, BEHIND)
	_drift = shooter.linear_velocity * 0.25
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	age += delta
	if age > float(info["life"]) or global_position.y < Recovery.LOWEST:
		queue_free()
		return
	if not _landed:
		_drop(delta)
	if not is_armed and age >= float(info["arm_time"]):
		is_armed = true
		armed.emit()
	if is_armed:
		_look_for_cars()


func _drop(delta: float) -> void:
	_fall += GRAVITY * delta
	var step := (_drift + Vector3.DOWN * _fall) * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, global_position + step + Vector3.DOWN * LIE_HEIGHT, WALLS)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		global_position += step
		return
	if hit.normal.y < 0.5:  # A wall: fall straight down along it.
		_drift = Vector3.ZERO
		return
	global_position = hit.position + hit.normal * LIE_HEIGHT
	_landed = true


func _look_for_cars() -> void:
	for car: Car in get_tree().get_nodes_in_group(&"cars"):
		if car.health.alive and _distance_to(car) < float(info["trigger_radius"]):
			_explode(car)
			return


## From the mine to the nearest side of the car.
func _distance_to(car: Car) -> float:
	var local := car.global_transform.affine_inverse() * global_position
	var half := car.data.hit_size * 0.5
	return Vector3(maxf(absf(local.x) - half.x, 0.0), maxf(absf(local.y - half.y) - half.y, 0.0), maxf(absf(local.z) - half.z, 0.0)).length()


func _explode(victim: Car) -> void:
	var push: float = info["push"]
	victim.linear_velocity = victim.linear_velocity * 0.6 + Vector3.UP * push * 0.6
	victim.angular_velocity += Vector3(randf_range(-1.2, 1.2), 0.0, randf_range(-1.2, 1.2))
	if is_instance_valid(shooter) and shooter != victim:
		shooter.deal_damage(victim, info["damage"])
	else:
		victim.health.take(info["damage"], null)
	burst.emit(global_position)
	queue_free()
