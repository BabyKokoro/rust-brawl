class_name BotRoam
extends RefCounted
## Where a bot goes when nobody is in sight: from pad to pad, because that is where the others are.
## With both item slots taken the pads are of no use, and it looks around in the open instead.

const ARRIVED := 9.0
const PATIENCE := 12.0
const NEAREST := 35.0
const FARTHEST := 80.0
const PAD_ROOM := 9.0  ## Metres a lookout keeps away from the pads.

var _car: Car
var _info: Dictionary
var _pilot: Pilot
var _senses: BotSenses
var _field: ItemField
var _perch: BotPerch
var _goal := Vector3.INF
var _left: float = 0.0
var _wants_items: bool = false


func _init(car: Car, info: Dictionary, pilot: Pilot, senses: BotSenses, field: ItemField, perch: BotPerch) -> void:
	_car = car
	_info = info
	_pilot = pilot
	_senses = senses
	_field = field
	_perch = perch


func reset() -> void:
	_goal = Vector3.INF


func next(delta: float) -> Vector3:
	_left -= delta
	var has_room := not _car.slot.is_full()
	if _goal == Vector3.INF or _far(_goal) < ARRIVED or _left < 0.0 or _wants_items != has_room:
		_wants_items = has_room
		_goal = _next_pad() if has_room else _next_lookout()
		_left = PATIENCE
	return _goal


## The pads it has not seen for the longest time, without turning around for them.
func _next_pad() -> Vector3:
	var best := Vector3.INF
	var best_score := -INF
	if _field:
		for pad in _field.places:
			if pad.height > 0.0 or _far(pad.at) < 14.0:
				continue
			var unseen: float = minf(_senses.items[pad]["age"], 40.0) if _senses.items.has(pad) else 40.0
			var score := unseen / 20.0 - _far(pad.at) / 60.0 + _ease(pad.at) + randf() * 0.5
			if score > best_score:
				best_score = score
				best = pad.at
	return best if best != Vector3.INF else pick_pad(INF)


## A free place away from the pads, rather towards the middle of the map where the cars meet.
func _next_lookout() -> Vector3:
	var best := Vector3.INF
	var best_score := -INF
	var routes := _pilot.routes
	for i in 14:
		var at := BotMoves._flat(_car.global_position) + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(NEAREST, FARTHEST)
		if routes and (not routes.covers(at) or not routes.is_free(at)):
			continue
		var score := _ease(at) - BotMoves._flat(at).length() / 90.0 + randf() * 0.6
		if _field and _field.places.any(func(pad: ItemField.Place) -> bool: return pad.at.distance_to(at) < PAD_ROOM):
			score -= 1.0
		if score > best_score:
			best_score = score
			best = at
	return best if best != Vector3.INF else _car.global_position - _car.global_transform.basis.z * 20.0


## Better straight ahead, and for WARDEN away from the crowd.
func _ease(at: Vector3) -> float:
	return -absf(BotMoves.angle_to(_car, at)) * 0.5 - (_perch.crowd_at(at) if _info["style"] == "snipe" else 0.0)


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
	return BotMoves._flat(_car.global_position).distance_to(BotMoves._flat(at))
