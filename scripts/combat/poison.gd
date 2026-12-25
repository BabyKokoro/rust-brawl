class_name Poison
extends RefCounted
## Damage over time on one car. New poison starts the time again but never adds up.

const STEP := 0.5  ## Seconds between two bites.

var car: Car
var time: float = 0.0  ## Seconds left.

var _per_second: float = 0.0
var _attacker: Car
var _wait: float = 0.0


func _init(owner_car: Car) -> void:
	car = owner_car


func start(per_second: float, duration: float, attacker: Car) -> void:
	if time <= 0.0:
		_wait = STEP
	_per_second = per_second
	time = duration
	_attacker = attacker


func clear() -> void:
	time = 0.0


func update(delta: float) -> void:
	if time <= 0.0:
		return
	time = maxf(time - delta, 0.0)
	_wait -= delta
	# The last bite falls together with the end.
	if _wait <= 0.001 or (time == 0.0 and _wait < STEP * 0.5):
		_wait += STEP
		car.health.take(_per_second * STEP, _attacker if is_instance_valid(_attacker) else null)
