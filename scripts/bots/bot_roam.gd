class_name BotRoam
extends RefCounted
## Where a bot goes when nobody is in sight. It searches the map: where nobody was on its minimap, it does not
## look again for a while. With room for an item it searches along the pads, because that is where the others are.

const ARRIVED := 9.0
const PATIENCE := 16.0
const NEAREST := 35.0
const TRIES := 24
const MIDDLE := 150.0  ## Metres. More cars pass through the middle of the map than along its edge.
const PAD_ROOM := 9.0  ## With both slots taken it keeps so many metres away from the pads.

var _car: Car
var _info: Dictionary
var _pilot: Pilot
var _senses: BotSenses
var _field: ItemField
var _perch: BotPerch
var _goal := Vector3.INF
var _left: float = 0.0
var _wants_items: bool = false
var _pad: ItemField.Place = null  ## The goal, when it is a pad.
var _seen_from: float = 0.0  ## So close to the goal, the minimap shows whether somebody is there.
var _search: BotSearch


func _init(car: Car, info: Dictionary, pilot: Pilot, senses: BotSenses, field: ItemField, perch: BotPerch) -> void:
	_car = car
	_info = info
	_pilot = pilot
	_senses = senses
	_field = field
	_perch = perch
	_search = BotSearch.new(car, senses, pilot.routes)


func reset() -> void:
	_goal = Vector3.INF
	_search.reset()


## Also runs while it does something else, because the minimap is always there.
func update(delta: float) -> void:
	_search.update(delta)


func next(delta: float) -> Vector3:
	_left -= delta
	var has_room := not _car.slot.is_full()
	if _goal == Vector3.INF or _far(_goal) < ARRIVED or _left < 0.0 or _wants_items != has_room or _is_pointless():
		_wants_items = has_room
		_goal = _pick_goal()
		_left = PATIENCE
	return _goal


## The minimap already shows that nobody is there, and it does not need to see what lies on the pad.
func _is_pointless() -> bool:
	return _far(_goal) < _seen_from and (_pad == null or not _wants_items or (_senses.items.has(_pad) and _senses.items[_pad]["age"] < 3.0))


## Where it has not looked for the longest time, or where somebody was seen last. Not too far, and without
## turning around for it. With room for an item it rather takes a pad.
func _pick_goal() -> Vector3:
	var best := Vector3.INF
	var best_score := -INF
	_pad = null
	if _field and _wants_items:
		for pad in _field.places:
			if pad.height > 0.0 or _far(pad.at) < 14.0:
				continue
			var unseen: float = minf(_senses.items[pad]["age"], 40.0) / 40.0 if _senses.items.has(pad) else 1.0
			var score := _worth(pad.at) + unseen * Bots.rule("search_items")
			if score > best_score:
				best_score = score
				best = pad.at
				_pad = pad
	var routes := _pilot.routes
	for i in TRIES if routes else 0:
		var edge := routes.half_size() - 12.0
		var at := Vector3(randf_range(-edge, edge), 0.0, randf_range(-edge, edge))
		if not routes.is_free(at) or _far(at) < NEAREST:
			continue
		var score := _worth(at)
		if not _wants_items and _field and _field.places.any(func(pad: ItemField.Place) -> bool: return pad.at.distance_to(at) < PAD_ROOM):
			score -= 1.0
		if score > best_score:
			best_score = score
			best = at
			_pad = null
	_seen_from = float(Rules.combat("minimap_range")) * 0.8
	return best if best != Vector3.INF else _car.global_position - _car.global_transform.basis.z * 20.0


func _worth(at: Vector3) -> float:
	var flat := BotMoves.flat(at)
	return _search.staleness(flat) * Bots.rule("search_new") + _search.clue_at(flat) * Bots.rule("search_clue") - _far(at) / 90.0 - flat.length() / MIDDLE + _ease(at) + randf() * 0.3


## Better straight ahead, and for WARDEN away from the crowd.
func _ease(at: Vector3) -> float:
	return -absf(BotMoves.angle_to(_car, at)) * 0.3 - (_perch.crowd_at(at) if _info["style"] == "snipe" else 0.0)


## Any pad within reach. With a bait it takes one where an item lies, because someone will come for it.
func pick_pad(reach: float, wants_bait := false) -> Vector3:
	var options: Array[Vector3] = []
	if _field:
		for pad in _field.places:
			if pad.height == 0.0 and _far(pad.at) > 12.0 and _far(pad.at) < reach:
				if wants_bait and _senses.items.has(pad) and _senses.items[pad]["kind"] != "":
					return pad.at
				options.append(pad.at)
	return options.pick_random() if not options.is_empty() else _car.global_position - _car.global_transform.basis.z * 20.0


func _far(at: Vector3) -> float:
	return BotMoves.flat(_car.global_position).distance_to(BotMoves.flat(at))
