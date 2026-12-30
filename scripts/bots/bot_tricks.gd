class_name BotTricks
extends RefCounted
## When a bot uses the weapons it picked up. Its special move is in BotSkills.

const ROCKET_RANGE := Vector2(9.0, 48.0)
const PATIENCE := 0.35  ## Seconds it aims ahead of the target before a rocket leaves.

var _car: Car
var _brain: BotBrain
var _aim: BotAim
var _senses: BotSenses
var _field: ItemField
var _wait: float = 0.0
var _aimed: float = 0.0


func _init(car: Car, brain: BotBrain, aim: BotAim, senses: BotSenses, field: ItemField) -> void:
	_car = car
	_brain = brain
	_aim = aim
	_senses = senses
	_field = field


func reset() -> void:
	_aim.lead_speed = 0.0
	_aimed = 0.0


## The target is the car the gun points at, or null when it sees nobody.
func update(input: DriverInput, target: BotSenses.Sighting, delta: float) -> void:
	_wait -= delta
	_use_slot(input, target, delta)


## Picks the item that fits the moment, turns to it like a player with the wheel, and fires when it can hit.
func _use_slot(input: DriverInput, target: BotSenses.Sighting, delta: float) -> void:
	_aim.lead_speed = 0.0
	if _wait > 0.0 or _car.slot.is_empty() or _car.shocked > 0.0:
		_aimed = 0.0
		return
	var wanted := _best_item(target)
	if wanted != _car.slot.kind and _car.slot.has(wanted):
		input.next_item = true
		_wait = Bots.rule("switch_time")
		_aimed = 0.0
		return
	var fire := false
	match _car.slot.kind:
		"homing_missile": fire = target != null and _car.slot.lock >= 1.0 and _car.slot.target == target.car
		"heavy_rocket": fire = _aim_rocket(target, delta)
		"mine": fire = _wants_mine()
	# The button has to go up again between two shots.
	if fire:
		input.fire_slot = true
		_aimed = 0.0
		_wait = randf_range(0.7, 1.5)


## A mine for whoever follows, the rocket for a car that is close or slow, and missiles for all others.
func _best_item(target: BotSenses.Sighting) -> String:
	var slot := _car.slot
	if slot.has("mine") and _wants_mine():
		return "mine"
	if target == null:
		return slot.kind
	if slot.has("heavy_rocket") and slot.has("homing_missile"):
		return "heavy_rocket" if _is_easy(target) else "homing_missile"
	for kind: String in ["heavy_rocket", "homing_missile"]:
		if slot.has(kind):
			return kind
	return slot.kind


## Close or slow enough for a rocket that flies straight on. A change needs a clear reason,
## so it does not turn the wheel back and forth.
func _is_easy(target: BotSenses.Sighting) -> bool:
	var more := 1.25 if _car.slot.kind == "heavy_rocket" else 1.0
	var distance := _car.global_position.distance_to(target.place)
	return distance < Bots.rule("rocket_near") * more or (target.velocity.length() < Bots.rule("rocket_slow") * more and distance < ROCKET_RANGE.y)


func _wants_mine() -> bool:
	return _is_followed() or (_brain.action == BotBrain.Action.TRAP and _near_a_pad())


## Aims ahead of the target for a moment before the rocket leaves.
func _aim_rocket(target: BotSenses.Sighting, delta: float) -> bool:
	var distance := _car.global_position.distance_to(target.place) if target else INF
	if distance < ROCKET_RANGE.x or distance > ROCKET_RANGE.y or absf(BotMoves.angle_to(_car, target.place)) > 0.45:
		_aimed = 0.0
		return false
	_aim.lead_speed = float(Items.info("heavy_rocket")["speed_kmh"]) / Car.KMH
	_aimed += delta
	return _aimed > PATIENCE + _aim.reaction


## Someone drives close behind.
func _is_followed() -> bool:
	for sighting in _senses.rivals():
		if sighting.age < 0.6 and absf(BotMoves.angle_to(_car, sighting.place)) > 2.5:
			var distance := _car.global_position.distance_to(sighting.place)
			if distance > 7.0 and distance < 26.0 and _car.speed_kmh() > 20.0:
				return true
	return false


func _near_a_pad() -> bool:
	return _field != null and _field.places.any(func(pad: ItemField.Place) -> bool: return _car.global_position.distance_to(pad.at) < 9.0)
