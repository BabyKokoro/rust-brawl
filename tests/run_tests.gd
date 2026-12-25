extends Node
## Runs every automated test without a screen.
## Usage: godot --headless --path . --fixed-fps 60 res://tests/run_tests.tscn

const EMBER := "res://data/cars/ember.tres"
const MAP := "res://data/maps/test_arena.json"

var _passed: int = 0
var _failed: int = 0
var _world: Node3D
var _arena: Arena


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Controls.register()
	_test_data()
	_test_turbo()
	_test_fps_math()
	await _build_world()
	await _test_rest()
	await _test_speed()
	await _test_steering()
	await _test_drift()
	await _test_ramp()
	await _test_flip()
	await _test_recovery()
	await _test_lanes()
	await _test_wall()
	await _test_hit_surfaces()
	await _test_traffic()
	print("\n%d passed, %d failed" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _check(name: String, ok: bool, detail := "") -> void:
	if ok:
		_passed += 1
	else:
		_failed += 1
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail])


func _test_data() -> void:
	var data: CarData = load(EMBER)
	_check("car data is valid", data.validate().is_empty(), ", ".join(data.validate()))
	_check("EMBER matches the design", data.max_hp == 100 and is_equal_approx(data.top_speed, 110.0) and is_equal_approx(data.turbo_speed, 145.0))
	var broken: CarData = data.duplicate()
	broken.turbo_speed = 50.0
	_check("bad car data is reported", broken.validate().size() == 1)
	var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MAP))
	var props: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/props.json"))
	var unknown := 0
	var outside := 0
	for prop: Array in map["props"]:
		unknown += 0 if props.has(prop[0]) else 1
		outside += 1 if maxf(absf(prop[1]), absf(prop[3])) > map["half_size"] else 0
	_check("arena uses known props inside the map", unknown == 0 and outside == 0, "%d props" % map["props"].size())
	_check("arena has at least 8 spawns", map["spawns"].size() >= 8)
	var spawn_gap := _closest(map["spawns"], map["props"])
	_check("spawns are clear of obstacles", spawn_gap > 3.0, "%.1f m" % spawn_gap)
	var road_gap := _closest(map["loop_path"], map["props"])
	_check("test road is clear of obstacles", road_gap > 3.0, "%.1f m" % road_gap)
	var sounds: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/impact_sounds.json"))
	var missing := PackedStringArray()
	for surface: String in sounds:
		for file: String in sounds[surface]:
			if not ResourceLoader.exists("res://assets/audio/" + file):
				missing.append(file)
	for kind: String in props:
		if not sounds.has(props[kind]["surface"]):
			missing.append(kind)
	_check("every surface has a sound", missing.is_empty() and sounds.has("car"), ", ".join(missing))
	var levels: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/graphics.json"))
	_check("three graphics levels", levels.has_all(["low", "medium", "high"]))


## Distance from a list of points to the nearest solid prop, in metres.
func _closest(points: Array, placed: Array) -> float:
	var props: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/props.json"))
	var best := INF
	for prop: Array in placed:
		var turn := Transform3D(Basis(Vector3.UP, deg_to_rad(prop[4])), Vector3(prop[1], 0.0, prop[3])).affine_inverse()
		for box: Array in props[prop[0]].get("box", []):
			for point: Array in points:
				var local := turn * Vector3(point[0], 0.0, point[1]) - Vector3(box[0], 0.0, box[2])
				var gap := Vector2(maxf(absf(local.x) - box[3] * 0.5, 0.0), maxf(absf(local.z) - box[5] * 0.5, 0.0))
				best = minf(best, gap.length())
	return best


func _test_turbo() -> void:
	var data: CarData = load(EMBER)
	var turbo := Turbo.new()
	var time := 0.0
	while turbo.charge > 0.0 and time < 10.0:
		turbo.update(data, true, false, 0.01)
		time += 0.01
	_check("turbo lasts 3 seconds", absf(time - 3.0) < 0.05, "%.2f s" % time)
	turbo.update(data, true, false, 0.01)
	_check("empty turbo switches off", not turbo.active)
	var normal := _refill_time(data, false)
	var drifting := _refill_time(data, true)
	_check("turbo refills in 8 seconds", absf(normal - 8.0) < 0.1, "%.2f s" % normal)
	_check("drifting refills twice as fast", absf(drifting - 4.0) < 0.1, "%.2f s" % drifting)


func _refill_time(data: CarData, drifting: bool) -> float:
	var turbo := Turbo.new()
	turbo.charge = 0.0
	var time := 0.0
	while turbo.charge < 1.0 and time < 20.0:
		turbo.update(data, false, drifting, 0.01)
		time += 0.01
	return time


func _test_fps_math() -> void:
	var frames := PackedFloat32Array()
	for i in 99:
		frames.append(0.02)
	frames.append(0.1)
	var stats := FpsTest.measure(frames)
	_check("FPS average and slowest frames", absf(stats.x - 48.08) < 0.1 and absf(stats.y - 10.0) < 0.1, "%.1f / %.1f" % [stats.x, stats.y])


class Script_ extends Driver:
	var throttle := 0.0
	var steer := 0.0
	var drift := false
	var turbo := false
	var unstick := false

	func drive(_car: Car, input: DriverInput, _delta: float) -> void:
		input.throttle = throttle
		input.steer = steer
		input.drift = drift
		input.turbo = turbo
		input.unstick = unstick


func _build_world() -> void:
	_world = Node3D.new()
	get_tree().root.add_child(_world)
	_arena = Arena.new()
	_world.add_child(_arena)
	_arena.load_map(MAP)
	await get_tree().physics_frame


func _make_car(at: Transform3D, driver: Driver) -> Car:
	var car := Car.new()
	car.data = load(EMBER)
	car.driver = driver
	_world.add_child(car)
	car.place(at)
	return car


func _wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await get_tree().physics_frame


func _test_rest() -> void:
	var car := _make_car(_arena.spawns[0], Script_.new())
	await _wait(2.0)
	_check("car rests on four wheels", car.grounded_wheels == 4 and absf(car.global_position.y) < 0.08 and car.linear_velocity.length() < 0.1,
		"height %.3f, speed %.3f" % [car.global_position.y, car.linear_velocity.length()])
	car.free()


func _test_speed() -> void:
	# A flat private runway far from the arena, long enough for top speed.
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4000.0, 2.0, 4000.0)
	shape.shape = box
	ground.add_child(shape)
	_world.add_child(ground)
	ground.global_position = Vector3(5000.0, -1.0, 0.0)
	var driver := Script_.new()
	driver.throttle = 1.0
	var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(5000.0, 0.2, 1500.0)), driver)
	var to_100 := 0.0
	for i in 720:
		await get_tree().physics_frame
		if to_100 == 0.0 and car.speed_kmh() >= 100.0:
			to_100 = i / 60.0
	_check("top speed is 110 km/h", absf(car.speed_kmh() - 110.0) < 4.0, "%.1f km/h, 100 km/h after %.1f s" % [car.speed_kmh(), to_100])
	driver.turbo = true
	var fastest := 0.0
	for i in 200:
		await get_tree().physics_frame
		fastest = maxf(fastest, car.speed_kmh())
	_check("turbo reaches 145 km/h", fastest > 138.0 and fastest < 149.0, "%.1f km/h" % fastest)
	driver.turbo = false
	driver.throttle = -1.0
	var start := car.global_position
	while car.speed_kmh() > 1.0:
		await get_tree().physics_frame
	_check("brakes stop the car", start.distance_to(car.global_position) < 45.0, "%.0f m" % start.distance_to(car.global_position))
	await _wait(3.0)
	_check("reverse is limited to 40 km/h", car.speed_kmh() < -30.0 and car.speed_kmh() > -44.0, "%.1f km/h" % car.speed_kmh())
	car.free()


func _test_steering() -> void:
	var driver := Script_.new()
	driver.throttle = 1.0
	var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(5000.0, 0.2, 0.0)), driver)
	await _wait(2.0)
	driver.steer = 1.0
	var before := car.global_transform.basis.z
	await _wait(0.6)
	var turned := rad_to_deg(before.signed_angle_to(car.global_transform.basis.z, Vector3.UP))
	_check("steering right turns right", turned < -25.0, "%.0f degrees" % turned)
	_check("car stays upright in turns", car.global_transform.basis.y.y > 0.95)
	car.free()


func _slide_angle(drift: bool) -> float:
	var driver := Script_.new()
	driver.throttle = 1.0
	var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(5000.0, 0.2, 0.0)), driver)
	await _wait(3.0)
	driver.steer = 1.0
	driver.drift = drift
	await _wait(0.8)
	var velocity := car.linear_velocity
	velocity.y = 0.0
	var angle := rad_to_deg((-car.global_transform.basis.z).angle_to(velocity))
	car.free()
	return angle


func _test_drift() -> void:
	var grip := await _slide_angle(false)
	var slide := await _slide_angle(true)
	_check("drift slides more than normal driving", slide > grip + 10.0, "%.0f against %.0f degrees" % [slide, grip])


func _test_ramp() -> void:
	var driver := Script_.new()
	driver.throttle = 1.0
	var car := _make_car(_arena.spawns[0], driver)
	var highest := 0.0
	var airborne := 0
	for i in 240:
		await get_tree().physics_frame
		highest = maxf(highest, car.global_position.y)
		airborne += 1 if car.grounded_wheels == 0 else 0
	_check("ramp launches the car", highest > 2.2 and airborne > 8, "%.1f m high, %.2f s in the air" % [highest, airborne / 60.0])
	_check("car lands on its wheels", car.global_transform.basis.y.y > 0.8)
	car.free()


func _test_flip() -> void:
	var car := _make_car(Transform3D(Basis(Vector3.BACK, PI), Vector3(0.0, 2.0, 45.0)), Script_.new())
	await _wait(5.0)
	_check("flipped car recovers", car.global_transform.basis.y.y > 0.95 and car.grounded_wheels == 4)
	car.free()


## A stuck car is helped where it is. It must never travel back to its spawn.
func _test_recovery() -> void:
	var driver := Script_.new()
	driver.throttle = 1.0
	var start := Transform3D(Basis.IDENTITY, Vector3(5200.0, 0.2, 0.0))
	var car := _make_car(start, driver)
	await _wait(3.0)
	driver.unstick = true
	var before := car.linear_velocity.length()
	await _wait(1.5)
	_check("unstick does nothing at speed", car.linear_velocity.length() > before, "%.0f km/h" % car.speed_kmh())
	car.global_position.y = -20.0
	var fell_at := car.global_position
	await _wait(0.2)
	fell_at.y = car.global_position.y
	_check("fallen car returns near where it fell", car.global_position.y > -1.0 and car.global_position.distance_to(fell_at) < 25.0 and car.global_position.distance_to(start.origin) > 40.0,
		"%.0f m from the fall, %.0f m from the spawn" % [car.global_position.distance_to(fell_at), car.global_position.distance_to(start.origin)])
	car.free()

	# Wedged at an angle inside a pile of crates.
	_arena._add_props("crate", [Transform3D(Basis.IDENTITY, Vector3(5300.0, 0.0, -1.0)), Transform3D(Basis.IDENTITY, Vector3(5301.6, 0.0, 0.6)), Transform3D(Basis.IDENTITY, Vector3(5298.4, 0.0, 0.6))])
	driver = Script_.new()
	car = _make_car(Transform3D(Basis.IDENTITY, Vector3(5300.0, 0.2, 30.0)), driver)
	await _wait(0.5)
	car.global_transform = Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(5300.0, 0.7, 1.5))
	await _wait(1.0)
	var stuck_at := car.global_position
	driver.unstick = true
	await _wait(0.5)
	_check("unstick needs a full hold", car.recovery.progress > 0.3 and car.recovery.cooldown == 0.0)
	await _wait(0.8)
	var moved := car.global_position.distance_to(stuck_at)
	_check("unstick frees the car nearby", car.recovery.cooldown > 0.0 and moved < 8.0 and car.global_transform.basis.y.y > 0.98, "moved %.1f m" % moved)
	driver.unstick = false
	await _wait(0.2)
	driver.unstick = true
	await _wait(1.5)
	_check("unstick has a cooldown", car.recovery.progress == 0.0 and car.recovery.cooldown > 0.0, "%.1f s left" % car.recovery.cooldown)
	car.free()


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


func _test_lanes() -> void:
	var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MAP))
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
		await _wait(30.0)
		if driver.passed < driver.path.size() * 2:
			blocked.append("%s passed %d at %s" % [lane, driver.passed, car.global_position.round()])
		crashes += hits.size()
		car.free()
	_check("a car can drive through every container lane", blocked.is_empty(), ", ".join(blocked) if blocked else "%d crashes" % crashes)


func _test_wall() -> void:
	var driver := Script_.new()
	driver.throttle = 1.0
	driver.turbo = true
	var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(5.0, 0.3, 40.0)).looking_at(Vector3(60.0, 0.3, 40.0)), driver)
	await _wait(5.0)
	_check("car cannot leave the arena", absf(car.global_position.x) < 61.0 and car.global_position.y > -0.5, str(car.global_position.round()))
	car.free()


## Rams one prop of each surface, far from the arena, and listens to the hit signal.
func _test_hit_surfaces() -> void:
	var wrong := PackedStringArray()
	var kinds := {"container0": "metal", "barrier": "concrete", "crate": "wood", "barrel": "barrel", "tyre": "rubber"}
	var place := 0.0
	for kind: String in kinds:
		place += 40.0
		# Four high, because a car drives over a single tyre.
		var pile := []
		for level in 4:
			pile.append(Transform3D(Basis.IDENTITY, Vector3(4000.0 + place, level * 0.27, 200.0)))
		_arena._add_props(kind, pile)
		var driver := Script_.new()
		driver.throttle = 1.0
		var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(4000.0 + place, 0.2, 230.0)), driver)
		var heard := PackedStringArray()
		car.hit.connect(func(_strength: float, surface: String) -> void: heard.append(surface))
		await _wait(3.0)
		if heard.is_empty() or heard[0] != kinds[kind]:
			wrong.append("%s heard %s" % [kind, heard])
		car.free()
	_check("a crash reports the right surface", wrong.is_empty(), "; ".join(wrong))


func _test_traffic() -> void:
	var list: Array[Car] = []
	var path := _arena.loop_path
	for i in 8:
		var at := int(i / 8.0 * path.size())
		var ahead := path[(at + 1) % path.size()] - path[at]
		list.append(_make_car(Transform3D(Basis.looking_at(ahead.normalized()), path[at] + Vector3.UP * 0.4), LoopDriver.new(path, at)))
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
