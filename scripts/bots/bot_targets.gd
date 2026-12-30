class_name BotTargets
extends RefCounted
## Whom a bot goes for. Every character has a rule of its own, and grudges change it.

const PROTECTED := 0.5  ## Seconds. A car that comes back cannot be hurt, so nobody goes for it yet.

var _car: Car
var _info: Dictionary
var _tactics: int
var _senses: BotSenses
var _memory: BotMemory


func _init(car: Car, info: Dictionary, level: Dictionary, senses: BotSenses, memory: BotMemory) -> void:
	_car = car
	_info = info
	_tactics = int(level["tactics_level"])
	_senses = senses
	_memory = memory


## The most interesting car it knows of, or null. The one it is after now has a small advantage.
func pick(current: BotSenses.Sighting) -> BotSenses.Sighting:
	var best: BotSenses.Sighting = null
	var best_score := -INF
	for sighting in _senses.rivals():
		if sighting.car.health.protection > PROTECTED and sighting.age < 0.5:
			continue
		var score := _interest(sighting, current)
		if score > best_score:
			best_score = score
			best = sighting
	return best


func _interest(sighting: BotSenses.Sighting, current: BotSenses.Sighting) -> float:
	var near := 1.0 - clampf(_car.global_position.distance_to(sighting.place) / 95.0, 0.0, 1.0)
	var danger := _memory.danger_of(sighting.car)
	var score := 0.0
	match _info["target_rule"]:
		"nearest_or_attacker": score = near + danger * 0.8
		"weakest": score = (1.0 - sighting.health) + near * 0.5 + (0.6 if not _senses.faces_me(sighting) else 0.0)
		"biggest_threat": score = danger * 0.8 + near * 0.5 + (0.35 if _fits(sighting) else 0.0) + (0.25 if _senses.faces_me(sighting) else 0.0)
		_: score = near * 0.8 + danger * 0.3
	if _memory.grudge_against(sighting.car):
		score += 0.7
	if current and sighting.car == current.car:
		score += 0.45
	if _tactics >= 2:
		score += (1.0 - sighting.health) * 0.3
	if _info["style"] == "snipe" and _senses.is_pressing(sighting, _info["threat_range"]):
		# Whoever comes close is the danger, however good a target somebody far away is.
		score += Bots.rule("threat_worth")
	elif _info["style"] == "snipe" and sighting.age > BotFight.HIDDEN:
		# It does not go after anyone, so it rather shoots at somebody it can see.
		score -= 0.8
	return score - sighting.age * 0.08


## At the distance it likes to fight from.
func _fits(sighting: BotSenses.Sighting) -> bool:
	var distance := _car.global_position.distance_to(sighting.place)
	return distance > float(_info["range_min"]) and distance < float(_info["range_max"])
