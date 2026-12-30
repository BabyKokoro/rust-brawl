class_name BotGuess
extends RefCounted
## Guesses where another car will be in a moment, from what every player can see: its place, its speed and how it
## turns. Nobody knows what the other driver will do, so this drives several ways into the future at once:
## on like now, straight, to both sides, braking, and to a place that driver probably wants to reach.

const STEP := 0.1  ## Seconds
const TURN := 1.5  ## Radians per second of a car that turns hard.
const STANDING := 3.0  ## Metres per second
const SETTLE := 0.8  ## Seconds until a turn it sees now is probably over.
const HURT := 0.45
const KIT_RANGE := 70.0
const CHASE_ANGLE := 0.4
const WAY_OUT := [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]

## One way the other car may take: a place for every step, and how likely it is compared with the others.
class Way:
	var places := PackedVector3Array()
	var weight: float

var _car: Car
var _senses: BotSenses
var _routes: RouteMap


func _init(car: Car, senses: BotSenses, routes: RouteMap) -> void:
	_car = car
	_senses = senses
	_routes = routes


func ways(target: BotSenses.Sighting, time: float) -> Array[Way]:
	var list: Array[Way] = []
	if RouteMap.flat(target.velocity).length() < STANDING:
		# A car that stands still mostly stays there for a moment.
		list.append(_drive(target, time, 0.0, 0.0, 5.0))
		list.append(_drive(target, time, 0.0, 9.0, 1.5))
		list.append(_drive(target, time, 0.0, -7.0, 1.0))
		return list
	list.append(_drive(target, time, target.turn, 2.0, 3.0))
	list.append(_drive(target, time, 0.0, 2.0, 2.0))
	list.append(_drive(target, time, TURN * 0.5, 0.0, 0.8))
	list.append(_drive(target, time, -TURN * 0.5, 0.0, 0.8))
	list.append(_drive(target, time, TURN, 0.0, 0.4))
	list.append(_drive(target, time, -TURN, 0.0, 0.4))
	list.append(_drive(target, time, target.turn, -14.0, 1.0))
	var wish := _wish(target)
	if wish != Vector3.INF:
		list.append(_drive(target, time, 0.0, 2.0, 3.0, wish))
	return list


## The circle that catches as many of the ways as possible after that time. Returns [place, part of the ways].
func best_spot(target: BotSenses.Sighting, time: float, radius: float) -> Array:
	var list := ways(target, time)
	var all := 0.0
	var middle := Vector3.ZERO
	for way in list:
		all += way.weight
		middle += way.places[-1] * way.weight
	var spots := PackedVector3Array([middle / all])
	for way in list:
		spots.append(way.places[-1])
		spots.append((way.places[-1] + list[0].places[-1]) * 0.5)
	var best := spots[0]
	var most := 0.0
	for spot in spots:
		var caught := 0.0
		for way in list:
			# Close to the edge it is only half as sure.
			caught += way.weight * clampf((radius + 1.0 - spot.distance_to(way.places[-1])) * 0.5, 0.0, 1.0)
		if caught > most:
			most = caught
			best = spot
	return [best, most / all]


## A hurt car wants the repair kit both of them know, and a hunter comes straight at this car.
func _wish(target: BotSenses.Sighting) -> Vector3:
	var best := Vector3.INF
	if target.health < HURT:
		for pad: ItemField.Place in _senses.items:
			var far := pad.at.distance_to(target.place)
			if _senses.items[pad]["kind"] == "repair_kit" and pad.height == 0.0 and far < KIT_RANGE and (best == Vector3.INF or far < best.distance_to(target.place)):
				best = pad.at
	if best == Vector3.INF and target.velocity.angle_to(_car.global_position - target.place) < CHASE_ANGLE:
		best = _car.global_position
	return best


## Drives one way. In front of a wall it turns to the open side, and without one it stops.
func _drive(target: BotSenses.Sighting, time: float, turn: float, gas: float, weight: float, goal := Vector3.INF) -> Way:
	var way := Way.new()
	way.weight = weight
	var at := RouteMap.flat(target.place)
	var move := RouteMap.flat(target.velocity)
	var speed := move.length()
	var ahead := move.normalized() if speed >= STANDING else RouteMap.flat(target.ahead).normalized()
	if speed < STANDING and gas == 0.0:
		speed = 0.0
	var knows_road := _routes != null and _routes.covers(at) and _routes.is_free(at)
	var steps := maxi(roundi((time + target.age) / STEP), 1)
	for i in steps:
		speed = clampf(speed + gas * STEP, -12.0 if gas < 0.0 and move.length() < STANDING else 0.0, 42.0)
		if goal != Vector3.INF:
			var side := ahead.signed_angle_to(goal - at, Vector3.UP)
			ahead = ahead.rotated(Vector3.UP, clampf(side, -TURN * STEP, TURN * STEP))
		elif turn != 0.0:
			ahead = ahead.rotated(Vector3.UP, turn * STEP * clampf(2.0 - i * STEP / SETTLE, 0.0, 1.0))
		if knows_road:
			var free := false
			for change: float in WAY_OUT:
				var next := ahead.rotated(Vector3.UP, change)
				# It looks one car length ahead, like the driver does.
				if _routes.is_free(at + next * (speed * STEP + signf(speed) * 3.0)):
					free = true
					if change != 0.0:
						ahead = ahead.rotated(Vector3.UP, clampf(change, -TURN * STEP * 1.5, TURN * STEP * 1.5))
						speed *= 0.93
					break
			if not free:
				speed *= 0.6
		var next_place := at + ahead * speed * STEP
		if knows_road and not _routes.is_free(next_place):
			speed = 0.0
		else:
			at = next_place
		way.places.append(at)
	return way
