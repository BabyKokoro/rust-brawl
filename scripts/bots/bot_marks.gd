class_name BotMarks
extends RefCounted
## Whom the gun shoots at. That is not always the car the bot drives after: of everyone it sees in front
## of its gun it takes the one with the least HP left.

const HOLD := 1.0  ## Seconds it stays with one car, so the gun does not jump between two.
const CLEARLY := 4.0  ## So much less HP the next one must have.
const EDGE := 3.0  ## Degrees past the limit of the gun, for a car that is just leaving.

var _car: Car
var _senses: BotSenses
var _reach: float
var _limit: float
var _mark: BotSenses.Sighting = null
var _held: float = 0.0


func _init(car: Car, senses: BotSenses, reach: float) -> void:
	_car = car
	_senses = senses
	_reach = reach
	_limit = deg_to_rad(car.data.weapon.aim_limit + EDGE)


## The car to shoot at, or null when nobody stands in front of the gun.
func pick(delta: float) -> BotSenses.Sighting:
	_held += delta
	var is_good := _mark != null and is_instance_valid(_mark.car) and _can_shoot(_mark)
	if is_good and _held < HOLD:
		return _mark
	var best: BotSenses.Sighting = _mark if is_good else null
	for sighting in _senses.visible_rivals():
		if sighting != best and _can_shoot(sighting) and (best == null or hp_of(sighting) < hp_of(best) - (CLEARLY if best == _mark else 0.0)):
			best = sighting
	if best != _mark:
		_mark = best
		_held = 0.0
	return _mark


## The HP bar above a car and its kind tell every driver how much is left.
static func hp_of(sighting: BotSenses.Sighting) -> float:
	return sighting.health * sighting.car.health.max_hp


func _can_shoot(sighting: BotSenses.Sighting) -> bool:
	return sighting.age < 0.4 and sighting.car.health.alive and sighting.car.health.protection <= 0.0 \
		and _car.global_position.distance_to(sighting.place) < _reach \
		and absf(BotMoves.angle_to(_car, sighting.place)) < _limit
