class_name BotTricks
extends RefCounted
## When a bot uses its special move and the weapon it picked up.

const ROCKET_RANGE := Vector2(9.0, 48.0)
const WARNING := 0.4  ## Seconds between the button and the move.
const LONGEST_LEAD := 24.0
const PATIENCE := 0.35  ## Seconds it aims ahead of the target before a rocket leaves.

var _car: Car
var _tactics: int
var _brain: BotBrain
var _aim: BotAim
var _pilot: Pilot
var _senses: BotSenses
var _field: ItemField
var _wait: float = 0.0
var _aimed: float = 0.0


func _init(car: Car, level: Dictionary, brain: BotBrain, aim: BotAim, pilot: Pilot, senses: BotSenses, field: ItemField) -> void:
	_car = car
	_tactics = int(level["tactics_level"])
	_brain = brain
	_aim = aim
	_pilot = pilot
	_senses = senses
	_field = field


func reset() -> void:
	_aim.lead_speed = 0.0
	_aimed = 0.0


## The target is the car the gun points at.
func update(input: DriverInput, target: BotSenses.Sighting, delta: float) -> void:
	_wait -= delta
	var seen := target != null and target.age < 0.4 and _aim.is_ready()
	_use_slot(input, target if seen else null, delta)
	_use_ability(input, target if seen else null)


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


func _use_ability(input: DriverInput, target: BotSenses.Sighting) -> void:
	var ability := _car.ability
	if ability is Stampede and ability.is_active():
		_keep_on_land(input)
	if not ability.is_ready() or target == null:
		return
	var distance := _car.global_position.distance_to(target.place)
	var angle := absf(BotMoves.angle_to(_car, target.place))
	var wants := false
	if ability is BulletStorm:
		wants = (angle < 0.45 and distance > 8.0 and distance < 42.0) or distance < float(ability.rules["whirl_radius"]) * 0.8
	elif ability is Stampede:
		var reach := minf(distance, 30.0)
		# Not from too close, so the other driver gets a chance to turn away.
		wants = angle < 0.16 and distance > 15.0 and distance < 36.0 and _pilot.room_ahead(_car, reach, target.car) >= reach - 1.0 and not _pilot.leads_into_water(_car, 78.0)
	elif ability is VenomSting:
		wants = angle < 0.45 and distance < float(ability.rules["range"]) * 0.95
		_point_at(input, target.place, target.car)
	elif ability is SkyStrike:
		# A car that drives fast is gone before the eagle lands.
		wants = angle < 0.45 and distance > 14.0 and distance < 80.0 and (target.velocity.length() < (14.0 if _tactics < 2 else 20.0) or (_tactics > 0 and distance > 24.0 and _comes_at_me(target)))
		_point_at(input, _strike_spot(target, WARNING + float(ability.rules["delay"])))
	# The button has to go up first, so this may take two steps.
	input.ability = wants


## The charge cannot stop, but it can still turn a little towards the longer way.
func _keep_on_land(input: DriverInput) -> void:
	if not _pilot.leads_into_water(_car, 45.0):
		return
	input.steer = 1.0 if _pilot.room_to_side(_car, 0.5, 45.0) > _pilot.room_to_side(_car, -0.5, 45.0) else -1.0


## A chaser drives a line that is easy to guess.
func _comes_at_me(target: BotSenses.Sighting) -> bool:
	return target.velocity.length() > 8.0 and target.velocity.angle_to(_car.global_position - target.place) < 0.3


func _point_at(input: DriverInput, at: Vector3, car: Car = null) -> void:
	input.has_skill_point = true
	input.skill_point = at
	input.skill_car = car


## Where the target will be when the eagle lands. Easy bots aim at the place where it is now.
func _strike_spot(target: BotSenses.Sighting, time: float) -> Vector3:
	if _tactics == 0:
		return target.place
	var ahead := (target.velocity * time).limit_length(LONGEST_LEAD)
	# Nobody drives through a wall, so it will turn or stop before that.
	var routes := _pilot.routes
	if routes and routes.covers(target.place) and not routes.is_open(target.place, target.place + ahead):
		ahead *= 0.4
	return target.place + ahead
