class_name PilotRoute
extends RefCounted
## The way a pilot follows across the map. It keeps its plan, so it does not waver between two ways around.

const BEND := 5  ## Route points on each side of a bend, about a car length.

var corner_limit: float = INF  ## Metres per second that are slow enough for the next bend.

var _rules: Dictionary
var _points := PackedVector3Array()
var _goal := Vector3.INF
var _wait: float = 0.0


func _init(rules: Dictionary) -> void:
	_rules = rules


func update(delta: float) -> void:
	_wait -= delta


## Looks at the map again right away.
func hurry() -> void:
	_wait = 0.0


## A point close ahead on the way to the goal that can be reached in a straight line.
func next_point(car: Car, goal: Vector3, routes: RouteMap) -> Vector3:
	var here := RouteMap.flat(car.global_position)
	corner_limit = INF
	if routes == null or not routes.covers(here) or not routes.covers(goal):
		return goal
	if _wait <= 0.0:
		_wait = _rules["route_interval"]
		if routes.is_open(here, goal):
			_points.clear()
		elif _points.is_empty() or _goal.distance_to(goal) > 1.0 or _distance_from(here) > _rules["leave_route_distance"]:
			# Otherwise it keeps its plan, so it does not waver between two ways around.
			_points = routes.find(here, goal)
			_goal = goal
	if _points.is_empty():
		return goal
	var nearest := 0
	for i in _points.size():
		if _points[i].distance_squared_to(here) < _points[nearest].distance_squared_to(here):
			nearest = i
	corner_limit = _plan_corner(car, nearest) if _rules["plans_corners"] else INF
	var follow := maxf(_rules["follow_distance"], car.linear_velocity.length() * float(_rules["follow_time"]))
	var best := _points[mini(nearest + 2, _points.size() - 1)]
	for i in range(nearest + 3, _points.size()):
		if _points[i].distance_to(here) > follow or not routes.is_open(here, _points[i]):
			break
		best = _points[i]
	return best


## The speed that is still slow enough for the sharpest bend on the next part of the route.
func _plan_corner(car: Car, nearest: int) -> float:
	var speed := car.linear_velocity.length()
	var sight := speed * 1.4 + 8.0
	var limit := INF
	var far := 0.0
	var i := nearest
	while i + 2 * BEND < _points.size() and far < sight:
		var before := _points[i + BEND] - _points[i]
		var after := _points[i + 2 * BEND] - _points[i + BEND]
		var bend := before.angle_to(after)
		if bend > 0.5:
			# A car that turns by this angle over this distance.
			var corner := car.data.turn_rate * 0.8 * before.length() * 1.5 / bend
			limit = minf(limit, sqrt(corner * corner + 2.0 * car.data.brake_deceleration * 0.5 * maxf(far - 2.0, 0.0)))
		far += _points[i].distance_to(_points[i + 1])
		i += 1
	return limit


func _distance_from(here: Vector3) -> float:
	var best := INF
	for point in _points:
		best = minf(best, point.distance_to(here))
	return best
