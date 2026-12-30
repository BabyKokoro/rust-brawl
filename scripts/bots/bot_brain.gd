class_name BotBrain
extends RefCounted
## Decides what the bot does, and sticks to it. A decision holds until it is done, has become pointless,
## or something clearly more important happens. The character decides what counts most.

enum Action { ROAM, FIGHT, ITEM, REPAIR, FLEE, TRAP }

const NOISE := [0.35, 0.12, 0.05, 0.0]  ## How undecided it is, for each tactics level.
const TRAVEL_SPEED := 16.0  ## Metres per second, about what a bot manages around corners.
const TURN_COST := 9.0  ## A place behind the car counts as this many metres farther, for every radian.
const NEAR := 20.0  ## So close to an item it does not turn away any more.
const COWARD := 0.3  ## Whoever likes to flee less than this never hides, it only drives to a repair kit.
const JUMP_TIME := 18.0  ## The longest it tries to reach an item in the air.

var action := Action.ROAM
var target: BotSenses.Sighting = null
var place: ItemField.Place = null  ## The item pad it wants to reach.
var is_stealing: bool = false  ## Someone else wants the item on that pad.

var _car: Car
var _info: Dictionary
var _tactics: int
var _senses: BotSenses
var _memory: BotMemory
var _routes: RouteMap
var _hold: float = 0.0  ## Seconds until it may think again about what it does.
var _grab_range: float
var _retreat_hp: float
var _retreat_will: float
var _times_pads: bool
var _weighs_odds: bool
var _spent_hp: float = INF  ## It retreats once, and again only after it healed or lost much more.
var _given_up: Dictionary = {}  ## Pads it could not reach, with the seconds until it tries again.


func _init(car: Car, info: Dictionary, level: Dictionary, senses: BotSenses, memory: BotMemory, routes: RouteMap) -> void:
	_car = car
	_routes = routes
	_info = info
	_tactics = int(level["tactics_level"])
	_senses = senses
	_memory = memory
	_grab_range = Bots.wit(level, "grab_range", 0.0)
	_retreat_will = Bots.wit(level, "retreat_will", 0.0)
	_retreat_hp = float(info["retreat_hp"]) + float(Bots.wit(level, "retreat_bonus", 0.0))
	_times_pads = Bots.wit(level, "times_pads", false)
	_weighs_odds = Bots.wit(level, "weighs_odds", false)


func reset() -> void:
	target = null
	action = Action.ROAM
	_hold = 0.0
	_spent_hp = INF
	_given_up.clear()


func think(field: ItemField) -> void:
	var step := Bots.rule("think_interval")
	_hold -= step
	for pad: ItemField.Place in _given_up.keys():
		_given_up[pad] -= step
		if _given_up[pad] <= 0.0:
			_given_up.erase(pad)
	target = _pick_target()
	if _car.health.ratio() > _retreat_hp + 0.15:
		_spent_hp = INF
	if _must_retreat() and _retreat(field):
		return
	var item := _best_item(field)
	if _is_a_bargain(item):
		_go_for(item)
		return
	if _is_busy():
		return
	if action in [Action.ITEM, Action.REPAIR] and place and _hold <= 0.0 and _worth(place) > 0.0:
		# It drove around that pad long enough.
		_given_up[place] = Bots.rule("give_up_time")
		item = _best_item(field)
	_choose(_values(item), item)


## True while the last decision still makes sense.
func _is_busy() -> bool:
	match action:
		Action.ITEM: return _hold > 0.0 and (_worth(place) > 0.0 or (_distance(place.at) < NEAR and _can_take(place)))
		Action.REPAIR: return _hold > 0.0 and _has_kit(place) and _car.health.ratio() < 0.95
		Action.FLEE: return _hold > 0.0 and target != null
		Action.TRAP: return _hold > 0.0 and _car.slot.has("mine")
		Action.FIGHT: return _hold > 0.0 and target != null
	return false


func _start(next: Action, seconds: float) -> void:
	action = next
	_hold = seconds


func _go_for(pad: ItemField.Place, next := Action.ITEM) -> void:
	if action == next and place == pad and _hold > 0.0:
		return
	place = pad
	is_stealing = next == Action.ITEM and _can_steal(pad)
	_start(next, clampf(_way_to(pad) / 8.0 + 5.0, 6.0, 14.0 if pad.height == 0.0 else JUMP_TIME))


func _choose(values: Dictionary, item: ItemField.Place) -> void:
	var best := Action.ROAM
	for option: Action in values:
		if option == action:
			values[option] += Bots.rule("stay_bonus")
		values[option] += randf() * float(NOISE[_tactics])
		if values[option] > values[best]:
			best = option
	if best == Action.ITEM:
		_go_for(item)
	else:
		_start(best, Bots.rule("hold_time"))


func _values(item: ItemField.Place) -> Dictionary:
	var values := {Action.ROAM: 0.08}
	if item:
		values[Action.ITEM] = _value_of(item) * (float(_info["weight_item"]) + (0.1 if _tactics > 0 else 0.0)) * 1.05
	if _car.slot.has("mine") and _tactics > 0 and target:
		values[Action.TRAP] = float(_info["weight_trap"]) * 0.75
	if target == null:
		return values
	var distance := _distance(target.place)
	var grudge := 0.25 if _memory.grudge_against(target.car) else 0.0
	# Out of sight it is still the same fight, but it counts less and less.
	if target.age >= (BotFight.LOST if action == Action.FIGHT else BotFight.HIDDEN):
		values[Action.FIGHT] = (float(_info["weight_chase"]) * 0.65 + grudge) * (1.0 - target.age / Bots.rule("forget_after"))
		return values
	# With an enemy right there, only a collector still thinks of items.
	if item and _info["weight_item"] < 1.0 and distance < float(_info["range_max"]):
		values[Action.ITEM] *= 0.7
	var fits := 1.0 if distance < float(_info["range_max"]) else 0.6
	values[Action.FIGHT] = float(_info["weight_attack"]) * (0.35 + 0.45 * fits) + grudge + (0.12 if not _car.slot.is_empty() else 0.0)
	if _weighs_odds:
		var hp := _car.health.ratio()
		if _info["target_rule"] == "weakest" and not _faces_me(target) and hp > 0.4:
			# Nobody is watching: the best moment for SLICK.
			values[Action.FIGHT] += 0.25
		elif target.health < 0.35 and target.health < hp:
			values[Action.FIGHT] += 0.3
	return values


## Hurt, or two cars against one. Never when the other one is nearly done.
func _must_retreat() -> bool:
	if action in [Action.REPAIR, Action.FLEE] and _is_busy():
		return false
	var hp := _car.health.ratio()
	if hp > _spent_hp - 0.25:
		return false
	if target and target.age < 0.6 and target.health < 0.3 and target.health < hp:
		return false
	return hp < _retreat_hp or (_weighs_odds and hp < 0.75 and _shooters() >= 2)


## One decision: to a repair kit when it knows one, otherwise out of sight for a moment. After that it fights again.
func _retreat(field: ItemField) -> bool:
	var kit := _nearest_kit(field)
	# Without the wit to retreat it only takes a kit that is close.
	if kit and (_retreat_will > 0.0 or _distance(kit.at) < 45.0 + 45.0 * float(_info["weight_repair"])):
		_go_for(kit, Action.REPAIR)
	elif _tactics > 0 and float(_info["weight_flee"]) >= COWARD and target and _distance(target.place) < Bots.rule("danger_range"):
		_start(Action.FLEE, Bots.rule("hide_time"))
	else:
		return false
	_spent_hp = _car.health.ratio()
	return true


func _shooters() -> int:
	var against := 0
	for sighting in _senses.visible_rivals():
		if _faces_me(sighting) and _distance(sighting.place) < 50.0:
			against += 1
	return against


## An item so close that it is worth a short break. A good player takes it even in the middle of a fight.
func _is_a_bargain(item: ItemField.Place) -> bool:
	if item == null or action in [Action.ITEM, Action.REPAIR, Action.FLEE] or not _is_known(item) or item.height > 0.0:
		return false
	if absf(BotMoves.angle_to(_car, item.at)) > 1.2 or _worth(item) < 0.4:
		return false
	var reach := _grab_range if action == Action.FIGHT else Bots.rule("easy_grab")
	if _distance(item.at) > reach:
		return false
	return target == null or target.age > 0.6 or _distance(target.place) > 9.0


func _best_item(field: ItemField) -> ItemField.Place:
	var best: ItemField.Place = null
	var best_value := 0.0
	if field:
		for pad in field.places:
			if _given_up.has(pad) or not _can_reach(pad):
				continue
			var value := _value_of(pad)
			if value > best_value:
				best_value = value
				best = pad
	return best


func _value_of(pad: ItemField.Place) -> float:
	var worth := _worth(pad) / (1.0 + _way_to(pad) / 45.0)
	return maxf(worth, 0.75) if _can_steal(pad) else worth


func _nearest_kit(field: ItemField) -> ItemField.Place:
	var best: ItemField.Place = null
	if field:
		for pad in field.places:
			if _has_kit(pad) and not _given_up.has(pad) and _can_reach(pad) and (best == null or _way_to(pad) < _way_to(best)):
				best = pad
	return best


## Something lies there that this car has room for.
func _can_take(pad: ItemField.Place) -> bool:
	return _is_known(pad) and _can_reach(pad) and not _is_mined(pad.at) and not (_car.slot.is_full() and Items.is_weapon(_senses.items[pad]["kind"]))


func _has_kit(pad: ItemField.Place) -> bool:
	return _is_known(pad) and _senses.items[pad]["kind"] == "repair_kit" and not _is_mined(pad.at)


## MAGPIE sees who is driving to an item, and gets there first.
func _can_steal(pad: ItemField.Place) -> bool:
	if _info["style"] != "circle" or _tactics == 0 or not _can_take(pad) or pad.height > 0.0:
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


func _fits(sighting: BotSenses.Sighting) -> bool:
	var distance := _distance(sighting.place)
	return distance > float(_info["range_min"]) and distance < float(_info["range_max"])


func _faces_me(sighting: BotSenses.Sighting) -> bool:
	return sighting.ahead.angle_to(_car.global_position - sighting.place) < 0.6


## What lies there, as far as the bot knows. It never sets out for a pad without knowing of an item.
func _worth(pad: ItemField.Place) -> float:
	if _is_mined(pad.at):
		return 0.0
	# A second weapon is worth less than the first one.
	var room := 0.0 if _car.slot.is_full() else (1.0 if _car.slot.is_empty() else Bots.rule("second_item"))
	if _times_pads and _senses.items.has(pad) and _senses.items[pad]["kind"] == "":
		# It knows when something new will lie there.
		var left: float = Items.rule("respawn_time") - _senses.items[pad]["empty_for"]
		return 0.5 * room if left < _distance(pad.at) / TRAVEL_SPEED else 0.0
	if not _senses.items.has(pad) or _senses.items[pad]["age"] > Bots.rule("item_memory"):
		return 0.0
	match _senses.items[pad]["kind"]:
		"": return 0.0
		"heavy_rocket": return room
		"homing_missile": return 0.9 * room
		"mine": return (0.55 + 0.4 * float(_info["weight_trap"])) * room
		"turbo_cell": return 0.5 * (1.0 - _car.turbo.charge)
		"repair_kit": return (1.0 - _car.health.ratio()) * 0.9
	return 0.0


## A mine lies beside it, and the car would have to drive over it.
func _is_mined(at: Vector3) -> bool:
	for mine in _senses.mines:
		if mine.distance_to(at) < Bots.rule("mine_room"):
			return true
	return false


## Metres to a pad, and a bit more when the car has to turn around first. An item in the air needs a run-up.
func _way_to(pad: ItemField.Place) -> float:
	var at := pad.at
	var more := 0.0
	if pad.height > 0.0:
		var jump := BotJump.best_for(_car, _routes, pad)
		at = jump.start
		more = jump.start.distance_to(pad.at)
	return _distance(at) + absf(BotMoves.angle_to(_car, at)) * TURN_COST + more


## An item in the air needs a ramp that leads to it.
func _can_reach(pad: ItemField.Place) -> bool:
	return pad.height == 0.0 or (_routes != null and not _routes.jumps_to(pad.at).is_empty())


func _distance(at: Vector3) -> float:
	return _car.global_position.distance_to(at)
