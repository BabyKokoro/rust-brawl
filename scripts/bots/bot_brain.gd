class_name BotBrain
extends RefCounted
## Gives every possible action a value and picks the best one. The character decides what counts most.

enum Action { ROAM, CHASE, ATTACK, ITEM, REPAIR, FLEE, TRAP }

const NOISE := [0.35, 0.12, 0.05, 0.0]  ## How undecided it is, for each tactics level.
const DANGER_RANGE := 45.0
const TRAVEL_SPEED := 16.0  ## Metres per second, about what a bot manages around corners.

var action := Action.ROAM
var target: BotSenses.Sighting = null
var place: ItemField.Place = null  ## The item pad it wants to reach.
var is_stealing: bool = false  ## Someone else wants the item on that pad.

var _car: Car
var _info: Dictionary
var _tactics: int
var _senses: BotSenses
var _memory: BotMemory
var _grab_range: float
var _retreat_will: float
var _retreat_hp: float
var _times_pads: bool
var _weighs_odds: bool
var _is_hurt: bool = false


func _init(car: Car, info: Dictionary, level: Dictionary, senses: BotSenses, memory: BotMemory) -> void:
	_car = car
	_info = info
	_tactics = int(level["tactics_level"])
	_senses = senses
	_memory = memory
	_grab_range = Bots.wit(level, "grab_range", 0.0)
	_retreat_will = Bots.wit(level, "retreat_will", 0.0)
	_retreat_hp = float(info["retreat_hp"]) + float(Bots.wit(level, "retreat_bonus", 0.0))
	_times_pads = Bots.wit(level, "times_pads", false)
	_weighs_odds = Bots.wit(level, "weighs_odds", false)


func think(field: ItemField) -> void:
	target = _pick_target()
	# Once hurt, it stays careful until it is clearly better.
	_is_hurt = _car.health.ratio() < _retreat_hp + (0.15 if _is_hurt else 0.0)
	var quick := 0.0  ## The best item that is almost on the way.
	var item: ItemField.Place = null
	var item_value := 0.0
	var repair: ItemField.Place = null
	var repair_value := 0.0
	if field:
		for pad in field.places:
			# A pad in the air needs a jump.
			if pad.height > 0.0:
				continue
			var near := 1.0 / (1.0 + _distance(pad.at) / 45.0)
			var worth := _worth(pad) * near
			var steals := _can_steal(pad)
			if steals:
				worth = maxf(worth, 0.75)
			if worth > item_value:
				item_value = worth
				item = pad
				is_stealing = steals
			if _distance(pad.at) < _grab_range and _is_known(pad):
				quick = maxf(quick, worth)
			var hope := _hope_for_repair(pad) * near
			if hope > repair_value:
				repair_value = hope
				repair = pad
	var values := _values(item_value, repair_value)
	if quick > 0.4 and target and _distance(target.place) > 9.0:
		# Picks it up in the middle of a fight, like a good player.
		values[Action.ITEM] = maxf(values[Action.ITEM], float(values.get(Action.ATTACK, 0.0)) + 0.2)
	var best := Action.ROAM
	for option: Action in values:
		if option == action:
			values[option] += Bots.rule("stay_bonus")
		values[option] += randf() * float(NOISE[_tactics])
		if values[option] > values[best]:
			best = option
	action = best
	place = repair if best == Action.REPAIR else item


func _values(item_value: float, repair_value: float) -> Dictionary:
	var hp := _car.health.ratio()
	var hurt := _is_hurt
	# RAZE learns to retreat too, but it never likes it.
	var retreat := _retreat_will * minf(0.35 + float(_info["weight_flee"]), 1.0) if hurt else 0.0
	var values := {Action.ROAM: 0.08}
	values[Action.ITEM] = item_value * (float(_info["weight_item"]) + (0.1 if _tactics > 0 else 0.0)) * 1.05
	values[Action.REPAIR] = float(_info["weight_repair"]) * minf(repair_value * 1.7, 1.0) * (1.25 if hurt else (1.0 - hp) * 0.6) + retreat * minf(repair_value * 1.5, 1.0)
	if target == null:
		return values
	var distance := _distance(target.place)
	var grudge := 0.25 if _memory.grudge_against(target.car) else 0.0
	if target.age < 0.6:
		# With an enemy right there, only a collector still thinks of items.
		values[Action.ITEM] *= 1.0 if _info["weight_item"] >= 1.0 or distance > float(_info["range_max"]) else 0.7
		var fits := 1.0 if distance < float(_info["range_max"]) else 0.6
		values[Action.ATTACK] = float(_info["weight_attack"]) * (0.35 + 0.45 * fits) + grudge + (0.12 if not _car.slot.is_empty() else 0.0)
	else:
		values[Action.CHASE] = (float(_info["weight_chase"]) * 0.65 + grudge) * (1.0 - target.age / Bots.rule("forget_after"))
	if hurt and _tactics > 0 and distance < DANGER_RANGE:
		values[Action.FLEE] = float(_info["weight_flee"]) * (0.65 + 0.4 * (1.0 - distance / DANGER_RANGE)) + retreat * 0.6
	if _weighs_odds:
		_weigh_odds(values, hp)
	if _car.slot.kind == "mine" and _tactics > 0:
		values[Action.TRAP] = float(_info["weight_trap"]) * 0.75
	return values


## Leaves when two cars shoot at it, and goes for a car that is nearly done.
func _weigh_odds(values: Dictionary, hp: float) -> void:
	if not values.has(Action.ATTACK):
		return
	var against := 0
	for sighting in _senses.visible_rivals():
		if _faces_me(sighting) and _distance(sighting.place) < 50.0:
			against += 1
	if against >= 2 and hp < 0.75:
		values[Action.ATTACK] -= 0.3 * (0.3 + float(_info["weight_flee"]))
		values[Action.FLEE] = maxf(values.get(Action.FLEE, 0.0), 0.55 * (0.4 + float(_info["weight_flee"])))
	elif _info["target_rule"] == "weakest" and not _faces_me(target) and hp > 0.4:
		# Nobody is watching: the best moment for SLICK.
		values[Action.ATTACK] += 0.25
	elif target.health < 0.35 and target.health < hp:
		values[Action.ATTACK] += 0.3


## MAGPIE sees who is driving to an item, and gets there first.
func _can_steal(pad: ItemField.Place) -> bool:
	if _info["style"] != "circle" or _tactics == 0 or not _is_known(pad) or not (_car.slot.is_empty() or not Items.is_weapon(_senses.items[pad]["kind"])):
		return false
	var mine := _distance(pad.at)
	if mine > 60.0:
		return false
	for sighting in _senses.visible_rivals():
		var way := pad.at - sighting.place
		if way.length() < 45.0 and mine < way.length() * 1.25 and sighting.velocity.length() > 5.0 and sighting.velocity.angle_to(way) < 0.45:
			return true
	return false


## It has seen an item there not long ago.
func _is_known(pad: ItemField.Place) -> bool:
	return _senses.items.has(pad) and _senses.items[pad]["kind"] != "" and _senses.items[pad]["age"] < Bots.rule("item_memory")


func _pick_target() -> BotSenses.Sighting:
	var best: BotSenses.Sighting = null
	var best_score := -INF
	for sighting in _senses.rivals():
		if sighting.car.health.protection > 0.5 and sighting.age < 0.5:
			continue
		var score := _interest(sighting)
		if score > best_score:
			best_score = score
			best = sighting
	return best


func _interest(sighting: BotSenses.Sighting) -> float:
	var near := 1.0 - clampf(_distance(sighting.place) / 95.0, 0.0, 1.0)
	var danger := _memory.danger_of(sighting.car)
	var score := 0.0
	match _info["target_rule"]:
		"nearest_or_attacker": score = near + danger * 0.8
		"weakest": score = (1.0 - sighting.health) + near * 0.5 + (0.6 if not _faces_me(sighting) else 0.0)
		"biggest_threat": score = danger * 0.8 + near * 0.5 + (0.35 if _fits(sighting) else 0.0) + (0.25 if _faces_me(sighting) else 0.0)
		_: score = near * 0.8 + danger * 0.3
	if _memory.grudge_against(sighting.car):
		score += 0.7
	if target and sighting.car == target.car:
		score += 0.2
	if _tactics >= 2:
		score += (1.0 - sighting.health) * 0.3
	return score - sighting.age * 0.08


func _fits(sighting: BotSenses.Sighting) -> bool:
	var distance := _distance(sighting.place)
	return distance > float(_info["range_min"]) and distance < float(_info["range_max"])


func _faces_me(sighting: BotSenses.Sighting) -> bool:
	return sighting.ahead.angle_to(_car.global_position - sighting.place) < 0.6


## What lies there, as far as the bot knows. A pad it has not seen for a while is worth a look.
func _worth(pad: ItemField.Place) -> float:
	var free := _car.slot.is_empty()
	if _times_pads and _senses.items.has(pad) and _senses.items[pad]["kind"] == "":
		# It knows when something new will lie there.
		var left: float = Items.rule("respawn_time") - _senses.items[pad]["empty_for"]
		return (0.5 if free else 0.15) if left < _distance(pad.at) / TRAVEL_SPEED + 1.0 else 0.0
	if not _senses.items.has(pad) or _senses.items[pad]["age"] > Bots.rule("item_memory"):
		return 0.45 if free else 0.12
	match _senses.items[pad]["kind"]:
		"": return 0.0
		"heavy_rocket": return 1.0 if free else 0.0
		"homing_missile": return 0.9 if free else 0.0
		"mine": return (0.55 + 0.4 * float(_info["weight_trap"])) if free else 0.0
		"turbo_cell": return 0.5 * (1.0 - _car.turbo.charge)
		"repair_kit": return (1.0 - _car.health.ratio()) * 0.9
	return 0.0


func _hope_for_repair(pad: ItemField.Place) -> float:
	if not _senses.items.has(pad) or _senses.items[pad]["age"] > Bots.rule("item_memory"):
		return 0.35
	return 1.0 if _senses.items[pad]["kind"] == "repair_kit" else 0.0


func _distance(at: Vector3) -> float:
	return _car.global_position.distance_to(at)
