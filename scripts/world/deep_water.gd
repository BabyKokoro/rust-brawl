class_name DeepWater
extends Node
## Cars that fall off the dock sink, lose HP and come back where they last stood safely.
## Whoever attacked them just before gets the credit.

signal splashed(at: Vector3, speed: float)

var _arena: Arena
var _wet: Dictionary = {}


func _init(arena: Arena) -> void:
	_arena = arena


func _physics_process(_delta: float) -> void:
	for car: Car in get_tree().get_nodes_in_group(&"cars"):
		var under := car.global_position.y < _arena.sea_level() - 0.3
		if under and not _wet.has(car):
			_wet[car] = true
			splashed.emit(Vector3(car.global_position.x, _arena.sea_level(), car.global_position.z), absf(car.linear_velocity.y))
			car.linear_velocity *= 0.35
			_punish(car)
		elif not under:
			_wet.erase(car)
	for car: Variant in _wet.keys():
		if not is_instance_valid(car):
			_wet.erase(car)


func _punish(car: Car) -> void:
	if not car.health.alive:
		return
	# Armor does not help against water.
	var amount := _arena.fall_rule("damage", 0.0) / (1.0 - car.health.armor)
	var pusher := car.health.last_attacker()
	if pusher:
		pusher.deal_damage(car, amount)
	else:
		car.health.take(amount, null)
