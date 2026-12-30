class_name BotMarks
extends RefCounted
## Whom the gun shoots at. That is not always the car the bot drives after: of everyone it sees in front
## of its gun it takes the one with the smallest part of its HP left.
## Somebody who comes close comes first, because that one is the danger.

const HOLD := 1.0  ## Seconds it stays with one car, so the gun does not jump between two.
const CLEARLY := 0.05  ## So much less of its HP the next one must have.
const EDGE := 3.0  ## Degrees past the limit of the gun, for a car that is just leaving.

var _car: Car
var _senses: BotSenses
var _reach: float
var _limit: float
var _threat_range: float
var _mark: BotSenses.Sighting = null
var _held: float = 0.0


func _init(car: Car, senses: BotSenses, reach: float, threat_range := 0.0) -> void:
	_car = car
	_senses = senses
	_reach = reach
	_threat_range = threat_range
	_limit = deg_to_rad(car.data.weapon.aim_limit + EDGE)


## The car to shoot at, or null when nobody stands in front of the gun.
func pick(delta: float) -> BotSenses.Sighting:
	_held += delta
	var is_good := _mark != null and is_instance_valid(_mark.car) and _can_shoot(_mark)
	if is_good and _car.ability is BulletStorm and _car.ability.state != Ability.State.CHARGING:
		# Three seconds are short, so all of them go to one car.
		return _mark
	var is_urgent := is_good and _senses.is_pressing(_mark, _threat_range)
	var list := _senses.visible_rivals().filter(_can_shoot)
	var pressing := list.filter(func(one: BotSenses.Sighting) -> bool: return _senses.is_pressing(one, _threat_range))
	if is_good and _held < HOLD and (is_urgent or pressing.is_empty()):
		return _mark
	if not pressing.is_empty():
		list = pressing
	var best: BotSenses.Sighting = _mark if is_good and (is_urgent or pressing.is_empty()) else null
	for sighting: BotSenses.Sighting in list:
		if sighting != best and (best == null or sighting.health < best.health - (CLEARLY if best == _mark else 0.0)):
			best = sighting
	if best != _mark:
		_mark = best
		_held = 0.0
	return _mark


func _can_shoot(sighting: BotSenses.Sighting) -> bool:
	return sighting.age < 0.4 and sighting.car.health.alive and sighting.car.health.protection <= 0.0 \
		and _car.global_position.distance_to(sighting.place) < _reach \
		and absf(BotMoves.angle_to(_car, sighting.place)) < _limit
