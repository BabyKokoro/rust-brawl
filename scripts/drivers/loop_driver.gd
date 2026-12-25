class_name LoopDriver
extends Driver
## Follows a closed path, for practice targets, the FPS test and automated tests.
## It does not fight. The driving itself is done by Pilot.

const LOOK_AHEAD := 11.0

var path: PackedVector3Array
var pilot := Pilot.new()
var fire: bool = false
var use_ability: bool = false
var _index: int = 0


func _init(points: PackedVector3Array, start_index: int = 0, routes: RouteMap = null) -> void:
	path = points
	pilot.routes = routes
	_index = start_index


func drive(car: Car, input: DriverInput, delta: float) -> void:
	var here := car.global_position
	here.y = 0.0
	for i in path.size():
		if here.distance_to(path[_index]) >= LOOK_AHEAD:
			break
		_index = (_index + 1) % path.size()
	pilot.drive_to(car, input, path[_index], delta)
	input.fire = fire
	input.ability = use_ability
