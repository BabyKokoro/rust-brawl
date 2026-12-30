class_name PilotEyes
extends RefCounted
## What a pilot sees around its car: free distances to walls, other cars, the shore and the mines it remembers.

const FEELER_HEIGHT := 0.55
const WALL_HEIGHT := 1.7
const MINE_HEIGHT := 2.5  ## A mine on the deck does not matter below it.

var routes: RouteMap  ## Without a map it only sees what is right in front of it.
var dangers := PackedVector3Array()  ## Mines it knows of. They count like a wall.
var prey: Car = null  ## A car it wants to hit, so it is no obstacle.
var takes_risks: bool = false  ## Does not look out for mines, to get out of a dead end.

var _rules: Dictionary


func _init(rules: Dictionary) -> void:
	_rules = rules


## Free distance in one direction, as wide as the car. Cars that drive away count as farther.
func look(car: Car, angle: float, distance: float) -> float:
	var forward := RouteMap.flat(-car.global_transform.basis.z).normalized()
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
	return minf(nearest, floor_ahead(car.global_position, direction, distance))


## Free distance straight ahead. The other car does not count.
func room_ahead(car: Car, distance: float, without: Car, angle := 0.0) -> float:
	var before := prey
	prey = without
	var room := look(car, angle, distance)
	prey = before
	return room


## Distance to the first mine in the way. After some tries in a place without another way it takes the risk.
func _danger_ahead(car: Car, direction: Vector3, distance: float) -> float:
	if takes_risks:
		return INF
	var nearest := INF
	for at in dangers:
		var offset := at - car.global_position
		var along := offset.dot(direction)
		if along > 0.0 and along < distance and absf(offset.y) < MINE_HEIGHT and (RouteMap.flat(offset) - direction * along).length() < _rules["danger_room"]:
			nearest = minf(nearest, maxf(along - 1.0, 0.0))
	return nearest


## Distance to the edge of the dock.
func floor_ahead(from: Vector3, direction: Vector3, distance: float) -> float:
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


## True when a car that cannot stop would end up in the water, with no wall before it.
## A low barrier does not count, because a charging car jumps over it.
func leads_into_water(car: Car, distance: float, angle := 0.0) -> bool:
	var forward := RouteMap.flat(-car.global_transform.basis.z).normalized().rotated(Vector3.UP, -angle)
	var edge := floor_ahead(car.global_position, forward, distance)
	if edge >= distance:
		return false
	var from := car.global_position + Vector3.UP * WALL_HEIGHT
	return car.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + forward * edge, 1)).is_empty()


## Follows the outer front corner through the turn and looks for anything in its way.
func can_turn(car: Car, heading: float) -> bool:
	var side := signf(heading)
	var width: float = _rules["car_half_width"]
	var nose: float = _rules["nose_length"]
	var speed := maxf(absf(car.forward_speed()), float(_rules["slowest_turn_kmh"]) / Car.KMH)
	var radius := speed / (car.data.turn_rate * 0.95 * clampf(speed / 7.0, 0.0, 1.0))
	var at := Transform3D(Basis.looking_at(RouteMap.flat(-car.global_transform.basis.z).normalized()), car.global_position + Vector3.UP * FEELER_HEIGHT)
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
		if not takes_risks and _is_dangerous(at * center):
			return false
		last = corner
	return true


func _is_dangerous(at: Vector3) -> bool:
	for danger in dangers:
		if absf(danger.y - at.y) < MINE_HEIGHT and RouteMap.flat(danger - at).length() < _rules["danger_room"]:
			return true
	return false


## What the feelers ignore: the car itself and its prey.
func _ignored(car: Car) -> Array[RID]:
	var list: Array[RID] = [car.get_rid()]
	if is_instance_valid(prey):
		list.append(prey.get_rid())
	return list
