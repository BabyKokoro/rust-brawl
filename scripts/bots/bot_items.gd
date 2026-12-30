class_name BotItems
extends RefCounted
## What the pads are worth to a bot, from what it has seen lying there. It never sets out for a pad without
## knowing of an item, and it leaves out the pads it could not reach.

const TRAVEL_SPEED := 16.0  ## Metres per second, about what a bot manages around corners.
const TURN_COST := 9.0  ## A place behind the car counts as this many metres farther, for every radian.

var _car: Car
var _info: Dictionary
var _tactics: int
var _senses: BotSenses
var _routes: RouteMap
var _times_pads: bool
var _given_up: Dictionary = {}  ## Pads it could not reach, with the seconds until it tries again.


func _init(car: Car, info: Dictionary, level: Dictionary, senses: BotSenses, routes: RouteMap) -> void:
	_car = car
	_info = info
	_tactics = int(level["tactics_level"])
	_senses = senses
	_routes = routes
	_times_pads = Bots.wit(level, "times_pads", false)


func reset() -> void:
	_given_up.clear()


func update(delta: float) -> void:
	for pad: ItemField.Place in _given_up.keys():
		_given_up[pad] -= delta
		if _given_up[pad] <= 0.0:
			_given_up.erase(pad)


## It drove around that pad long enough.
func give_up(pad: ItemField.Place) -> void:
	_given_up[pad] = Bots.rule("give_up_time")


func best(field: ItemField) -> ItemField.Place:
	var found: ItemField.Place = null
	var best_value := 0.0
	if field:
		for pad in field.places:
			if _given_up.has(pad) or not _can_reach(pad):
				continue
			var value := value_of(pad)
			if value > best_value:
				best_value = value
				found = pad
	return found


func value_of(pad: ItemField.Place) -> float:
	var value := worth(pad) / (1.0 + way_to(pad) / 45.0)
	return maxf(value, 0.75) if can_steal(pad) else value


## What lies there, as far as the bot knows.
func worth(pad: ItemField.Place) -> float:
	if _is_mined(pad.at):
		return 0.0
	# A second weapon is worth less than the first one.
	var room := 0.0 if _car.slot.is_full() else (1.0 if _car.slot.is_empty() else Bots.rule("second_item"))
	if _times_pads and _senses.items.has(pad) and _senses.items[pad]["kind"] == "":
		# It knows when something new will lie there.
		var left: float = Items.rule("respawn_time") - _senses.items[pad]["empty_for"]
		return 0.5 * room if left < _car.global_position.distance_to(pad.at) / TRAVEL_SPEED else 0.0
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


func nearest_kit(field: ItemField) -> ItemField.Place:
	var best: ItemField.Place = null
	if field:
		for pad in field.places:
			if has_kit(pad) and not _given_up.has(pad) and _can_reach(pad) and (best == null or way_to(pad) < way_to(best)):
				best = pad
	return best


## Something lies there that this car has room for.
func can_take(pad: ItemField.Place) -> bool:
	return is_known(pad) and _can_reach(pad) and not _is_mined(pad.at) and not (_car.slot.is_full() and Items.is_weapon(_senses.items[pad]["kind"]))


func has_kit(pad: ItemField.Place) -> bool:
	return is_known(pad) and _senses.items[pad]["kind"] == "repair_kit" and not _is_mined(pad.at)


## MAGPIE sees who is driving to an item, and gets there first.
func can_steal(pad: ItemField.Place) -> bool:
	if _info["style"] != "circle" or _tactics == 0 or not can_take(pad) or pad.height > 0.0:
		return false
	var mine := _car.global_position.distance_to(pad.at)
	if mine > 60.0:
		return false
	for sighting in _senses.visible_rivals():
		var way := pad.at - sighting.place
		if way.length() < 45.0 and mine < way.length() * 1.25 and sighting.velocity.length() > 5.0 and sighting.velocity.angle_to(way) < 0.45:
			return true
	return false


## It has seen an item there not long ago.
func is_known(pad: ItemField.Place) -> bool:
	return _senses.items.has(pad) and _senses.items[pad]["kind"] != "" and _senses.items[pad]["age"] < Bots.rule("item_memory")


## A mine lies beside it, and the car would have to drive over it.
func _is_mined(at: Vector3) -> bool:
	for mine in _senses.mines:
		if mine.distance_to(at) < Bots.rule("mine_room"):
			return true
	return false


## Metres to a pad, and a bit more when the car has to turn around first. An item in the air needs a run-up.
func way_to(pad: ItemField.Place) -> float:
	var at := pad.at
	var more := 0.0
	if pad.height > 0.0:
		var jump := BotJump.best_for(_car, _routes, pad)
		at = jump.start
		more = jump.start.distance_to(pad.at)
	return _car.global_position.distance_to(at) + absf(_car.angle_to(at)) * TURN_COST + more


## An item in the air needs a ramp that leads to it.
func _can_reach(pad: ItemField.Place) -> bool:
	return pad.height == 0.0 or (_routes != null and not _routes.jumps_to(pad.at).is_empty())
