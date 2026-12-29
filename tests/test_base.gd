class_name TestBase
extends Node
## Helpers shared by the automated tests. Every suite in tests/suites/ builds on this and has a run() method.

## A flat private floor far away from the docks, for tests that need room.
const FLOOR := Vector3(3000.0, 0.0, 0.0)

var _passed: int = 0
var _failed: int = 0
var _world: Node3D
var _arena: Arena
var _map: String = ""


## Runs the suites one after another in the same world and closes the program.
func run_suites(map: String, suites: Array, seed_value: int, with_floor := false) -> void:
	_map = map
	Save.is_temporary = true
	Save.write("name", "KOKORO")
	NewsScreen.mark_seen()
	Controls.register()
	await _build_world()
	if with_floor:
		_add_floor()
	for script: Script in suites:
		var suite: TestBase = script.new()
		suite._map = _map
		suite._world = _world
		suite._arena = _arena
		add_child(suite)
		print("\n== %s" % script.resource_path.get_file())
		# The same random throws on every computer, whatever ran before.
		seed(seed_value)
		await suite.run()
		_passed += suite._passed
		_failed += suite._failed
		suite.queue_free()
	print("\n%d passed, %d failed" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func run() -> void:
	pass


func _read_map() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(_map))


func _check(name: String, ok: bool, detail := "") -> void:
	if ok:
		_passed += 1
	else:
		_failed += 1
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail])


## Distance from a list of points to the nearest solid prop, in metres.
func _closest(points: Array, placed: Array) -> float:
	var props: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/props.json"))
	var best := INF
	for prop: Array in placed:
		var turn := Transform3D(Basis(Vector3.UP, deg_to_rad(prop[4])), Vector3(prop[1], 0.0, prop[3])).affine_inverse()
		var info: Dictionary = props[prop[0]]
		if info.has("round"):
			for point: Array in points:
				best = minf(best, maxf(Vector2(point[0] - prop[1], point[1] - prop[3]).length() - info["round"][0][0], 0.0))
		for box: Array in info.get("box", []):
			if box[1] - box[4] * 0.5 > 3.0:
				continue
			for point: Array in points:
				var local := turn * Vector3(point[0], 0.0, point[1]) - Vector3(box[0], 0.0, box[2])
				var gap := Vector2(maxf(absf(local.x) - box[3] * 0.5, 0.0), maxf(absf(local.z) - box[5] * 0.5, 0.0))
				best = minf(best, gap.length())
	return best


class Script_ extends Driver:
	var throttle := 0.0
	var steer := 0.0
	var drift := false
	var brake := false
	var turbo := false
	var unstick := false
	var fire := false
	var ability := false
	var fire_slot := false
	var next_item := false
	var aim := Vector3.INF

	func drive(_car: Car, input: DriverInput, _delta: float) -> void:
		input.throttle = throttle
		input.steer = steer
		input.drift = drift
		input.brake = brake
		input.turbo = turbo
		input.unstick = unstick
		input.fire = fire
		input.ability = ability
		input.fire_slot = fire_slot
		input.next_item = next_item
		input.aiming = aim != Vector3.INF
		input.aim_point = aim


func _build_world() -> void:
	_world = Node3D.new()
	get_tree().root.add_child(_world)
	_arena = Arena.new()
	_world.add_child(_arena)
	_arena.load_map(_map)
	await get_tree().physics_frame


func _make_car(at: Transform3D, driver: Driver, id := "ember") -> Car:
	var car := Car.new()
	car.data = load("res://data/cars/%s.tres" % id)
	car.driver = driver
	_world.add_child(car)
	car.place(at)
	return car


func _wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await get_tree().physics_frame


## A slow driver follows every marked route between the containers.
class LaneDriver extends Driver:
	var path: PackedVector3Array
	var index := 0
	var passed := 0

	func drive(car: Car, input: DriverInput, _delta: float) -> void:
		var local := car.global_transform.affine_inverse() * path[index]
		if Vector2(local.x, local.z).length() < 3.8:
			index = (index + 1) % path.size()
			passed += 1
			local = car.global_transform.affine_inverse() * path[index]
		input.steer = clampf(atan2(local.x, -local.z) * 2.5, -1.0, 1.0)
		input.throttle = 0.7 if car.speed_kmh() < 28.0 else 0.0


## Of a closed path, in metres.
func _length(path: Array) -> float:
	var total := 0.0
	for i in path.size():
		total += path[i].distance_to(path[(i + 1) % path.size()])
	return total


func _test_lanes() -> void:
	var map: Dictionary = _read_map()
	var blocked := PackedStringArray()
	var crashes := 0
	for lane: String in map["lanes"]:
		var driver := LaneDriver.new()
		for point: Array in map["lanes"][lane]:
			driver.path.append(Vector3(point[0], 0.0, point[1]))
		var start := Transform3D(Basis.IDENTITY, driver.path[0] + Vector3.UP * 0.3).looking_at(driver.path[1] + Vector3.UP * 0.3)
		var car := _make_car(start, driver)
		var hits: Array[float] = []
		car.hit.connect(func(strength: float, _surface: String) -> void: hits.append(strength))
		await _wait(_length(driver.path) * 2.0 / 6.8 + 4.0)
		if driver.passed < driver.path.size() * 2:
			blocked.append("%s passed %d at %s" % [lane, driver.passed, car.global_position.round()])
		crashes += hits.size()
		car.free()
	_check("a car can drive through every container lane", blocked.is_empty(), ", ".join(blocked) if blocked else "%d crashes" % crashes)


func _test_traffic() -> void:
	var list: Array[Car] = []
	var path := _arena.loop_path
	for i in 8:
		var at := int(i / 8.0 * path.size())
		var ahead := path[(at + 1) % path.size()] - path[at]
		list.append(_make_car(Transform3D(Basis.looking_at(ahead.normalized()), path[at] + Vector3.UP * 0.4), LoopDriver.new(path, at, _arena.routes)))
	var still := PackedFloat32Array()
	still.resize(8)
	var worst := 0.0
	var traveled := PackedFloat32Array()
	traveled.resize(8)
	for i in 60 * 40:
		await get_tree().physics_frame
		for c in 8:
			traveled[c] += list[c].linear_velocity.length() / 60.0
			still[c] = still[c] + 1.0 / 60.0 if list[c].linear_velocity.length() < 1.0 else 0.0
			worst = maxf(worst, still[c])
	var least := INF
	for c in 8:
		least = minf(least, traveled[c])
	_check("8 cars drive 40 seconds without getting stuck", worst < 5.0 and least > 300.0, "longest stop %.1f s, shortest trip %.0f m" % [worst, least])
	for car in list:
		car.free()


func _add_floor() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1200.0, 2.0, 1200.0)
	shape.shape = box
	ground.add_child(shape)
	_world.add_child(ground)
	ground.global_position = FLOOR + Vector3.DOWN
