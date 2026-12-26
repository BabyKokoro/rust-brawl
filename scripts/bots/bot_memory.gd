class_name BotMemory
extends RefCounted
## Who hurt this bot, whom it is angry at, and who took its items.

signal angered(at_car: Car)

var _hurt: Dictionary = {}  ## Car to the damage it dealt lately.
var _grudges: Dictionary = {}  ## Car to the seconds that are left.
var _info: Dictionary


func _init(info: Dictionary) -> void:
	_info = info


func update(delta: float) -> void:
	for car: Variant in _hurt.keys():
		_hurt[car] -= delta * 1.5
		if not is_instance_valid(car) or _hurt[car] <= 0.0:
			_hurt.erase(car)
	for car: Variant in _grudges.keys():
		_grudges[car] -= delta
		if not is_instance_valid(car) or _grudges[car] <= 0.0:
			_grudges.erase(car)


func on_hurt(attacker: Car, amount: float) -> void:
	_hurt[attacker] = _hurt.get(attacker, 0.0) + amount
	if _hurt[attacker] >= Bots.rule("grudge_damage"):
		_resent(attacker, _info["grudge_time"])


func on_robbed(thief: Car) -> void:
	_resent(thief, _info["item_grudge_time"])


## Revenge is done.
func settle(car: Car) -> void:
	_grudges.erase(car)
	_hurt.erase(car)


func grudge_against(car: Car) -> bool:
	return _grudges.has(car)


## 0 to 1.
func danger_of(car: Car) -> float:
	return clampf(_hurt.get(car, 0.0) / 30.0, 0.0, 1.0)


func _resent(car: Car, time: float) -> void:
	var is_new := not _grudges.has(car)
	_grudges[car] = maxf(_grudges.get(car, 0.0), time)
	if is_new:
		angered.emit(car)
