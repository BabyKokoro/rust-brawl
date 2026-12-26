class_name Missile
extends Node3D
## A flying missile. With a target it follows it with limited turning, so a sharp turn or a wall
## saves the target. A Heavy Rocket has no seeker and flies straight.

signal burst(at: Vector3)

const RADIUS := 0.35
const START := Vector3(0.75, 1.55, -1.2)
const SAFE_TIME := 0.15  ## It cannot hit its own car just after the launch.

static var _left: bool = false

var shooter: Car
var kind: String
var target: Car
var info: Dictionary
var velocity: Vector3

var _age: float = 0.0


func _init(owner_car: Car, weapon: String, locked: Car) -> void:
	shooter = owner_car
	kind = weapon
	target = locked
	info = Items.info(kind)


func _ready() -> void:
	add_to_group(&"missiles")
	_left = not _left
	var side := -1.0 if _left else 1.0
	var from := shooter.global_transform * (START * Vector3(side if kind == "homing_missile" else 0.0, 1.0, 1.0))
	var ahead := shooter.gun.direction()
	if kind == "heavy_rocket" or target == null:
		# It starts beside the gun, but arrives where the crosshair is.
		var hit := Gun.cast(shooter, shooter.gun.pivot(), ahead, 80.0)
		var goal: Vector3 = hit.position if not hit.is_empty() else shooter.gun.pivot() + ahead * 80.0
		if goal.distance_to(from) > 6.0:
			ahead = (goal - from).normalized()
	velocity = ahead * float(info["speed_kmh"]) / Car.KMH
	look_at_from_position(from, from + velocity)
	reset_physics_interpolation()


func is_after(car: Car) -> bool:
	return target == car


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > float(info["life"]):
		_explode(global_position, null)
		return
	_steer(delta)
	var next := global_position + velocity * delta
	var hit := _look_ahead(next)
	if not hit.is_empty():
		_explode(hit.position, hit.collider as Car if hit.collider is Car else null, hit.collider)
		return
	look_at_from_position(next, next + velocity)


func _steer(delta: float) -> void:
	if not is_instance_valid(target) or not target.health.alive:
		target = null
		return
	var offset := target.global_position + Vector3.UP * 0.9 - global_position
	var angle := velocity.angle_to(offset)
	if angle > 1.4:
		# It flew past. A missile that turns around would be impossible to escape.
		target = null
		return
	if angle > 0.001:
		velocity = velocity.slerp(offset.normalized() * velocity.length(), minf(float(info["turn_rate"]) * delta / angle, 1.0))


func _look_ahead(to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(global_position, to + velocity.normalized() * RADIUS, Gun.HIT_LAYERS)
	query.collide_with_areas = true
	if is_instance_valid(shooter):
		query.exclude = [shooter.hit_area.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit.collider is Area3D:
		hit.collider = (hit.collider as Area3D).get_parent()
	return hit


func _explode(at: Vector3, victim: Car, thing: Object = null) -> void:
	var attacker := shooter if is_instance_valid(shooter) else null
	if victim:
		victim.linear_velocity += velocity.normalized() * float(info["push"]) * 0.5 + Vector3.UP * float(info["push"]) * 0.18
		if attacker:
			attacker.deal_damage(victim, info["damage"])
		else:
			victim.health.take(info["damage"], null)
	elif thing is LooseBody and (thing as LooseBody).explodes:
		(thing as LooseBody).explode(attacker)
	if info.has("splash_damage"):
		Blast.hurt(get_tree(), at, info["splash_radius"], info["splash_damage"], attacker, victim)
	burst.emit(at)
	queue_free()
