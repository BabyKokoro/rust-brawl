class_name BotLane
extends RefCounted
## What a bot does between two walls with an enemy close by. There is no room for big moves there,
## so it picks one of three plain plans and sticks to it: push on, race to the end, or back out.

enum Plan { NONE, PUSH, RAM, RACE, LEAVE }

const WIDTH := 8.0  ## Metres to a wall on each side, measured from the car.
const DANGER := 28.0
const PLAN_TIME := 3.0
const DUEL_RANGE := 13.0
const LONGEST := 48.0

var plan := Plan.NONE

var _car: Car
var _info: Dictionary
var _pilot: Pilot
var _senses: BotSenses
var _rival: BotSenses.Sighting
var _exit := Vector3.INF
var _left: float = 0.0
var _look_wait: float = 0.0
var _rest: float = 0.0


func _init(car: Car, info: Dictionary, pilot: Pilot, senses: BotSenses) -> void:
	_car = car
	_info = info
	_pilot = pilot
	_senses = senses


func reset() -> void:
	plan = Plan.NONE
	_rest = 0.0


## Returns true while it drives. Without that the normal way of driving goes on.
func drive(input: DriverInput, delta: float) -> bool:
	_left -= delta
	_rest -= delta
	_look_wait -= delta
	if _look_wait <= 0.0:
		_look_wait = 0.2
		if plan != Plan.NONE and (_left <= 0.0 or not _is_narrow() or _is_over()):
			plan = Plan.NONE
			_rest = 0.4
		if plan == Plan.NONE and _rest <= 0.0:
			_make_plan()
	match plan:
		Plan.RAM:
			_pilot.prey = _rival.car
			_pilot.drive_to(_car, input, _rival.guess(0.3), delta)
		Plan.PUSH:
			if _distance() < DUEL_RANGE:
				input.brake = true
			else:
				_pilot.speed_limit = 45.0
				_pilot.drive_to(_car, input, _rival.guess(), delta)
		Plan.RACE: _pilot.drive_to(_car, input, _exit, delta)
		Plan.LEAVE: _pilot.back_out(_car, input)
		_: return false
	return true


func _is_over() -> bool:
	if not is_instance_valid(_rival.car) or not _rival.car.health.alive:
		return true
	match plan:
		Plan.RACE: return _car.global_position.distance_to(_exit) < 7.0
		Plan.LEAVE: return _pilot.room_to_side(_car, PI, 9.0) < 6.0
	return _rival.age > 1.5 or absf(BotMoves.angle_to(_car, _rival.place)) > 1.3


func _make_plan() -> void:
	_rival = _nearest()
	if _rival == null or not _is_narrow():
		return
	var angle := absf(BotMoves.angle_to(_car, _rival.place))
	if angle > 2.0:
		_exit = _find_exit()
		if _exit != Vector3.INF:
			_begin(Plan.RACE)
	elif angle < 0.9:
		_begin(_face_it())


func _begin(next: Plan) -> void:
	plan = next
	_left = PLAN_TIME


func _face_it() -> Plan:
	var mine := _car.health.hp
	# In a duel at arm's length the real HP decides. The bar above the car and its kind show it to everyone.
	var other := _rival.health * _rival.car.health.max_hp
	var is_open_behind := _pilot.room_to_side(_car, PI, 14.0) >= 13.0
	if _info["style"] == "ram" or (mine > other * 1.4 and _car.data.mass >= _rival.car.data.mass * 0.9):
		return Plan.RAM
	if is_open_behind and (mine < other * 0.6 or _car.shocked > 0.0 or (_info["style"] == "snipe" and _distance() < 22.0)):
		return Plan.LEAVE
	# Without a gun there is nothing to stand and shoot for.
	return Plan.RAM if _car.gun.cooling or _car.shocked > 0.0 else Plan.PUSH


func _nearest() -> BotSenses.Sighting:
	var best: BotSenses.Sighting = null
	for sighting in _senses.visible_rivals():
		var far := _car.global_position.distance_to(sighting.place)
		if far < DANGER and (best == null or far < _car.global_position.distance_to(best.place)):
			best = sighting
	return best


func _is_narrow() -> bool:
	return _pilot.room_to_side(_car, PI / 2.0, 9.0) < WIDTH and _pilot.room_to_side(_car, -PI / 2.0, 9.0) < WIDTH


## The first place ahead where the walls end. INF when the lane is closed.
func _find_exit() -> Vector3:
	var ahead := -_car.global_transform.basis.z
	ahead = Vector3(ahead.x, 0.0, ahead.z).normalized()
	var room := _pilot.room_to_side(_car, 0.0, LONGEST)
	if room < 10.0:
		return Vector3.INF
	var side := ahead.cross(Vector3.UP)
	var space := _car.get_world_3d().direct_space_state
	var far := 6.0
	while far < room - 4.0:
		var at := _car.global_position + ahead * far + Vector3.UP
		for way: float in [1.0, -1.0]:
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + side * way * 11.0, BotSenses.WALLS)).is_empty():
				return at + ahead * 5.0 + side * way * 3.0
		far += 3.0
	return _car.global_position + ahead * (room - 4.0)


func _distance() -> float:
	return _car.global_position.distance_to(_rival.place)
