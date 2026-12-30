class_name Pilot
extends RefCounted
## Drives a car to a place like a person would: around obstacles, slower before tight turns,
## and out of a dead end by backing up, turning away and trying another side.
## Every bot uses this. The numbers live in data/driving.json.

const FEELERS := [0.0, 14.0, -14.0, 28.0, -28.0, 45.0, -45.0, 65.0, -65.0, 88.0, -88.0]
const FEELER_HEIGHT := 0.55
const WALL_HEIGHT := 1.7
const TURN_SPEED := 7.0  ## Below this speed, in m/s, the turning circle does not get any smaller.
const BEND := 5  ## Route points on each side of a bend, about a car length.
const DETOUR_COST := 0.55
const COMMIT_BONUS := 0.4
const TRIES_BEFORE_RISK := 3
const RISK_TIME := 6.0  ## Seconds it dares to drive over a mine to get out of a dead end.

enum Mode { DRIVE, BACK }

var routes: RouteMap  ## Without a map the pilot only uses what is right in front of it.
var speed_limit: float = INF  ## km/h
var dangers := PackedVector3Array()  ## Mines it knows of. It drives around them like around a wall.
var prey: Car = null  ## A car it wants to hit, so it is no obstacle.
var saves_turbo: bool = false  ## Keeps its turbo for an escape.
var is_fleeing: bool = false  ## Uses every bit of turbo.
var is_exact: bool = false  ## It has to hit the place itself, such as an item. Then it brakes for the turn.
var mode := Mode.DRIVE
var tries: int = 0  ## How often it had to back up at this place.

var _rules := Rules.read("driving")
var _route := PackedVector3Array()
var _route_goal := Vector3.INF
var _route_wait: float = 0.0
var _sense_wait: float = randf() * 0.1
var _heading: float = 0.0  ## The chosen direction, in radians to the right of the nose.
var _room: float = INF
var _ahead: float = INF  ## Free distance straight in front of the nose.
var _shore: float = INF  ## Free distance to the water in the direction it moves.
var _turn_open: bool = true  ## The car can turn to its heading without backing up.
var _corner_limit: float = INF
var _turn_limit: float = INF
var _beside_time: float = 0.0
var _still: float = 0.0
var _hanging: float = 0.0
var _drifting: bool = false
var _drift_rest: float = 0.0  ## Seconds until it may slide again.
var _risk: float = 0.0
var _side: float = 1.0
var _commit: float = 0.0
var _backing: float = 0.0
var _back_from := Vector3.ZERO
var _trouble_at := Vector3.INF


## A better driver looks farther and plans its corners. The changes come from data/bots.json.
func train(changes: Dictionary) -> void:
	_rules = _rules.merged(changes, true)


func drive_to(car: Car, input: DriverInput, goal: Vector3, delta: float) -> void:
	_commit = maxf(_commit - delta, 0.0)
	_route_wait -= delta
	_sense_wait -= delta
	_risk = RISK_TIME if tries > TRIES_BEFORE_RISK else _risk - delta
	if _trouble_at != Vector3.INF and _flat(car.global_position).distance_to(_trouble_at) > _rules["new_place_distance"]:
		tries = 0
		_trouble_at = Vector3.INF
	# Hanging on an edge with its wheels in the air, only the button helps.
	_hanging = _hanging + delta if car.grounded_wheels < 2 and car.linear_velocity.length() < 1.0 else 0.0
	if _hanging > 1.5:
		tries = maxi(tries, int(_rules["tries_before_unstick"]))
		_trouble_at = _flat(car.global_position)
	if tries >= int(_rules["tries_before_unstick"]) and _call_for_help(car, input):
		return
	var next := _next_point(car, goal)
	var wanted := _angle_to(car, next)
	if mode == Mode.BACK:
		_back_up(car, input, wanted, delta)
		return
	if _sense_wait <= 0.0:
		_sense_wait = _rules["sense_interval"]
		_choose_heading(car, wanted)
	if not _turn_open and _ahead < float(_rules["nose_length"]) + _gap() and car.speed_kmh() < _rules["slowest_turn_kmh"]:
		_start_backing(car, wanted)
		return
	_fit_turn(car, next, wanted)
	# Still beside it after a while: a short way back makes room for the turn.
	var beside := absf(wanted) > 0.7 and _flat(car.global_position).distance_to(_flat(next)) < 12.0
	_beside_time = _beside_time + delta if beside else maxf(_beside_time - delta, 0.0)
	if _beside_time > (1.5 if is_exact else 3.0):
		_beside_time = 0.0
		_start_backing(car, wanted)
		return
	_go(car, input)
	# Pushing without moving means something is in the way.
	var pushing: bool = input.throttle > 0.3 and absf(car.speed_kmh()) < _rules["stuck_kmh"] and car.grounded_wheels > 1
	_still = _still + delta if pushing else 0.0
	if _still > _rules["stuck_time"]:
		_start_backing(car, wanted)


## A place close by and to the side lies inside the turning circle. Without this the car would
## drive around it forever. It slows down for a tighter turn, or drives on a bit and comes back.
func _fit_turn(car: Car, next: Vector3, wanted: float) -> void:
	_turn_limit = INF
	var distance := _flat(car.global_position).distance_to(_flat(next))
	if absf(wanted) < 0.25 or distance > 22.0:
		return
	# A near miss is enough, so the circle may pass beside the place.
	var needed := (distance + 1.5) / (2.0 * sin(minf(absf(wanted), PI / 2.0)))
	var tightest := TURN_SPEED / car.data.turn_rate * 1.15
	if needed < tightest and _ahead > 9.0:
		_heading = 0.0
		_room = _ahead
		_turn_open = true
	else:
		_turn_limit = maxf(car.data.turn_rate * (0.5 if is_exact else 0.8) * needed, float(_rules["slowest_turn_kmh"]) / Car.KMH)


## A point close ahead on the way to the goal that can be reached in a straight line.
func _next_point(car: Car, goal: Vector3) -> Vector3:
	var here := _flat(car.global_position)
	_corner_limit = INF
	if routes == null or not routes.covers(here) or not routes.covers(goal):
		return goal
	if _route_wait <= 0.0:
		_route_wait = _rules["route_interval"]
		if routes.is_open(here, goal):
			_route.clear()
		elif _route.is_empty() or _route_goal.distance_to(goal) > 1.0 or _distance_to_route(here) > _rules["leave_route_distance"]:
			# Otherwise it keeps its plan, so it does not waver between two ways around.
			_route = routes.find(here, goal)
			_route_goal = goal
	if _route.is_empty():
		return goal
	var nearest := 0
	for i in _route.size():
		if _route[i].distance_squared_to(here) < _route[nearest].distance_squared_to(here):
			nearest = i
	_corner_limit = _plan_corner(car, nearest) if _rules["plans_corners"] else INF
	var follow := maxf(_rules["follow_distance"], car.linear_velocity.length() * float(_rules["follow_time"]))
	var best := _route[mini(nearest + 2, _route.size() - 1)]
	for i in range(nearest + 3, _route.size()):
		if _route[i].distance_to(here) > follow or not routes.is_open(here, _route[i]):
			break
		best = _route[i]
	return best


## The speed that is still slow enough for the sharpest bend on the next part of the route.
func _plan_corner(car: Car, nearest: int) -> float:
	var speed := car.linear_velocity.length()
	var sight := speed * 1.4 + 8.0
	var limit := INF
	var far := 0.0
	var i := nearest
	while i + 2 * BEND < _route.size() and far < sight:
		var before := _route[i + BEND] - _route[i]
		var after := _route[i + 2 * BEND] - _route[i + BEND]
		var bend := before.angle_to(after)
		if bend > 0.5:
			# A car that turns by this angle over this distance.
			var corner := car.data.turn_rate * 0.8 * before.length() * 1.5 / bend
			limit = minf(limit, sqrt(corner * corner + 2.0 * car.data.brake_deceleration * 0.5 * maxf(far - 2.0, 0.0)))
		far += _route[i].distance_to(_route[i + 1])
		i += 1
	return limit


func _distance_to_route(here: Vector3) -> float:
	var best := INF
	for point in _route:
		best = minf(best, point.distance_to(here))
	return best


## Looks ahead with feelers and takes the open direction that is closest to the wanted one.
func _choose_heading(car: Car, wanted: float) -> void:
	var need := clampf(absf(car.forward_speed()) * float(_rules["look_time"]), _rules["look_min"], _rules["look_max"] if not is_fleeing else maxf(_rules["look_flee"], _rules["look_max"]))
	var base := clampf(wanted, -1.75, 1.75)
	var best_score := -INF
	for degrees: float in FEELERS:
		var angle := base + deg_to_rad(degrees)
		if absf(angle) > 2.0:
			continue
		var room := _look(car, angle, need)
		var score := minf(room / need, 1.0) - absf(degrees) / 88.0 * DETOUR_COST
		if _commit > 0.0 and angle * _side > 0.1:
			score += COMMIT_BONUS
		if score > best_score:
			best_score = score
			_heading = angle
			_room = room
		if degrees == 0.0 and room >= need and _commit <= 0.0:
			break
	_ahead = _look(car, 0.0, _rules["room_to_go"])
	var way := _flat(car.linear_velocity)
	_shore = INF
	if way.length() > 4.0:
		var reach := way.length() * 1.6 + 4.0
		var free := _floor_ahead(car.global_position, way.normalized(), reach)
		_shore = free if free < reach else INF
	_turn_open = absf(_heading) < 0.5 or _can_turn(car, _heading)


func _go(car: Car, input: DriverInput) -> void:
	var speed := car.forward_speed()
	var turn := absf(_heading)
	input.steer = clampf(_heading * 2.2, -1.0, 1.0)
	var limit := minf(minf(speed_limit / Car.KMH, _corner_limit), _turn_limit)
	if turn > 0.3:
		# The faster the car, the wider its turn.
		var reach := clampf(_room, 6.0, 26.0 if is_fleeing else 14.0)
		limit = minf(limit, maxf(car.data.turn_rate * 0.8 * reach / (2.0 * sin(minf(turn, PI / 2.0))), float(_rules["slowest_turn_kmh"]) / Car.KMH))
	var space_left := maxf(_room - float(_rules["nose_length"]) - 1.0, 0.0)
	if not _turn_open:
		limit = minf(limit, float(_rules["slowest_turn_kmh"]) / Car.KMH)
		space_left = minf(space_left, maxf(_ahead - float(_rules["nose_length"]) - 0.2, 0.0))
	limit = minf(limit, 2.5 + sqrt(2.0 * car.data.brake_deceleration * 0.55 * space_left))
	if _shore < INF:
		limit = minf(limit, 2.0 + sqrt(2.0 * car.data.brake_deceleration * 0.6 * maxf(_shore - 4.0, 0.0)))
	if speed > limit * 1.2 + 0.5:
		input.throttle = -1.0
	elif speed > limit:
		input.throttle = 0.0
	else:
		input.throttle = 1.0
	_drift(car, input, limit)
	input.turbo = not saves_turbo and speed_limit == INF and turn < (0.25 if is_fleeing else 0.12) \
		and _room >= float(_rules["look_max"]) * (0.7 if is_fleeing else 1.0) and (car.turbo.charge > 0.5 or (is_fleeing and car.turbo.charge > 0.05))


## Slides through a sharp bend with the gas held, which keeps more speed than braking and fills the turbo faster.
## The car goes on in its old direction for a moment, so there must be room on that side.
func _drift(car: Car, input: DriverInput, limit: float) -> void:
	var turn := absf(_heading)
	var is_going := _drifting
	_drifting = false
	_drift_rest -= 1.0 / Engine.physics_ticks_per_second
	if not _rules["uses_drift"] or is_exact or not _turn_open or car.grounded_wheels < 4:
		return
	var speed := car.forward_speed()
	if turn < (_rules["drift_end"] if is_going else _rules["drift_turn"]) or speed * Car.KMH < car.data.top_speed * float(_rules["drift_speed"]) or speed > maxf(limit, 1.0) * _rules["drift_over"]:
		return
	if not is_going and (_drift_rest > 0.0 or minf(_shore, _look(car, 0.0, speed * float(_rules["drift_room"]))) < speed * float(_rules["drift_room"])):
		return
	_drift_rest = _rules["drift_rest"]
	_drifting = true
	input.drift = true
	input.throttle = 1.0
	input.steer = signf(_heading)


## In a narrow place it uses every bit of room.
func _gap() -> float:
	return _rules["nose_gap"] if tries < 2 else _rules["nose_gap_tight"]


func _start_backing(car: Car, wanted: float) -> void:
	mode = Mode.BACK
	tries += 1
	_still = 0.0
	_backing = 0.0
	_back_from = car.global_position
	_trouble_at = _flat(car.global_position)
	# Swinging to the wanted side several times turns a car around in a narrow place.
	# When that does not help, it tries the other side for a while.
	if absf(wanted) > 0.35:
		_side = signf(wanted)
	else:
		_side = 1.0 if _look(car, 1.0, 14.0) >= _look(car, -1.0, 14.0) else -1.0
	if (tries - 1) / int(_rules["tries_per_side"]) % 2 == 1:
		_side = -_side


func _back_up(car: Car, input: DriverInput, wanted: float, delta: float) -> void:
	_backing += delta
	input.throttle = -1.0
	# In reverse the wheels point the other way to swing the nose to the chosen side.
	input.steer = -_side
	var far := car.global_position.distance_to(_back_from)
	var enough := float(_rules["back_distance"]) + float(_rules["back_distance_step"]) * float((tries - 1) % int(_rules["tries_per_side"]))
	var way_out := clampf(wanted if wanted * _side > 0.0 else 0.0, -0.8, 0.8) + _side * 0.15
	_still = _still + delta if absf(car.speed_kmh()) < _rules["stuck_kmh"] and _backing > 0.4 else 0.0
	var done: bool = far > enough and _look(car, way_out, _rules["room_to_go"]) >= _rules["room_to_go"]
	if done and absf(wanted) > 0.5:
		done = _can_turn(car, minf(absf(wanted), PI / 2.0) * _side)
	var blocked: bool = _backing > 0.2 and _floor_ahead(car.global_position, _flat(car.global_transform.basis.z).normalized(), 6.0) < 5.0
	blocked = blocked or _backing > 0.2 and _look(car, PI, 6.0) < float(_rules["nose_length"]) + minf(_gap(), 0.7)
	if done or blocked or _still > 0.35 or _backing > _rules["back_time"]:
		mode = Mode.DRIVE
		_still = 0.0
		_commit = _rules["commit_time"]
		_sense_wait = 0.0
		_route_wait = 0.0


## Straight back between two walls, with the tail towards the side that has more room.
func back_out(car: Car, input: DriverInput) -> void:
	mode = Mode.DRIVE
	_still = 0.0
	input.throttle = -1.0
	var right := _look(car, PI - 0.3, 12.0)
	var left := _look(car, PI + 0.3, 12.0)
	input.steer = clampf((right - left) * 0.25, -0.6, 0.6)


## The last word on the commands, whoever gave them. In a place without another way it takes the risk.
func keep_off_dangers(car: Car, input: DriverInput) -> void:
	if not dangers.is_empty() and _risk <= 0.0 and car.grounded_wheels > 1:
		DangerGuard.apply(car, input, dangers, _rules)


## The same button a player has, with the same limits.
func _call_for_help(car: Car, input: DriverInput) -> bool:
	if car.recovery.cooldown > 0.0 or car.recovery.is_locked():
		tries = 0
		return false
	input.brake = true
	input.unstick = true
	return true


## Follows the outer front corner through the turn and looks for anything in its way.
func _can_turn(car: Car, heading: float) -> bool:
	var side := signf(heading)
	var width: float = _rules["car_half_width"]
	var nose: float = _rules["nose_length"]
	var speed := maxf(absf(car.forward_speed()), float(_rules["slowest_turn_kmh"]) / Car.KMH)
	var radius := speed / (car.data.turn_rate * 0.95 * clampf(speed / 7.0, 0.0, 1.0))
	var at := Transform3D(Basis.looking_at(_flat(-car.global_transform.basis.z).normalized()), car.global_position + Vector3.UP * FEELER_HEIGHT)
	var space := car.get_world_3d().direct_space_state
	var ignored := _ignored(car)
	var last := at.origin
	var steps := ceili(minf(absf(heading), PI / 2.0) / 0.4)
	for i in steps + 1:
		var angle := minf(absf(heading), PI / 2.0) * i / steps
		var center := Vector3(side * radius * (1.0 - cos(angle)), 0.0, -radius * sin(angle))
		var corner := at * (center + Vector3(-side * width, 0.0, -nose).rotated(Vector3.UP, -side * angle))
		var query := PhysicsRayQueryParameters3D.create(last, corner, 3, ignored)
		var hit := space.intersect_ray(query)
		if not hit.is_empty() and hit.normal.y < 0.7 or (routes and routes.is_void(corner)):
			return false
		if _risk <= 0.0 and _is_dangerous(at * center):
			return false
		last = corner
	return true


func _is_dangerous(at: Vector3) -> bool:
	for danger in dangers:
		if absf(danger.y - at.y) < 2.5 and _flat(danger - at).length() < _rules["danger_room"]:
			return true
	return false


## Free distance in one direction, as wide as the car. Cars that drive away count as farther.
func _look(car: Car, angle: float, distance: float) -> float:
	var forward := _flat(-car.global_transform.basis.z).normalized()
	var direction := forward.rotated(Vector3.UP, -angle)
	var side := direction.cross(Vector3.UP) * float(_rules["car_half_width"])
	var space := car.get_world_3d().direct_space_state
	var ignored := _ignored(car)
	var nearest := INF
	for edge: float in [-1.0, 1.0]:
		var from := car.global_position + Vector3.UP * FEELER_HEIGHT + side * edge
		var query := PhysicsRayQueryParameters3D.create(from, from + direction * distance, 3, ignored)
		var hit := space.intersect_ray(query)
		if hit.is_empty() or hit.normal.y > 0.7:
			continue
		var free := from.distance_to(hit.position)
		if hit.collider is Car:
			free += maxf((hit.collider as Car).linear_velocity.dot(direction), 0.0) * 0.8
		nearest = minf(nearest, free)
	nearest = minf(nearest, _danger_ahead(car, direction, distance))
	return minf(nearest, _floor_ahead(car.global_position, direction, distance))


## Distance to the first mine in the way. After some tries in a place without another way it takes the risk.
func _danger_ahead(car: Car, direction: Vector3, distance: float) -> float:
	if _risk > 0.0:
		return INF
	var nearest := INF
	for at in dangers:
		var offset := at - car.global_position
		var along := offset.dot(direction)
		if along > 0.0 and along < distance and absf(offset.y) < 2.5 and (_flat(offset) - direction * along).length() < _rules["danger_room"]:
			nearest = minf(nearest, maxf(along - 1.0, 0.0))
	return nearest


## Distance to the edge of the dock.
func _floor_ahead(from: Vector3, direction: Vector3, distance: float) -> float:
	if routes == null or not routes.covers(from):
		return distance
	var side := direction.cross(Vector3.UP) * float(_rules["car_half_width"])
	var far := 1.0
	while far < distance:
		var at := from + direction * far
		# Close to the edge only the middle of the car counts, or it could not get away from there.
		if routes.is_void(at) or (far > 2.5 and (routes.is_void(at + side) or routes.is_void(at - side))):
			return far
		far += 1.0
	return distance


func _angle_to(car: Car, place: Vector3) -> float:
	var local := car.global_transform.affine_inverse() * place
	return atan2(local.x, -local.z)


## Free distance straight ahead. The other car does not count.
func room_ahead(car: Car, distance: float, without: Car, angle := 0.0) -> float:
	var before := prey
	prey = without
	var room := _look(car, angle, distance)
	prey = before
	return room


## True when a car that cannot stop would end up in the water, with no wall before it.
## A low barrier does not count, because a charging car jumps over it.
func leads_into_water(car: Car, distance: float, angle := 0.0) -> bool:
	var forward := _flat(-car.global_transform.basis.z).normalized().rotated(Vector3.UP, -angle)
	var edge := _floor_ahead(car.global_position, forward, distance)
	if edge >= distance:
		return false
	var from := car.global_position + Vector3.UP * WALL_HEIGHT
	return car.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + forward * edge, 1)).is_empty()


## Free distance at an angle, in radians to the right of the nose.
func room_to_side(car: Car, angle: float, distance: float) -> float:
	return _look(car, angle, distance)


## What the feelers ignore: the car itself and its prey.
func _ignored(car: Car) -> Array[RID]:
	var list: Array[RID] = [car.get_rid()]
	if is_instance_valid(prey):
		list.append(prey.get_rid())
	return list


func _flat(value: Vector3) -> Vector3:
	return Vector3(value.x, 0.0, value.z)
