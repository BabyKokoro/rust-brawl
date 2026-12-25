class_name BulletStorm
extends Ability
## EMBER: the roof gun fires very fast for three seconds without getting hot.

var _wait: float = 0.0
var _left: int = 0


func _begin() -> void:
	_wait = 0.0
	_left = roundi(rules["duration"] * rules["fire_rate"])
	car.gun.heat = 0.0
	car.gun.cooling = false


func _run(delta: float) -> void:
	_wait -= delta
	while _wait <= 0.0 and _left > 0:
		_left -= 1
		_wait += 1.0 / rules["fire_rate"]
		car.gun.shoot_once(rules["damage"])
