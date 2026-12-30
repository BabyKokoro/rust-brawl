class_name BotBrain
extends RefCounted
## Decides what the bot does, and sticks to it. A decision holds until it is done, has become pointless,
## or something clearly more important happens. The character decides what counts most.

enum Action { ROAM, FIGHT, ITEM, REPAIR, FLEE, TRAP }

const NOISE := [0.35, 0.12, 0.05, 0.0]  ## How undecided it is, for each tactics level.
const NEAR := 20.0  ## So close to an item it does not turn away any more.
const COWARD := 0.3  ## Whoever likes to flee less than this never hides, it only drives to a repair kit.
const JUMP_TIME := 18.0  ## The longest it tries to reach an item in the air.

var action := Action.ROAM
var target: BotSenses.Sighting = null
var place: ItemField.Place = null  ## The item pad it wants to reach.
var is_stealing: bool = false  ## Someone else wants the item on that pad.
var items: BotItems
var targets: BotTargets

var _car: Car
var _info: Dictionary
var _tactics: int
var _senses: BotSenses
var _memory: BotMemory
var _hold: float = 0.0  ## Seconds until it may think again about what it does.
var _grab_range: float
var _retreat_hp: float
var _retreat_will: float
var _weighs_odds: bool
var _spent_hp: float = INF  ## It retreats once, and again only after it healed or lost much more.


func _init(car: Car, info: Dictionary, level: Dictionary, senses: BotSenses, memory: BotMemory, routes: RouteMap) -> void:
	_car = car
	_info = info
	_tactics = int(level["tactics_level"])
	_senses = senses
	_memory = memory
	_grab_range = Bots.wit(level, "grab_range", 0.0)
	_retreat_will = Bots.wit(level, "retreat_will", 0.0)
	_retreat_hp = float(info["retreat_hp"]) + float(Bots.wit(level, "retreat_bonus", 0.0))
	_weighs_odds = Bots.wit(level, "weighs_odds", false)
	items = BotItems.new(car, info, level, senses, routes)
	targets = BotTargets.new(car, info, level, senses, memory)


func reset() -> void:
	target = null
	action = Action.ROAM
	_hold = 0.0
	_spent_hp = INF
	items.reset()


func think(field: ItemField) -> void:
	var step := Bots.rule("think_interval")
	_hold -= step
	items.update(step)
	target = targets.pick(target)
	if _car.health.ratio() > _retreat_hp + 0.15:
		_spent_hp = INF
	if _must_retreat() and _retreat(field):
		return
	var item := items.best(field)
	if _is_a_bargain(item):
		_go_for(item)
		return
	if _is_busy():
		return
	if action in [Action.ITEM, Action.REPAIR] and place and _hold <= 0.0 and items.worth(place) > 0.0:
		items.give_up(place)
		item = items.best(field)
	_choose(_values(item), item)


## True while the last decision still makes sense.
func _is_busy() -> bool:
	match action:
		Action.ITEM: return _hold > 0.0 and (items.worth(place) > 0.0 or (_distance(place.at) < NEAR and items.can_take(place)))
		Action.REPAIR: return _hold > 0.0 and items.has_kit(place) and _car.health.ratio() < 0.95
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
	is_stealing = next == Action.ITEM and items.can_steal(pad)
	_start(next, clampf(items.way_to(pad) / 8.0 + 5.0, 6.0, 14.0 if pad.height == 0.0 else JUMP_TIME))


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
		values[Action.ITEM] = items.value_of(item) * (float(_info["weight_item"]) + (0.1 if _tactics > 0 else 0.0)) * 1.05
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
		if _info["target_rule"] == "weakest" and not _senses.faces_me(target) and hp > 0.4:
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
	var kit := items.nearest_kit(field)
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
		if _senses.faces_me(sighting) and _distance(sighting.place) < 50.0:
			against += 1
	return against


## An item so close that it is worth a short break. A good player takes it even in the middle of a fight.
func _is_a_bargain(item: ItemField.Place) -> bool:
	if item == null or action in [Action.ITEM, Action.REPAIR, Action.FLEE] or not items.is_known(item) or item.height > 0.0:
		return false
	if absf(_car.angle_to(item.at)) > 1.2 or items.worth(item) < 0.4:
		return false
	var reach := _grab_range if action == Action.FIGHT else Bots.rule("easy_grab")
	if _distance(item.at) > reach:
		return false
	return target == null or target.age > 0.6 or _distance(target.place) > 9.0


func _distance(at: Vector3) -> float:
	return _car.global_position.distance_to(at)
