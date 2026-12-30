class_name BotSkills
extends RefCounted
## When a bot uses its special move, and where it aims it. It waits for a moment in which the other car can hardly
## get away. The longer it waits, the less picky it gets. How often it guesses right depends on the difficulty.

const LOOK := 0.15  ## Seconds between two looks, because guessing is a lot of work.
const STING_TIME := 0.4  ## Seconds until the venom lands.
const CLOUD_AHEAD := 0.06  ## Seconds of driving that the venom lands in front of the car.
const CHARGE_ANGLES := [0.0, 0.08, -0.08, 0.17, -0.17, 0.27, -0.27]
const CHARGE_SIDE := 2.3  ## So close beside its nose a car is hit.
const CHARGE_LENGTH := 3.5
const CHARGE_RANGE := Vector2(9.0, 48.0)
const WATER_RANGE := 95.0  ## The charge itself, and the way it needs to brake after a miss.

var _car: Car
var _tactics: int
var _pilot: Pilot
var _memory: BotMemory
var _senses: BotSenses
var _guess: BotGuess
var _warning: float
var _guess_right: float
var _is_right: bool = true  ## Whether it reads the other driver this time.
var _luck: float = 1.0  ## How far off a wrong guess is.
var _waited: float = 0.0  ## Seconds the move has been ready.
var _look_wait: float = 0.0
var _wants: bool = false
var _spot := Vector3.ZERO
var _way := Vector3.ZERO  ## The direction of the charge.
var _victim: BotSenses.Sighting = null


func _init(car: Car, level: Dictionary, pilot: Pilot, senses: BotSenses, memory: BotMemory) -> void:
	_car = car
	_tactics = int(level["tactics_level"])
	_guess_right = level["guess_right"]
	_pilot = pilot
	_memory = memory
	_senses = senses
	_guess = BotGuess.new(car, senses, pilot.routes)
	_warning = Rules.read("abilities")["warning"]


func reset() -> void:
	_waited = 0.0
	_wants = false
	_victim = null


## The target is the car the gun points at, or null when it sees nobody.
func update(input: DriverInput, target: BotSenses.Sighting, delta: float) -> void:
	var ability := _car.ability
	_look_wait -= delta
	if ability is Stampede and ability.state != Ability.State.CHARGING:
		_steer_charge(input)
		return
	if not ability.is_ready():
		_waited = 0.0
		_wants = false
		return
	if _waited == 0.0:
		_is_right = randf() < _guess_right
		_luck = randf_range(0.2, 1.7)
	_waited += delta
	if ability is SkyStrike and _tactics > 0 and _aim_beside(ability):
		input.has_skill_point = true
		input.skill_point = _spot
		input.ability = true
		return
	if target == null:
		_wants = false
		return
	if _look_wait <= 0.0:
		_look_wait = LOOK
		_wants = _is_good_moment(ability, target)
	if ability is AimedAbility:
		input.has_skill_point = true
		input.skill_point = _spot
		if _tactics == 0 and ability is VenomSting:
			input.skill_car = target.car
	# The button has to go up first, so this may take two steps.
	input.ability = _wants


func _is_good_moment(ability: Ability, target: BotSenses.Sighting) -> bool:
	var distance := _car.global_position.distance_to(target.place)
	var angle := absf(BotMoves.angle_to(_car, target.place))
	if ability is BulletStorm:
		return _wants_storm(ability, target, distance, angle)
	if ability is Stampede:
		return _wants_charge(target, distance)
	if ability is VenomSting:
		return _wants_sting(ability, target, distance, angle)
	return _wants_strike(ability, target, distance, angle)


## How sure it wants to be right now, 0 to 1.
func _need() -> float:
	return lerpf(Bots.rule("sure_first"), Bots.rule("sure_later"), clampf(_waited / Bots.rule("sure_time"), 0.0, 1.0))


## MAGPIE: close up, where bullets and brass both hit. Or as a shield against somebody who shoots from close by.
func _wants_storm(ability: Ability, target: BotSenses.Sighting, distance: float, angle: float) -> bool:
	if _tactics == 0:
		return angle < 0.45 and distance < 42.0
	if angle < 0.4 and distance < Bots.rule("storm_range"):
		return true
	if distance < float(ability.rules["whirl_radius"]) * 0.8:
		return true
	return angle < 0.4 and distance < Bots.rule("shield_range") and _memory.danger_of(target.car) > Bots.rule("shield_danger")


## SLICK: from behind, or to take the weapon of a car that is about to shoot. The cloud lies in front of the car.
func _wants_sting(ability: Ability, target: BotSenses.Sighting, distance: float, angle: float) -> bool:
	_spot = target.place
	if _tactics > 0:
		_spot = target.guess(STING_TIME)
		if _is_right:
			_spot = (_guess.ways(target, STING_TIME)[0] as BotGuess.Way).places[-1] + target.velocity * CLOUD_AHEAD
	var reach := float(ability.rules["range"]) - 1.0
	if angle > 0.45 or distance > reach or _car.global_position.distance_to(_spot) > reach or target.car.shocked > 0.0:
		return false
	if _tactics == 0 or _waited > Bots.rule("sting_time") or target.health < 0.4:
		return true
	var is_behind := _car.is_behind(target.car)
	var is_faced := target.ahead.angle_to(_car.global_position - target.place) < 0.5
	return is_behind or is_faced


## WARDEN: where the eagle lands on as many of the ways the other car may take as possible.
func _wants_strike(ability: Ability, target: BotSenses.Sighting, distance: float, angle: float) -> bool:
	var time := _warning + float(ability.rules["delay"])
	if angle > 0.5 or distance < 12.0 or distance > float(ability.rules["range"]) - 5.0:
		return false
	if _tactics == 0 or not _is_right:
		# Easy bots aim at the place where it is now, and a wrong guess is only a straight line.
		_spot = target.place + target.velocity * (time * _luck if _tactics > 0 else 0.0)
		return target.velocity.length() < 14.0
	var best := _guess.best_spot(target, time, float(ability.rules["radius"]))
	_spot = best[0]
	return best[1] >= _need()


## WARDEN with somebody right beside it: the eagle comes down between them. Its wind throws every car but its own.
func _aim_beside(ability: Ability) -> bool:
	var hunter := _senses.closest()
	if hunter == null or BotMoves.far(_car, hunter.guess()) > Bots.rule("corner_strike"):
		return false
	# Whoever hangs on stays about as far away as now, wherever this car is by then.
	var here := _car.global_position + _car.linear_velocity * (_warning + float(ability.rules["delay"]))
	_spot = here + hunter.guess() - _car.global_position
	if absf(BotMoves.angle_to(_car, _spot)) > 0.6:
		_spot = here
	return true


## RAZE: a charge hardly turns, so its direction must be right from the start.
func _wants_charge(target: BotSenses.Sighting, distance: float) -> bool:
	if distance < CHARGE_RANGE.x or distance > CHARGE_RANGE.y or absf(BotMoves.angle_to(_car, target.place)) > 0.7:
		return false
	var best := _best_charge(target, _warning)
	if best[1] < _need():
		return false
	var angle := _angle_of(best[0])
	var reach := minf(distance, 30.0)
	if _pilot.room_ahead(_car, reach, target.car, angle) < reach - 1.0 or _pilot.leads_into_water(_car, WATER_RANGE, angle):
		return false
	_way = best[0]
	_victim = target
	return true


## The direction that hits the other car on as many of its ways as possible. Returns [direction, part of the ways].
func _best_charge(target: BotSenses.Sighting, warning: float) -> Array:
	var rules := _car.ability.rules
	var time := warning + float(rules["duration"]) * 0.8
	var ahead := BotMoves.flat(-_car.global_transform.basis.z).normalized()
	var ways: Array[BotGuess.Way] = []
	if _tactics > 0 and _is_right:
		ways = _guess.ways(target, time)
	else:
		ways = [_straight(target, time)]
	var all := 0.0
	for way in ways:
		all += way.weight
	# Straight at the first way is a good start, the others lie around it.
	var middle := clampf(ahead.signed_angle_to(_meet(ways[0], warning) - BotMoves.flat(_car.global_position), Vector3.UP), -0.45, 0.45)
	var best := ahead
	var most := -1.0
	for change: float in CHARGE_ANGLES:
		var way_out := ahead.rotated(Vector3.UP, middle + change)
		var caught := 0.0
		for way in ways:
			if _crosses(way, way_out, warning):
				caught += way.weight
		if caught > most:
			most = caught
			best = way_out
	return [best, most / all]


func _straight(target: BotSenses.Sighting, time: float) -> BotGuess.Way:
	var way := BotGuess.Way.new()
	way.weight = 1.0
	for i in roundi(time / BotGuess.STEP):
		way.places.append(BotMoves.flat(target.place + target.velocity * (i + 1) * BotGuess.STEP * (_luck if _tactics > 0 else 0.0)))
	return way


## Where it would run into a car on that way.
func _meet(way: BotGuess.Way, warning: float) -> Vector3:
	var here := BotMoves.flat(_car.global_position)
	for i in way.places.size():
		if here.distance_to(way.places[i]) <= _charge_way((i + 1) * BotGuess.STEP, warning):
			return way.places[i]
	return way.places[-1]


func _crosses(way: BotGuess.Way, direction: Vector3, warning: float) -> bool:
	var here := BotMoves.flat(_car.global_position)
	var side := direction.cross(Vector3.UP)
	for i in way.places.size():
		var offset := way.places[i] - here
		if absf(offset.dot(side)) < CHARGE_SIDE and absf(offset.dot(direction) - _charge_way((i + 1) * BotGuess.STEP, warning)) < CHARGE_LENGTH:
			return true
	return false


## Metres from here after some seconds: first as fast as now, then faster until it charges.
func _charge_way(time: float, warning: float) -> float:
	var rules := _car.ability.rules
	var speed := maxf(_car.forward_speed(), 0.0)
	var top := float(rules["speed_kmh"]) / Car.KMH
	var way := speed * minf(time, warning)
	var left := maxf(time - warning, 0.0)
	var rising := maxf(top - speed, 0.0) / float(rules["acceleration"])
	var early := minf(left, rising)
	return way + speed * early + 0.5 * float(rules["acceleration"]) * early * early + top * (left - early)


## Turns to its direction during the warning, and keeps correcting a little while it charges.
func _steer_charge(input: DriverInput) -> void:
	var is_active := _car.ability.is_active()
	if is_active and _pilot.leads_into_water(_car, 45.0):
		input.steer = 1.0 if _pilot.room_to_side(_car, 0.5, 45.0) > _pilot.room_to_side(_car, -0.5, 45.0) else -1.0
		return
	if _victim == null or not is_instance_valid(_victim.car) or not _victim.car.health.alive:
		return
	if _look_wait <= 0.0 and _victim.age < 0.4:
		_look_wait = LOOK
		var next: Vector3 = _best_charge(_victim, 0.0 if is_active else maxf(_warning - _car.ability.time, 0.0))[0]
		if is_active or not _pilot.leads_into_water(_car, WATER_RANGE, _angle_of(next)):
			_way = next
	input.steer = clampf(_angle_of(_way) * 4.0, -1.0, 1.0)
	input.throttle = 1.0
	input.brake = false
	input.drift = false


## In radians to the right of the nose.
func _angle_of(way: Vector3) -> float:
	return -BotMoves.flat(-_car.global_transform.basis.z).signed_angle_to(way, Vector3.UP)
