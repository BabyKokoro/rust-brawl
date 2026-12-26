class_name VenomCloud
extends Node3D
## A poison cloud on the ground. It poisons every car inside, except the one that made it.

const HEIGHT := 4.0

var radius: float
var time_left: float
var total_time: float

var _owner_car: Car
var _rules: Dictionary


func _init(owner_car: Car, rules: Dictionary) -> void:
	_owner_car = owner_car
	_rules = rules
	radius = rules["cloud_radius"]
	total_time = rules["cloud_time"]
	time_left = total_time
	add_to_group(&"ground_dangers")


func _physics_process(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0:
		queue_free()
		return
	var attacker: Car = _owner_car if is_instance_valid(_owner_car) else null
	for car: Car in get_tree().get_nodes_in_group(&"cars"):
		if car == attacker or not car.health.alive or car.health.protection > 0.0:
			continue
		var offset := car.global_position - global_position
		if Vector2(offset.x, offset.z).length() <= radius and absf(offset.y) < HEIGHT:
			car.poison.start(_rules["poison_per_second"], _rules["poison_time"], attacker)
