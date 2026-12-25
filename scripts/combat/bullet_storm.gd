class_name BulletStorm
extends Ability
## EMBER: the roof gun fires very fast for three seconds without getting hot.
## The brass spins around the car, cuts everyone nearby and stops part of the bullets.

signal cut(victim: Car)

const CUT_STEP := 0.25  ## Seconds between two cuts.

var _wait: float = 0.0
var _left: int = 0
var _cut_wait: float = 0.0


func _begin() -> void:
	_wait = 0.0
	_cut_wait = CUT_STEP
	_left = roundi(rules["duration"] * rules["fire_rate"])
	car.gun.heat = 0.0
	car.gun.cooling = false
	car.health.bullet_guard = rules["bullet_guard"]


func _run(delta: float) -> void:
	_wait -= delta
	while _wait <= 0.0 and _left > 0:
		_left -= 1
		_wait += 1.0 / rules["fire_rate"]
		car.gun.shoot_once(rules["damage"])
	_cut_wait -= delta
	if _cut_wait <= 0.0:
		_cut_wait += CUT_STEP
		for victim in _cars_near(car.global_position, rules["whirl_radius"]):
			victim.health.take(float(rules["whirl_per_second"]) * CUT_STEP, car)
			cut.emit(victim)


func _stop() -> void:
	car.health.bullet_guard = 1.0
