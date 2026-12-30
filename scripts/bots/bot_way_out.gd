class_name BotWayOut
extends RefCounted
## Compares places for WARDEN by the real ways that lead there: who arrives first, whom its own way passes,
## and how many ways lead out again. That is a lot of work, so it does one small part in every physics step.

const WAYS := 8
const WAY_LENGTH := 16.0  ## So much free road counts as a way out.
const AHEAD := 0.45  ## Worth of every second it gets there before the enemy could.
const CRUISE := 27.0  ## Metres per second.
const STRIDE := 5  ## Route points from one look to the next.
const BEND_TIME := 0.7  ## Seconds that a turn of one radian costs.
const PASSING := 26.0  ## Metres. Closer than this its way must not lead past anyone.
const PASSING_COST := 2.0

## A place with everything that speaks for it.
class Option:
	var at: Vector3
	var score: float

var _routes: RouteMap
var _senses: BotSenses
var _options: Array[Option] = []
var _part: int = 0
var _here := Vector3.ZERO
var _nose := Vector3.FORWARD
var _enemy := Vector3.ZERO
var _way_worth: float
var _way := PackedVector3Array()


func _init(routes: RouteMap, senses: BotSenses) -> void:
	_routes = routes
	_senses = senses


## Every way out counts as much as way_worth, up to three.
func begin(options: Array[Option], car: Car, enemy: Vector3, way_worth: float) -> void:
	_options = options
	_part = 0
	_here = BotMoves.flat(car.global_position)
	_nose = BotMoves.flat(-car.global_transform.basis.z)
	_enemy = BotMoves.flat(enemy)
	_way_worth = way_worth


func stop() -> void:
	_options = []


func is_busy() -> bool:
	return not _options.is_empty()


## Does one part. Returns the best place after the last one, and INF before that.
func step() -> Vector3:
	var option := _options[_part / 3]
	match _part % 3:
		0:
			_way = _find(_here, option.at)
			option.score -= _passes() * PASSING_COST + _drive_time(_way, _nose.angle_to(_way[mini(STRIDE, _way.size() - 1)] - _here)) * AHEAD
		1: option.score += minf(_drive_time(_find(_enemy, option.at), 0.0), 8.0) * AHEAD
		2: option.score += minf(_ways_out(option.at), 3.0) * _way_worth
	_part += 1
	if _part < _options.size() * 3:
		return Vector3.INF
	var best := _options[0]
	for one in _options:
		if one.score > best.score:
			best = one
	stop()
	return best.at


func _find(from: Vector3, to: Vector3) -> PackedVector3Array:
	var way := PackedVector3Array() if _routes == null else _routes.find(from, to)
	return way if way.size() > 1 else PackedVector3Array([from, to])


## How close its own way leads past the others: 0 is far enough, and 1 is right through them.
func _passes() -> float:
	var worst := 0.0
	for one in _senses.rivals():
		var place := BotMoves.flat(one.guess(0.7))
		var now := _here.distance_to(place)
		for i in range(0, _way.size(), STRIDE):
			var gap := _way[i].distance_to(place)
			# Somebody who is close already does not count, as long as the way leads away.
			if gap < now - 1.0:
				worst = maxf(worst, clampf(1.0 - gap / PASSING, 0.0, 1.0))
	return worst


## Seconds for a way: every bend costs speed.
func _drive_time(way: PackedVector3Array, first_turn: float) -> float:
	var length := way[0].distance_to(way[-1]) if way.size() <= STRIDE else 0.0
	var bends := first_turn
	for i in range(STRIDE, way.size(), STRIDE):
		length += way[i].distance_to(way[i - STRIDE])
		if i >= 2 * STRIDE:
			bends += (way[i] - way[i - STRIDE]).angle_to(way[i - STRIDE] - way[i - 2 * STRIDE])
	return length / CRUISE + bends * BEND_TIME


## Counts the free directions that do not lead to the enemy. Two of them side by side are one way.
func _ways_out(at: Vector3) -> int:
	if _routes == null:
		return 2
	var count := 0
	var last_open := false
	for i in WAYS:
		var direction := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / WAYS)
		var is_open := direction.angle_to(_enemy - at) > 0.9 and _routes.is_open(at, at + direction * WAY_LENGTH)
		if is_open and not last_open:
			count += 1
		last_open = is_open
	return count
