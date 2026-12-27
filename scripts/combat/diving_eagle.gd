class_name DivingEagle
extends Node3D
## The attack of Sky Strike on its way down. It stays on its spot, even when TALON is gone.

signal landed(at: Vector3)

const AFTER := 1.0  ## Seconds for the view to finish.

var delay: float
var time_left: float
var radius: float
var light_radius: float  ## Only for the look.
var wind_radius: float
var has_landed: bool = false

var _owner_car: Car
var _rules: Dictionary


func _init(owner_car: Car, rules: Dictionary) -> void:
	_owner_car = owner_car
	_rules = rules
	delay = rules["delay"]
	time_left = delay
	radius = rules["radius"]
	light_radius = rules["light_radius"]
	wind_radius = rules["wind_radius"]
	add_to_group(&"ground_dangers")


func _physics_process(delta: float) -> void:
	time_left -= delta
	if not has_landed and time_left <= 0.0:
		has_landed = true
		_strike()
		landed.emit(global_position)
	if time_left < -AFTER:
		queue_free()


func _strike() -> void:
	var attacker: Car = _owner_car if is_instance_valid(_owner_car) else null
	for car: Car in get_tree().get_nodes_in_group(&"cars"):
		if car == attacker or not car.health.alive:
			continue
		var away := car.global_position - global_position
		if absf(away.y) > float(_rules["reach_height"]):
			continue
		away.y = 0.0
		var distance := away.length()
		if distance > wind_radius:
			continue
		# A wheel inside the circle is enough.
		if distance - car.data.hit_size.x * 0.5 <= radius:
			_hurt(car, attacker)
		var strength := lerpf(1.0, 0.45, distance / wind_radius)
		away = away.normalized() if distance > 0.3 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
		car.linear_velocity += (away * float(_rules["wind_push"]) + Vector3.UP * float(_rules["wind_lift"])) * strength
		car.angular_velocity += away.cross(Vector3.DOWN) * float(_rules["spin"]) * strength


func _hurt(car: Car, attacker: Car) -> void:
	if attacker:
		attacker.deal_damage(car, _rules["damage"])
	else:
		car.health.take(_rules["damage"], null)
