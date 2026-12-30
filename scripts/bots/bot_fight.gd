class_name BotFight
extends RefCounted
## One fight with one car, from the first sight to the moment it is lost. Every character has its own way:
## RAZE rams, SLICK comes from behind, MAGPIE keeps its gun on the target, and WARDEN stands still and shoots.
## When the other car is out of sight the others go after it, but WARDEN waits for it.

const HIDDEN := 0.6  ## Seconds without seeing the target until it counts as gone behind a corner.
const LOST := 2.5  ## After so many seconds the attack is over and the search begins.
const CLOSE_CALL := 11.0
const GONE_BEFORE := 0.5
const REPLAN := 0.8
const ALIGNED := 0.45  ## Radians. The gun reaches the target without turning the car.

var stands: bool = false  ## Stay right here, with the gun on the target.
var backs_up: bool = false  ## Roll back with the gun on the car in front.
var hurt_wait: float = 0.0  ## Seconds since the last hit still count as being under fire.

var _car: Car
var _info: Dictionary
var _pilot: Pilot
var _senses: BotSenses
var _spots: BotSpots
var _perch: BotPerch
var _tactics: int
var _uses_cover: bool
var _guesses_plans: bool
var _hide_wait: float = 0.0
var _swing: float = 1.0
var _pressing: float = 0.0  ## Seconds MAGPIE has kept its gun on the target.
var _waiting: float = 0.0  ## Seconds WARDEN has watched the corner.
var _replan: float = 0.0  ## Seconds until it may choose another way out.
var _stood: float = 0.0  ## Seconds it has been shooting from this place.


func _init(car: Car, info: Dictionary, level: Dictionary, pilot: Pilot, senses: BotSenses, spots: BotSpots, perch: BotPerch) -> void:
	_car = car
	_info = info
	_pilot = pilot
	_senses = senses
	_spots = spots
	_perch = perch
	_tactics = int(level["tactics_level"])
	_uses_cover = Bots.wit(level, "uses_cover", false)
	_guesses_plans = Bots.wit(level, "guesses_plans", false)
	car.health.damaged.connect(func(_amount: float, attacker: Car) -> void:
		if attacker and attacker != _car:
			hurt_wait = 2.5)


func update(delta: float) -> void:
	stands = false
	backs_up = false
	hurt_wait -= delta
	_hide_wait -= delta
	_pressing = maxf(_pressing - delta * 0.5, 0.0)


func is_sniper() -> bool:
	return _info["style"] == "snipe"


## Where to drive in this fight.
func drive(target: BotSenses.Sighting, delta: float) -> Vector3:
	if is_sniper():
		return _snipe(target, delta)
	if target.age >= LOST:
		return _follow(target)
	if _keep_clear():
		return _spots.at
	if _spots.is_going():
		return _spots.at
	match _info["style"]:
		"ram": return _ram(target)
		"backstab": return _backstab(target)
	return _press(target, delta)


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


## Turns away from a car that storms at it. RAZE never does, and WARDEN has its own way.
func _keep_clear() -> bool:
	if _info["style"] == "ram" or _tactics == 0 or _spots.is_going() or _has_storm():
		return false
	var room := maxf(float(_info["range_min"]) * 0.65, 23.0 if _uses_cover else 17.0)
	for sighting in _senses.visible_rivals():
		var offset := BotMoves.flat(_car.global_position - sighting.place)
		var closing := sighting.velocity.dot(offset.normalized())
		if offset.length() < room and closing > 7.0:
			_spots.go_around(sighting, maxf(float(_info["range_min"]) + 5.0, 30.0), maxf(_info["range_max"], 55.0), 4.0)
			return true
	return false


## RAZE: to the place where both cars meet, instead of after the tail of the other one.
## After a miss it drives on before it turns.
func _ram(target: BotSenses.Sighting) -> Vector3:
	if BotMoves.far(_car, target.place) < CLOSE_CALL and absf(BotMoves.angle_to(_car, target.place)) > 1.2:
		return _spots.go_around(target, 20.0, 34.0, 2.2)
	_pilot.prey = target.car
	return meeting_point(target)


## Where a car that drives on like now can be caught. Nobody drives through a wall, so the guess ends there.
func meeting_point(target: BotSenses.Sighting) -> Vector3:
	var offset := BotMoves.flat(target.place - _car.global_position)
	var speed := maxf(_car.linear_velocity.length(), _car.data.top_speed / Car.KMH * 0.8)
	var move := BotMoves.flat(target.velocity)
	# |offset + move * time| = speed * time
	var a := speed * speed - move.length_squared()
	var b := offset.dot(move)
	var time := Bots.rule("intercept_time")
	if a > 0.1:
		time = minf((b + sqrt(b * b + a * offset.length_squared())) / a, time)
	var routes := _pilot.routes
	while routes and time > 0.3 and routes.covers(target.place) and not routes.is_open(target.place, target.place + move * time):
		time *= 0.6
	return target.place + move * time


## SLICK: comes from behind and stays there. Face to face it swings out to the side.
func _backstab(target: BotSenses.Sighting) -> Vector3:
	var distance := BotMoves.far(_car, target.place)
	var from_target := BotMoves.flat(_car.global_position - target.place).normalized()
	var ahead := BotMoves.flat(target.ahead).normalized()
	var side := ahead.cross(Vector3.UP)
	if distance < float(_info["range_min"]):
		return _spots.go_around(target, 18.0, 32.0, 2.6)
	# The sting took its weapons: now or never. Shortly before they work again it is gone.
	var helpless := target.car.shocked
	if _tactics > 0 and helpless > GONE_BEFORE and target.age < 0.4:
		_pilot.speed_limit = INF if distance > 16.0 else maxf(target.velocity.length() * Car.KMH, 30.0)
		return target.guess(0.3) - ahead * 9.0
	if _uses_cover and helpless > 0.0 and target.health > 0.3:
		return _spots.duck(target.place, 7.0, 30.0, 2.6)
	# Noticed: a good SLICK is gone before the duel starts, and comes back from behind.
	var is_noticed := ahead.dot(from_target) > 0.85 or hurt_wait > 1.5
	if _uses_cover and distance < 50.0 and target.health > 0.3 and is_noticed and _hide_wait <= 0.0:
		_hide_wait = 5.0
		return _spots.duck(target.place, 7.0, 30.0, 2.6)
	if from_target.dot(ahead) > 0.1 and distance < 45.0:
		_swing = 1.0 if from_target.dot(side) >= 0.0 else -1.0
		return target.guess(0.6) + side * _swing * 17.0 - ahead * 8.0
	if distance < 24.0:
		# Sticks to the tail, just far enough to stay out of reach.
		_pilot.speed_limit = maxf(target.velocity.length() * Car.KMH * (1.0 if distance > 16.0 else 0.8), 25.0)
	return target.guess(0.3)


## MAGPIE: slows down in front of the target and keeps its gun on it for a while. Then it comes from another side.
func _press(target: BotSenses.Sighting, delta: float) -> Vector3:
	var distance := BotMoves.far(_car, target.place)
	if _has_storm() and distance < Bots.rule("cling_from"):
		return _cling(target, distance)
	var least := float(_info["range_min"])
	if distance < least * 0.55 or _pressing > Bots.rule("press_time"):
		_pressing = 0.0
		_swing = -_swing
		return _spots.go_around(target, least, _info["range_max"], 2.6)
	var way := BotMoves.flat(target.place - _car.global_position).normalized()
	if distance < float(_info["range_max"]):
		if absf(BotMoves.angle_to(_car, target.place)) < ALIGNED:
			_pressing += delta * 1.5
		# As fast as the target drives away, and a bit more while there is still room.
		var leaving := maxf(target.velocity.dot(way), 0.0) * Car.KMH
		_pilot.speed_limit = maxf(leaving + (distance - least) * 1.6, 14.0)
	return target.guess(0.3) + way.cross(Vector3.UP) * _swing * 4.0


## Its special move is ready or running, and it knows that it works best close up.
func _has_storm() -> bool:
	return _car.ability is BulletStorm and _tactics > 0 and (_car.ability.is_ready() or _car.ability.state != Ability.State.CHARGING)


## MAGPIE with Bullet Storm: so close that the spinning brass cuts the target too.
func _cling(target: BotSenses.Sighting, distance: float) -> Vector3:
	_pressing = 0.0
	var way := BotMoves.flat(target.place - _car.global_position).normalized()
	var near := float(_car.ability.rules["whirl_radius"]) - 1.0
	if distance < 16.0:
		_pilot.speed_limit = maxf((maxf(target.velocity.dot(way), 0.0) + (distance - near) * 2.0) * Car.KMH, 8.0)
	_pilot.prey = target.car
	return target.guess(0.3)


## WARDEN: stands still at a good distance and shoots. It only leaves when somebody really comes close,
## and it never goes after a car that disappears: it watches the corner, and then takes another place.
func _snipe(target: BotSenses.Sighting, delta: float) -> Vector3:
	if _perch.is_moving():
		return _perch.spot
	if target.age >= HIDDEN:
		_waiting += delta
		if _waiting < Bots.rule("watch_time"):
			# Somebody behind it is only a dot on the minimap, so it turns to that side first.
			stands = absf(BotMoves.angle_to(_car, target.place)) < ALIGNED
			_pilot.speed_limit = 30.0
			return target.place
		_waiting = 0.0
		return _perch.leave(target, null)
	_waiting = 0.0
	var distance := BotMoves.far(_car, target.place)
	if distance < Bots.rule("too_close"):
		return _perch.leave(target, null)
	if distance < float(_info["range_max"]):
		stands = absf(BotMoves.angle_to(_car, target.place)) < ALIGNED
		_pilot.speed_limit = 30.0
	# Whoever is hit here, or fires from one place for long, is easy to find. So it takes another place.
	_stood = _stood + delta if stands else 0.0
	if _stood > Bots.rule("stay_time") or (_stood > Bots.rule("stay_under_fire") and hurt_wait > 0.0):
		_stood = 0.0
		stands = false
		return _perch.leave(target, null)
	return target.guess()


## Leaves with the turbo it saved. In front of its gun it first rolls back and keeps firing.
## Returns where to, or INF when nobody is too close.
func escape(target: BotSenses.Sighting) -> Vector3:
	_replan -= 1.0 / Engine.physics_ticks_per_second
	if _perch.has_escaped() or (_perch.is_escaping() and _replan <= 0.0 and _perch.is_cut_off()):
		# Far enough away, or somebody else stands in the way out.
		_perch.reset()
	if not _perch.is_escaping():
		var threat := _perch.threat()
		if threat == null:
			return Vector3.INF
		if _perch.wants_to_back_up(threat):
			backs_up = true
			stands = false
			return Vector3.INF
		_perch.leave(target, threat)
		_replan = REPLAN
	stands = false
	_pilot.saves_turbo = false
	_pilot.is_fleeing = true
	_pilot.speed_limit = INF
	return _perch.spot
