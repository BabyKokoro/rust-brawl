class_name BotMoves
extends RefCounted
## Turns the chosen action into a place to drive to, and drives there. How a bot fights is in BotFight.

const SMALL_PLACE := 7.0
const PATIENCE := 5.5

var goal := Vector3.INF

var _car: Car
var _brain: BotBrain
var _pilot: Pilot
var _tactics: int
var _senses: BotSenses
var _guesses_plans: bool
var _weave: float
var _weave_time: float = 0.0
var _action := -1
var _here := Vector3.INF
var _here_time: float = 0.0
var _shake_time: float = 0.0
var _shake := Vector2.ZERO  ## Steer and throttle.
var _spots: BotSpots
var _fight: BotFight
var _lane: BotLane
var _perch: BotPerch
var _jump: BotJump
var _roam: BotRoam
var _breakout: BotBreakout


func _init(car: Car, info: Dictionary, level: Dictionary, brain: BotBrain, pilot: Pilot, senses: BotSenses, field: ItemField) -> void:
	_tactics = int(level["tactics_level"])
	_senses = senses
	_car = car
	_brain = brain
	_pilot = pilot
	_spots = BotSpots.new(car, pilot)
	_lane = BotLane.new(car, info, pilot, senses)
	_perch = BotPerch.new(car, info, pilot, senses)
	_fight = BotFight.new(car, info, level, pilot, senses, _spots, _perch)
	_jump = BotJump.new(car, pilot)
	_breakout = BotBreakout.new(car, pilot, senses)
	_roam = BotRoam.new(car, info, pilot, senses, field, _perch)
	_guesses_plans = Bots.wit(level, "guesses_plans", false)
	_weave = Bots.wit(level, "weave", 0.0)


func reset() -> void:
	_spots.forget()
	_roam.reset()
	_lane.reset()
	_perch.reset()
	_jump.reset()
	_breakout.reset()


## In the middle of a jump nothing else counts.
func is_jumping() -> bool:
	return _jump.is_running()


## Stands still on purpose, with the gun on somebody.
func is_sniping() -> bool:
	return _fight.stands


func drive(input: DriverInput, delta: float) -> void:
	_roam.update(delta)
	if _jump.is_running():
		_jump.run(input, delta)
		return
	_spots.update(delta)
	_perch.update(delta)
	_fight.update(delta)
	if _brain.action != _action:
		_action = _brain.action
		_spots.forget()
	var is_free_sniper := _fight.is_sniper() and _tactics > 0 and _brain.action in [BotBrain.Action.FIGHT, BotBrain.Action.ROAM]
	_pilot.speed_limit = INF
	_pilot.prey = null
	_pilot.saves_turbo = is_free_sniper
	_pilot.is_fleeing = false
	_pilot.is_exact = _brain.action in [BotBrain.Action.ITEM, BotBrain.Action.REPAIR]
	match _brain.action:
		BotBrain.Action.FIGHT: goal = _fight.drive(_brain.target, delta)
		BotBrain.Action.ITEM, BotBrain.Action.REPAIR: goal = _fetch(_brain.place)
		BotBrain.Action.FLEE: goal = _hide(_brain.target)
		BotBrain.Action.TRAP: goal = _trap()
		_: goal = _roam.next(delta)
	if _jump.is_running():
		_jump.run(input, delta)
		return
	if is_free_sniper:
		var way_out := _fight.escape(_brain.target)
		if way_out != Vector3.INF:
			goal = way_out
	if _fight.is_sniper() and _tactics > 0:
		var was_cornered := _breakout.is_cornered()
		if _breakout.drive(input, delta):
			return
		if was_cornered:
			# Out of there. From here it plans a new way.
			_perch.reset()
	if _fight.stands:
		input.brake = true
		_here_time = 0.0
		return
	if _shakes_loose(input, delta) or (_may_use_lane() and _lane.drive(input, delta)):
		return
	if _fight.backs_up:
		_pilot.back_out(_car, input)
		return
	_pilot.drive_to(_car, input, _on_map(goal), delta)
	_swerve(input, delta)


## To the pad itself, or to the run-up when the item hangs in the air.
func _fetch(pad: ItemField.Place) -> Vector3:
	if pad.height == 0.0:
		return pad.at
	var at := _jump.approach(pad)
	return pad.at if at == Vector3.INF else at


## Behind the nearest cover.
func _hide(threat: BotSenses.Sighting) -> Vector3:
	return _spots.at if _spots.is_going() else _spots.duck(threat.place, 15.0, 45.0, 6.0)


## A busy place: the pads, where everybody comes by.
func _trap() -> Vector3:
	return _spots.at if _spots.is_going() else _spots.go_to(_roam.pick_pad(50.0, _guesses_plans), 9.0)


## An item counts more than a fight in a lane, unless someone blocks the way to it.
func _may_use_lane() -> bool:
	if _tactics == 0:
		return false
	if not _pilot.is_exact:
		return true
	return _senses.visible_rivals().any(func(one: BotSenses.Sighting) -> bool:
		return far(_car, one.place) < minf(far(_car, goal), 18.0) and absf(angle_to(_car, one.place)) < 0.6)


## Drives in soft waves on a long way under fire, so it is harder to hit. Never close to its goal.
func _swerve(input: DriverInput, delta: float) -> void:
	if _weave == 0.0 or _pilot.mode == Pilot.Mode.BACK or _car.speed_kmh() < 45.0 or far(_car, goal) < 28.0 or absf(input.steer) > 0.4:
		return
	if _fight.hurt_wait <= 0.0 and not _is_aimed_at():
		return
	_weave_time += delta
	var wave := sin(_weave_time * 3.4) * _weave
	if _pilot.room_to_side(_car, wave * 0.8, 14.0) > 12.0:
		input.steer = clampf(input.steer + wave, -1.0, 1.0)


## Every player can see where the gun of another car points.
func _is_aimed_at() -> bool:
	for sighting in _senses.visible_rivals():
		if is_instance_valid(sighting.car) and far(_car, sighting.place) < 70.0 and sighting.car.gun.direction().angle_to(_car.global_position + Vector3.UP - sighting.car.gun.pivot()) < 0.12:
			return true
	return false


## Hardly moved for a while, whatever the pilot tried: like a person it then just tries anything.
func _shakes_loose(input: DriverInput, delta: float) -> bool:
	_here_time += delta
	if far(_car, _here) > SMALL_PLACE:
		_here = _car.global_position
		_here_time = 0.0
	# The pilot is about to use the unstick button.
	if _here_time > PATIENCE and _car.recovery.progress == 0.0:
		_here_time = PATIENCE * 0.6
		_shake_time = randf_range(0.7, 1.6)
		_shake = Vector2(1.0 if randf() < 0.5 else -1.0, 1.0 if randf() < 0.5 else -1.0)
		_spots.forget()
		_roam.reset()
	_shake_time -= delta
	if _shake_time <= 0.0 or _car.recovery.progress > 0.0 or _pilot.room_to_side(_car, 0.0 if _shake.y > 0.0 else PI, 6.0) < 3.0:
		return false
	input.steer = _shake.x
	input.throttle = _shake.y
	return true


func _on_map(at: Vector3) -> Vector3:
	at.y = 0.0
	if _pilot.routes == null:
		return at
	var edge := _pilot.routes.half_size() - 5.0
	# Farther out it only drives straight at its goal, and that could be into the water.
	return at if not _pilot.routes.covers(flat(_car.global_position)) else Vector3(clampf(at.x, -edge, edge), 0.0, clampf(at.z, -edge, edge))


static func angle_to(car: Car, at: Vector3) -> float:
	var local := car.global_transform.affine_inverse() * at
	return atan2(local.x, -local.z)


static func far(car: Car, at: Vector3) -> float:
	return flat(car.global_position).distance_to(flat(at))


static func flat(value: Vector3) -> Vector3:
	return Vector3(value.x, 0.0, value.z)
