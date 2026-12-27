class_name BotMoves
extends RefCounted
## Turns the chosen action into a place to drive to. Every character has its own way to attack.

const ARRIVED := 6.0
const CLOSE_CALL := 11.0
const SHOTS_PER_SPOT := 3
const SMALL_PLACE := 7.0
const PATIENCE := 7.0
const GONE_BEFORE := 0.5

var goal := Vector3.INF

var _car: Car
var _info: Dictionary
var _brain: BotBrain
var _pilot: Pilot
var _tactics: int
var _senses: BotSenses
var _field: ItemField
var _spot := Vector3.INF  ## A place to attack from, or to hide.
var _spot_time: float = 0.0
var _spot_action := -1
var _hide_wait: float = 0.0
var _roam_to := Vector3.INF
var _shots: int = 0
var _swing: float = 1.0
var _uses_cover: bool
var _guesses_plans: bool
var _weave: float
var _weave_time: float = 0.0
var _hurt_wait: float = 0.0
var _here := Vector3.INF
var _here_time: float = 0.0
var _shake_time: float = 0.0
var _shake := Vector2.ZERO  ## Steer and throttle.
var _lane: BotLane
var _perch: BotPerch
var _backs_up: bool = false  ## Rolls back with its gun on the car in front.


func _init(car: Car, info: Dictionary, level: Dictionary, brain: BotBrain, pilot: Pilot, senses: BotSenses, field: ItemField) -> void:
	_tactics = int(level["tactics_level"])
	_senses = senses
	_car = car
	_info = info
	_brain = brain
	_pilot = pilot
	_field = field
	_lane = BotLane.new(car, info, pilot, senses)
	_perch = BotPerch.new(car, info, pilot, senses)
	_uses_cover = Bots.wit(level, "uses_cover", false)
	_guesses_plans = Bots.wit(level, "guesses_plans", false)
	_weave = Bots.wit(level, "weave", 0.0)
	car.health.damaged.connect(func(_amount: float, attacker: Car) -> void:
		if attacker and attacker != _car:
			_hurt_wait = 2.5)
	car.gun.fired.connect(func(_from: Vector3, _to: Vector3, _hit: Dictionary) -> void: _shots += 1)


func reset() -> void:
	_spot = Vector3.INF
	_roam_to = Vector3.INF
	_shots = 0
	_lane.reset()
	_perch.reset()


func drive(input: DriverInput, delta: float) -> void:
	_spot_time -= delta
	_hide_wait -= delta
	if _brain.action != _spot_action:
		_spot_action = _brain.action
		_spot = Vector3.INF
	_pilot.speed_limit = INF
	_pilot.prey = null
	_pilot.saves_turbo = _info["style"] == "snipe" and _tactics > 0 and _brain.action in [BotBrain.Action.ATTACK, BotBrain.Action.ROAM]
	_pilot.is_fleeing = false
	_backs_up = false
	_perch.update(delta)
	_pilot.is_exact = _brain.action in [BotBrain.Action.ITEM, BotBrain.Action.REPAIR]
	match _brain.action:
		BotBrain.Action.ATTACK: goal = _attack(_brain.target)
		BotBrain.Action.CHASE: goal = _follow(_brain.target)
		BotBrain.Action.ITEM, BotBrain.Action.REPAIR: goal = _brain.place.at
		BotBrain.Action.FLEE: goal = _hide(_brain.target)
		BotBrain.Action.TRAP: goal = _trap()
		_: goal = _roam()
	if _info["style"] == "snipe" and _tactics > 0 and _brain.action in [BotBrain.Action.ATTACK, BotBrain.Action.CHASE, BotBrain.Action.ROAM]:
		_stay_away()
	if _shakes_loose(input, delta) or (_may_use_lane() and _lane.drive(input, delta)):
		return
	if _backs_up:
		_pilot.back_out(_car, input)
		return
	_pilot.drive_to(_car, input, _on_map(goal), delta)
	_swerve(input, delta)


## An item counts more than a fight in a lane, unless someone blocks the way to it.
func _may_use_lane() -> bool:
	if _tactics == 0:
		return false
	if not _pilot.is_exact:
		return true
	return _senses.visible_rivals().any(func(one: BotSenses.Sighting) -> bool:
		return _far(one.place) < minf(_far(goal), 18.0) and absf(angle_to(_car, one.place)) < 0.6)


## Drives in soft waves on a long way under fire, so it is harder to hit. Never close to its goal.
func _swerve(input: DriverInput, delta: float) -> void:
	_hurt_wait -= delta
	if _weave == 0.0 or _pilot.mode == Pilot.Mode.BACK or _car.speed_kmh() < 45.0 or _far(goal) < 28.0 or absf(input.steer) > 0.4:
		return
	if _hurt_wait <= 0.0 and not _is_aimed_at():
		return
	_weave_time += delta
	var wave := sin(_weave_time * 3.4) * _weave
	if _pilot.room_to_side(_car, wave * 0.8, 14.0) > 12.0:
		input.steer = clampf(input.steer + wave, -1.0, 1.0)


## Every player can see where the gun of another car points.
func _is_aimed_at() -> bool:
	for sighting in _senses.visible_rivals():
		if is_instance_valid(sighting.car) and _far(sighting.place) < 70.0 and sighting.car.gun.direction().angle_to(_car.global_position + Vector3.UP - sighting.car.gun.pivot()) < 0.12:
			return true
	return false


## Out of sight. A good driver guesses that a hurt car goes to a repair kit.
func _follow(target: BotSenses.Sighting) -> Vector3:
	if _guesses_plans and target.health < 0.45:
		var best := Vector3.INF
		for pad: ItemField.Place in _senses.items:
			if _senses.items[pad]["kind"] == "repair_kit" and pad.height == 0.0 and pad.at.distance_to(target.place) < 70.0:
				if best == Vector3.INF or pad.at.distance_to(target.place) < best.distance_to(target.place):
					best = pad.at
		if best != Vector3.INF:
			return best
	return target.guess()


## Hardly moved for a while, whatever the pilot tried: like a person it then just tries anything.
func _shakes_loose(input: DriverInput, delta: float) -> bool:
	_here_time += delta
	if _far(_here) > SMALL_PLACE:
		_here = _car.global_position
		_here_time = 0.0
	# The pilot is about to use the unstick button.
	if _here_time > PATIENCE and _car.recovery.progress == 0.0:
		_here_time = PATIENCE * 0.6
		_shake_time = randf_range(0.7, 1.6)
		_shake = Vector2(1.0 if randf() < 0.5 else -1.0, 1.0 if randf() < 0.5 else -1.0)
		_spot = Vector3.INF
		_roam_to = Vector3.INF
	_shake_time -= delta
	if _shake_time <= 0.0 or _car.recovery.progress > 0.0 or _pilot.room_to_side(_car, 0.0 if _shake.y > 0.0 else PI, 6.0) < 3.0:
		return false
	input.steer = _shake.x
	input.throttle = _shake.y
	return true


## Turns away from a car that storms at it. RAZE never does, and WARDEN has its own way.
func _keep_clear() -> bool:
	if _info["style"] in ["ram", "snipe"] or _tactics == 0 or _on_the_way():
		return false
	var room := maxf(float(_info["range_min"]) * 0.65, 23.0 if _uses_cover else 17.0)
	for sighting in _senses.visible_rivals():
		var offset := _flat(_car.global_position - sighting.place)
		var closing := sighting.velocity.dot(offset.normalized())
		if offset.length() < room and closing > 7.0:
			_go_around(sighting, maxf(float(_info["range_min"]) + 5.0, 30.0), maxf(_info["range_max"], 55.0), 4.0)
			return true
	return false


func _attack(target: BotSenses.Sighting) -> Vector3:
	if _keep_clear():
		return _spot
	match _info["style"]:
		"ram": return _ram(target)
		"backstab": return _backstab(target)
		"snipe": return _snipe(target)
	return _pass_by(target)


## RAZE: straight at the other car, a bit ahead of it. After a miss it drives on before it turns.
func _ram(target: BotSenses.Sighting) -> Vector3:
	var distance := _far(target.place)
	if _on_the_way():
		return _spot
	if distance < CLOSE_CALL and absf(angle_to(_car, target.place)) > 1.2:
		return _go_around(target, 20.0, 34.0, 2.2)
	_pilot.prey = target.car
	return target.guess(minf(distance / maxf(_car.linear_velocity.length(), 12.0), 0.8))


## SLICK: comes from behind and stays there. Face to face it swings out to the side.
func _backstab(target: BotSenses.Sighting) -> Vector3:
	var distance := _far(target.place)
	if _on_the_way():
		return _spot
	var from_target := _flat(_car.global_position - target.place).normalized()
	var ahead := _flat(target.ahead).normalized()
	var side := ahead.cross(Vector3.UP)
	if distance < float(_info["range_min"]):
		return _go_around(target, 18.0, 32.0, 2.6)
	# The sting took its weapons: now or never. Shortly before they work again it is gone.
	var helpless := target.car.shocked
	if _tactics > 0 and helpless > GONE_BEFORE and target.age < 0.4:
		_pilot.speed_limit = INF if distance > 16.0 else maxf(target.velocity.length() * Car.KMH, 30.0)
		return target.guess(0.3) - ahead * 9.0
	if _uses_cover and helpless > 0.0 and target.health > 0.3:
		return _duck(target, 2.6)
	# Noticed: a good SLICK is gone before the duel starts, and comes back from behind.
	var is_noticed := ahead.dot(from_target) > 0.85 or _hurt_wait > 1.5
	if _uses_cover and distance < 50.0 and target.health > 0.3 and is_noticed and _hide_wait <= 0.0:
		_hide_wait = 5.0
		return _duck(target, 2.6)
	if from_target.dot(ahead) > 0.1 and distance < 45.0:
		_swing = 1.0 if from_target.dot(side) >= 0.0 else -1.0
		return target.guess(0.6) + side * _swing * 17.0 - ahead * 8.0
	if distance < 24.0:
		# Sticks to the tail, just far enough to stay out of reach.
		_pilot.speed_limit = maxf(target.velocity.length() * Car.KMH * (1.0 if distance > 16.0 else 0.8), 25.0)
	return target.guess(0.3)


## WARDEN: fires from far away, with more than one way out, and is gone before anyone arrives.
func _snipe(target: BotSenses.Sighting) -> Vector3:
	if _perch.is_moving():
		return _perch.spot
	var distance := _far(target.place)
	if _on_the_way():
		return _spot
	if _uses_cover and _shots >= SHOTS_PER_SPOT:
		# Peeks, fires, and hides while the gun cools down.
		_shots = 0
		return _duck(target, 3.2)
	if distance < float(_info["range_min"]) * 0.85 or (_shots >= SHOTS_PER_SPOT and distance < float(_info["range_max"])):
		_shots = 0
		return _perch.leave(target, null)
	if distance < float(_info["range_max"]):
		var aligned := absf(angle_to(_car, target.place)) < 0.45
		_pilot.speed_limit = (9.0 if distance < float(_info["range_min"]) + 6.0 else 18.0) if aligned else 34.0
	return target.guess()


## Leaves early, with the turbo it saved. In front of its gun it first rolls back and keeps firing.
func _stay_away() -> void:
	if not _perch.is_escaping():
		var threat := _perch.threat()
		if threat == null:
			return
		if _perch.wants_to_back_up(threat):
			_backs_up = true
			return
		_shots = 0
		_perch.leave(_brain.target, threat)
	_pilot.saves_turbo = false
	_pilot.is_fleeing = true
	_pilot.speed_limit = INF
	goal = _perch.spot


## MAGPIE: runs past with its gun firing, and comes back from another side.
func _pass_by(target: BotSenses.Sighting) -> Vector3:
	var distance := _far(target.place)
	if _on_the_way():
		return _spot
	if distance < float(_info["range_min"]):
		_swing = -_swing
		return _go_around(target, _info["range_min"], _info["range_max"], 3.5)
	if distance < float(_info["range_max"]):
		_pilot.speed_limit = 62.0
	var side := _flat(target.place - _car.global_position).cross(Vector3.UP).normalized()
	return target.guess(0.3) + side * _swing * 7.0


func _go_around(target: BotSenses.Sighting, near: float, far: float, time: float) -> Vector3:
	_spot = _pick_spot(target.place, near, far, true)
	_spot_time = time
	return _spot


## Behind something close by, where the other car cannot see it.
func _duck(target: BotSenses.Sighting, time: float) -> Vector3:
	_spot = _pick_spot(_car.global_position, 7.0, 30.0, false, target.place)
	_spot_time = time
	return _spot


func _on_the_way() -> bool:
	return _spot != Vector3.INF and _spot_time > 0.0 and _far(_spot) > ARRIVED


## Behind the nearest cover.
func _hide(threat: BotSenses.Sighting) -> Vector3:
	if not _on_the_way():
		_spot = _pick_spot(_car.global_position, 15.0, 45.0, false, threat.place)
		_spot_time = 6.0
	return _spot


## A busy place: the pads, where everybody comes by.
func _trap() -> Vector3:
	if not _on_the_way():
		_spot = _pick_pad(50.0, _guesses_plans)
		_spot_time = 9.0
	return _spot


## Nothing in sight: from pad to pad, because that is where the others are.
func _roam() -> Vector3:
	if _roam_to == Vector3.INF or _far(_roam_to) < ARRIVED * 1.5 or _spot_time < -12.0:
		_roam_to = _next_stop()
		_spot_time = 0.0
	return _roam_to


## The pads it has not seen for the longest time, without turning around for them.
func _next_stop() -> Vector3:
	var best := Vector3.INF
	var best_score := -INF
	if _field:
		for pad in _field.places:
			if pad.height > 0.0 or _far(pad.at) < 14.0:
				continue
			var unseen: float = minf(_senses.items[pad]["age"], 40.0) if _senses.items.has(pad) else 40.0
			var score := unseen / 20.0 - _far(pad.at) / 60.0 - absf(angle_to(_car, pad.at)) * 0.5 + randf() * 0.5
			if _info["style"] == "snipe":
				score -= _perch.crowd_at(pad.at)
			if score > best_score:
				best_score = score
				best = pad.at
	return best if best != Vector3.INF else _pick_pad(INF)


## With a bait it takes a pad where an item lies, because someone will come for it.
func _pick_pad(reach: float, wants_bait := false) -> Vector3:
	var options: Array[Vector3] = []
	if _field:
		for pad in _field.places:
			if pad.height == 0.0 and _far(pad.at) > 12.0 and _far(pad.at) < reach:
				if wants_bait and _senses.items.has(pad) and _senses.items[pad]["kind"] != "":
					return pad.at
				options.append(pad.at)
	return options.pick_random() if not options.is_empty() else _car.global_position - _car.global_transform.basis.z * 20.0


## Tries some places around another car. Good ones are free, close by and in sight of it, or out of its sight.
func _pick_spot(around: Vector3, near: float, far: float, wants_sight: bool, watcher := Vector3.INF) -> Vector3:
	if watcher == Vector3.INF:
		watcher = around
	var best := _car.global_position - _car.global_transform.basis.z * 18.0
	var best_score := -INF
	var routes := _pilot.routes
	var space := _car.get_world_3d().direct_space_state
	for i in 12:
		var at := _flat(around) + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(near, far)
		if routes and (not routes.covers(at) or not routes.is_free(at)):
			continue
		var way := _flat(at - _car.global_position)
		var score := -way.length() / 60.0 - absf(angle_to(_car, at)) * 0.25
		# Not past the other car.
		var past := _flat(watcher - _car.global_position)
		if past.length() < way.length() and past.angle_to(way) < 0.35:
			score -= 0.8
		var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.6, watcher + Vector3.UP * 1.4, BotSenses.WALLS)
		if space.intersect_ray(query).is_empty() == wants_sight:
			score += 0.9
		if score > best_score:
			best_score = score
			best = at
	return best


func _on_map(at: Vector3) -> Vector3:
	at.y = 0.0
	if _pilot.routes == null:
		return at
	var edge := _pilot.routes.half_size() - 5.0
	# Farther out it only drives straight at its goal, and that could be into the water.
	return at if not _pilot.routes.covers(_flat(_car.global_position)) else Vector3(clampf(at.x, -edge, edge), 0.0, clampf(at.z, -edge, edge))


func _far(at: Vector3) -> float:
	return _flat(_car.global_position).distance_to(_flat(at))


static func angle_to(car: Car, at: Vector3) -> float:
	var local := car.global_transform.affine_inverse() * at
	return atan2(local.x, -local.z)


static func _flat(value: Vector3) -> Vector3:
	return Vector3(value.x, 0.0, value.z)
