class_name BotBreakout
extends RefCounted
## Gets WARDEN out when somebody is already right beside it. Long plans are of no use there, so it tries out
## a few simple commands in its head, for the next second, and takes the one that ends farthest from the enemy.
## A heavy car that storms past needs time to turn, and that is the moment to get away.

const NEAR := 18.0  ## Metres. From here on it is cornered.
const FREE := 30.0  ## Metres. Then the normal way out goes on.
const STEP := 0.1
const LOOK_AHEAD := 1.8  ## Seconds
const HOLD := 0.25  ## Seconds it keeps to one command.
const TOUCH := 4.5  ## Metres between the middles of two cars that touch.
const HELD := 15.0  ## Metres that a second of touching is worth.
const WET := 60.0
const BLOCKED := 14.0  ## A wall or the water is worse than so many metres.
const FASTER := 0.35  ## Worth of every metre per second it has at the end.
const NOSE := 5.0  ## Metres from its middle that must still be on the ground.
const TURNING := 0.75  ## It always turns a bit later than it hopes.
const BRAKING := 13.0  ## Metres per second squared it can count on while it slides through a bend.
const KEEP := 1.5
const SAME_WAY := 5.0
const SIDE_LOOK := 0.7  ## Radians
const IDLE := 1.0  ## Seconds
const PAUSE := 2.5
const STUCK := 0.6  ## Seconds
const HUNTER_TURN := 1.5  ## Radians per second. So quickly the other car follows.
const HUNTER_GAIN := 6.0  ## Metres per second squared
const COMMANDS := [Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(1.0, -1.0), Vector2(1.0, 0.5), Vector2(1.0, -0.5), Vector2(-1.0, 0.0), Vector2(-1.0, 1.0), Vector2(-1.0, -1.0), Vector2.ZERO]  ## Throttle and steer. Zero is the brake.

var _car: Car
var _pilot: Pilot
var _senses: BotSenses
var _command := Vector2.ZERO
var _left: float = 0.0
var _is_cornered: bool = false
var _pushing: float = 0.0
var _idle: float = 0.0
var _pause: float = 0.0
var _stuck_way: float = 0.0  ## Forward or back, whichever did not work.
var _stuck_wait: float = 0.0


func _init(car: Car, pilot: Pilot, senses: BotSenses) -> void:
	_car = car
	_pilot = pilot
	_senses = senses


func reset() -> void:
	_is_cornered = false


func is_cornered() -> bool:
	return _is_cornered


## Returns true while it drives.
func drive(input: DriverInput, delta: float) -> bool:
	var hunter := _senses.closest()
	var gap := INF if hunter == null else BotMoves.far(_car, hunter.guess())
	_is_cornered = gap < (FREE if _is_cornered else NEAR)
	if not _is_cornered or _car.grounded_wheels < 2:
		_idle = 0.0
		return false
	# In a corner without any way out for a second, the pilot knows more tricks, such as backing up in steps.
	_idle = _idle + delta if _car.linear_velocity.length() < 1.0 else 0.0
	_pause = PAUSE if _idle > IDLE else _pause - delta
	if _pause > 0.0:
		_idle = 0.0
		return false
	_left -= delta
	if _left <= 0.0:
		_left = HOLD
		_command = _best_command(hunter)
	# Pushing against something its map does not show, such as another car.
	_pushing = _pushing + delta if absf(_car.forward_speed()) < 1.0 and _command != Vector2.ZERO else 0.0
	_stuck_wait -= delta
	if _pushing > STUCK:
		_pushing = 0.0
		_stuck_way = _command.x
		_stuck_wait = 1.0
		_left = 0.0
	if _brakes_at_shore(input):
		return true
	input.throttle = _command.x
	input.steer = _command.y
	input.brake = _command == Vector2.ZERO
	input.turbo = _command.x > 0.0
	return true


## Whatever the plan was: with the shore this close in front of it, it brakes and turns to the longer way.
func _brakes_at_shore(input: DriverInput) -> bool:
	var at := BotMoves.flat(_car.global_position)
	var move := BotMoves.flat(_car.linear_velocity)
	if _pilot.routes == null or not _pilot.routes.covers(at) or move.length() < 4.0 or not _ends_in_water(at, move.normalized(), move.length()):
		return false
	var forward := signf(_car.forward_speed())
	var right := _dry_way(at, move.normalized().rotated(Vector3.UP, -SIDE_LOOK))
	var left := _dry_way(at, move.normalized().rotated(Vector3.UP, SIDE_LOOK))
	input.throttle = -forward
	input.steer = (1.0 if right > left else -1.0) * forward
	input.brake = false
	input.turbo = false
	_left = 0.0
	return true


## Metres to the water in one direction.
func _dry_way(at: Vector3, way: Vector3) -> float:
	var far := 2.0
	while far < 40.0 and not _pilot.routes.is_void(at + way * far):
		far += 2.0
	return far


func _best_command(hunter: BotSenses.Sighting) -> Vector2:
	var best := Vector2(-_stuck_way if _stuck_wait > 0.0 else 1.0, 0.0)
	var most := -INF
	for command: Vector2 in COMMANDS:
		if _stuck_wait > 0.0 and command.x == _stuck_way:
			continue
		var score := _try(command, hunter) + (KEEP if command == _command else 0.0)
		# Going back and forth gets it nowhere.
		score += SAME_WAY if command.x == _command.x else 0.0
		if score > most:
			most = score
			best = command
	return best


## How good things look after a moment of driving like that.
func _try(command: Vector2, hunter: BotSenses.Sighting) -> float:
	var routes := _pilot.routes
	var at := BotMoves.flat(_car.global_position)
	var knows_map := routes != null and routes.covers(at)
	var is_on_road := knows_map and routes.is_free(at)
	var nose := BotMoves.flat(-_car.global_transform.basis.z).normalized()
	var speed := _car.forward_speed()
	# The car still drifts in its old direction for a moment.
	var slide := BotMoves.flat(_car.linear_velocity) - nose * speed
	var other := BotMoves.flat(hunter.guess())
	var hunt := BotMoves.flat(hunter.velocity)
	var hunt_speed := hunt.length()
	var hunt_nose := hunt.normalized() if hunt_speed > 2.0 else BotMoves.flat(hunter.ahead).normalized()
	var data := _car.data
	var gain := data.turbo_acceleration if _car.turbo.charge > 0.2 else data.acceleration
	var score := 0.0
	for i in roundi(LOOK_AHEAD / STEP):
		if command.x > 0.0:
			speed += (data.brake_deceleration if speed < 0.0 else gain * clampf(1.0 - speed * Car.KMH / data.turbo_speed, 0.0, 1.0)) * STEP
		elif command == Vector2.ZERO:
			speed = move_toward(speed, 0.0, data.brake_deceleration * STEP)
		else:
			speed = maxf(speed - (data.brake_deceleration if speed > 0.0 else data.acceleration * 0.7) * STEP, -data.reverse_speed / Car.KMH)
		var grip := clampf(absf(speed) / 7.0, 0.0, 1.0) * lerpf(1.0, 0.62, clampf(absf(speed) / 40.0, 0.0, 1.0))
		var before := nose * speed + slide
		nose = nose.rotated(Vector3.UP, -command.y * data.turn_rate * TURNING * grip * signf(speed) * STEP)
		slide = (before - nose * before.dot(nose)) * exp(-data.grip * STEP)
		var move := nose * speed + slide
		var next := at + move * STEP
		if knows_map and (routes.is_void(next + move.normalized() * NOSE) or routes.is_void(next + nose * NOSE * signf(speed))):
			# When every way ends in the water, the slowest one is still the best.
			return score - WET - absf(speed)
		if is_on_road and not routes.is_free(next):
			score -= BLOCKED * (1.0 - i * STEP / LOOK_AHEAD)
			speed = 0.0
			break
		at = next
		hunt_speed = minf(hunt_speed + HUNTER_GAIN * STEP, 32.0)
		hunt_nose = hunt_nose.rotated(Vector3.UP, clampf(hunt_nose.signed_angle_to(at - other, Vector3.UP), -HUNTER_TURN * STEP, HUNTER_TURN * STEP))
		other += hunt_nose * hunt_speed * STEP
		if at.distance_to(other) < TOUCH:
			if (nose * speed).dot(other - at) > 0.0:
				# It cannot drive through the other car.
				return score - BLOCKED
			# Neither can the other one, so waiting for it to pass is no way out.
			hunt_speed = minf(hunt_speed, speed)
			score -= HELD * STEP
	if knows_map and absf(speed) > 3.0 and _ends_in_water(at, nose, speed):
		return score - WET - absf(speed)
	return score + minf(at.distance_to(other), 40.0) + maxf(speed, 0.0) * FASTER


## So fast towards the shore that it could not stop any more.
func _ends_in_water(at: Vector3, nose: Vector3, speed: float) -> bool:
	var reach := speed * speed / (2.0 * BRAKING) + NOSE
	nose *= signf(speed)
	var far := 2.0
	while far < reach:
		if _pilot.routes.is_void(at + nose * far):
			return true
		far += 2.0
	return false
