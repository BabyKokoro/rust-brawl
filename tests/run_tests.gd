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
	seed(20261225)  # the same random throws on every computer
	_run.call_deferred()


func _run() -> void:
	Controls.register()
	_test_data()
	_test_turbo()
	_test_fps_math()
	_test_combat_math()
	await _build_world()
	await _test_rest()
	await _test_speed()
	await _test_steering()
	await _test_drift()
	await _test_brakes()
	await _test_crosshair()
	await _test_ramp()
	await _test_flip()
	await _test_recovery()
	await _test_lanes()
	await _test_wall()
	await _test_hit_surfaces()
	await _test_gun()
	await _test_gun_limits()
	await _test_ram()
	await _test_car_shadow()
	await _test_exhausts()
	await _test_wreck()
	await _test_loose_props()
	await _test_abilities()
	await _test_lamp()
	await _test_pilot_feelers()
	await _test_pilot()
	await _test_traffic()
	await _test_game()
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
	var brake := false
	var turbo := false
	var unstick := false
	var fire := false
	var ability := false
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
		input.aiming = aim != Vector3.INF
		input.aim_point = aim


func _build_world() -> void:
	_world = Node3D.new()
	get_tree().root.add_child(_world)
	_arena = Arena.new()
	_world.add_child(_arena)
	_arena.load_map(MAP)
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


## The brake always wins over the gas.
func _test_brakes() -> void:
	var driver := Script_.new()
	driver.throttle = 1.0
	var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(6000.0, 0.2, 0.0)), driver)
	await _wait(3.0)
	var start := car.speed_kmh()
	driver.drift = true
	var fastest := 0.0
	var time := 0.0
	while car.speed_kmh() > 1.0 and time < 8.0:
		await get_tree().physics_frame
		time += 1.0 / 60.0
		fastest = maxf(fastest, car.speed_kmh())
	_check("handbrake and gas together stop the car", time < 3.0 and fastest <= start + 0.5, "%.0f km/h to 0 in %.1f s" % [start, time])
	await _wait(2.0)
	_check("the car stays while the handbrake is held", absf(car.speed_kmh()) < 1.0 and not car.recovery.needs_help(), "%.1f km/h" % car.speed_kmh())
	driver.drift = false
	await _wait(2.0)
	_check("the car drives off after the handbrake", car.speed_kmh() > 40.0, "%.0f km/h" % car.speed_kmh())
	driver.throttle = 0.0
	driver.brake = true
	await _wait(3.0)
	_check("brake and gas together hold the car", absf(car.speed_kmh()) < 1.0, "%.1f km/h" % car.speed_kmh())
	driver.brake = false
	driver.throttle = 1.0
	await _wait(3.5)
	start = car.linear_velocity.length()
	driver.drift = true
	driver.steer = 1.0
	fastest = 0.0
	for i in 90:
		await get_tree().physics_frame
		fastest = maxf(fastest, car.linear_velocity.length())
	var end := car.linear_velocity.length()
	_check("gas in a drift keeps speed but adds none", fastest <= start + 0.2 and end > start * 0.45, "%.0f to %.0f km/h in 1.5 s" % [start * 3.6, end * 3.6])
	car.free()


## The crosshair must sit exactly on the mouse, also beside a car that could hide the view.
func _test_crosshair() -> void:
	var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(6100.0, 0.2, 0.0)), Script_.new())
	var target := _make_car(Transform3D(Basis.IDENTITY, Vector3(6101.0, 0.2, -14.0)), Script_.new())
	var camera := Camera3D.new()
	add_child(camera)
	camera.look_at_from_position(Vector3(6100.0, 4.2, 9.0), Vector3(6100.0, 1.2, -10.0))
	camera.make_current()
	await _wait(0.3)
	var size := get_viewport().get_visible_rect().size
	var worst := 0.0
	var left := INF
	var right := -INF
	var last := -INF
	var smooth := true
	for step in 401:
		var mouse := Vector2(size.x * step / 400.0, size.y * 0.5)
		var spot := AimView.mouse_spot(car, car.global_transform, camera, mouse)
		left = minf(left, spot.x)
		right = maxf(right, spot.x)
		smooth = smooth and spot.x >= last and (last == -INF or spot.x - last <= size.x / 400.0 + 0.01)
		last = spot.x
		if spot.x > left + 0.5 and mouse.x <= spot.x + 0.01:
			worst = maxf(worst, mouse.distance_to(spot))
	_check("the crosshair sits on the mouse", worst < 0.01, "%.3f pixels" % worst)
	_check("the crosshair stops at both sides without jumps", smooth and left > size.x * 0.05 and right < size.x * 0.95 and absf(left + right - size.x) < 4.0, "%.0f to %.0f of %.0f pixels" % [left, right, size.x])
	car.free()
	target.free()
	camera.free()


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

	# Wedged at an angle between concrete barriers.
	_arena._add_props("barrier", [Transform3D(Basis.IDENTITY, Vector3(5300.0, 0.0, -1.0)), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(5302.0, 0.0, 0.6)), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(5298.0, 0.0, 0.6))])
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
		car.bumped.connect(func(_speed: float, surface: String) -> void: heard.append(surface))
		await _wait(3.0)
		if heard.is_empty() or heard[0] != kinds[kind]:
			wrong.append("%s heard %s" % [kind, heard])
		car.free()
	_check("a crash reports the right surface", wrong.is_empty(), "; ".join(wrong))


func _test_combat_math() -> void:
	var gun: WeaponData = load("res://data/weapons/machine_gun.tres")
	_check("weapon data is valid", gun.validate().is_empty(), ", ".join(gun.validate()))
	_check("Machine Gun matches the design", is_equal_approx(gun.damage * gun.fire_rate, 10.0) and is_equal_approx(gun.max_range, 60.0) and is_equal_approx(gun.aim_limit, 30.0))
	var data: CarData = load(EMBER).duplicate()
	data.armor = 0.15
	var health := CarHealth.new(data)
	_check("armor cuts 20 damage to 17", is_equal_approx(health.take(20.0, null), 17.0) and is_equal_approx(health.hp, 83.0))
	_check("ram damage follows the formula", is_equal_approx(CarHealth.ram_damage(100.0, 1.0, 1.4), 21.0) and CarHealth.ram_damage(35.0, 1.0, 1.0) == 0.0 and is_equal_approx(CarHealth.ram_damage(400.0, 1.0, 1.0), 30.0))
	health.reset(2.0)
	_check("a returning car is protected", health.take(50.0, null) == 0.0)
	health.update(2.1)
	health.take(500.0, null)
	_check("a car without HP is destroyed once", not health.alive and health.hp == 0.0 and health.take(5.0, null) == 0.0)
	var sounds: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/combat_sounds.json"))
	var missing := PackedStringArray()
	for name: String in sounds:
		for file: String in sounds[name]["files"]:
			if not ResourceLoader.exists("res://assets/audio/" + file):
				missing.append(file)
	_check("every combat sound exists", missing.is_empty(), ", ".join(missing))
	var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MAP))
	var spots := []
	for target: Dictionary in Rules.read("practice")["targets"]:
		spots.append(target["at"])
	_check("practice targets stand in free places", _closest(spots, map["props"]) > 1.6, "%.1f m" % _closest(spots, map["props"]))


func _test_gun() -> void:
	var shooter_driver := Script_.new()
	var shooter := _make_car(Transform3D(Basis.IDENTITY, Vector3(5500.0, 0.2, 0.0)), shooter_driver)
	var target := _make_car(Transform3D(Basis.IDENTITY, Vector3(5500.0, 0.2, -25.0)), Script_.new())
	await _wait(0.5)
	shooter_driver.fire = true
	await _wait(2.0)
	var dealt := 100.0 - target.health.hp
	_check("the gun hits a car ahead for 10 damage per second", absf(dealt - 20.0) <= 3.0, "%.0f damage in 2 s" % dealt)
	await _wait(2.1)
	_check("the gun overheats after 4 seconds", shooter.gun.cooling, "heat %.2f" % shooter.gun.heat)
	await _wait(1.6)
	var still := shooter.gun.cooling
	await _wait(0.5)
	shooter_driver.fire = false
	await _wait(0.1)
	_check("the gun is ready again after 2 seconds", still and not shooter.gun.cooling)
	var hp := target.health.hp
	_arena._add_props("container0", [Transform3D(Basis.IDENTITY, Vector3(5500.0, 0.0, -12.0))])
	await _wait(0.2)
	shooter_driver.fire = true
	await _wait(1.0)
	_check("walls stop bullets", is_equal_approx(target.health.hp, hp))
	shooter.free()
	target.free()


func _test_gun_limits() -> void:
	var driver := Script_.new()
	var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(5600.0, 0.2, 0.0)), driver)
	var behind := _make_car(Transform3D(Basis.IDENTITY, Vector3(5600.0, 0.2, 20.0)), Script_.new())
	driver.aim = Vector3(5700.0, 1.0, 0.0)
	driver.fire = true
	await _wait(1.0)
	_check("the gun stops at 30 degrees plus the close range extra", absf(rad_to_deg(car.gun.yaw) + 36.0) < 0.5, "%.1f degrees" % rad_to_deg(car.gun.yaw))
	driver.aim = Vector3(5600.0, 1.0, 20.0)
	await _wait(1.0)
	_check("a car behind cannot be shot", is_equal_approx(behind.health.hp, 100.0))
	behind.global_position = Vector3(5604.0, 0.1, -20.0)
	driver.aim = Vector3.INF
	await _wait(1.0)
	_check("the gun never turns to a target by itself", absf(car.gun.yaw) < 0.01 and is_equal_approx(behind.health.hp, 100.0), "%.1f degrees" % rad_to_deg(car.gun.yaw))
	driver.aim = Vector3(5604.0, 1.0, -20.0)
	await _wait(1.0)
	_check("aiming at a car hits it", behind.health.hp < 95.0, "%.0f HP left" % behind.health.hp)
	_check("the button to get unstuck is locked under attack", behind.recovery.is_locked() and not car.recovery.is_locked())
	driver.fire = false
	await _wait(3.2)
	_check("the lock ends after 3 seconds", not behind.recovery.is_locked())
	car.free()
	behind.free()


func _test_ram() -> void:
	var driver := Script_.new()
	driver.throttle = 1.0
	var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(5700.0, 0.2, 60.0)), driver)
	var parked := _make_car(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(5700.0, 0.2, 0.0)), Script_.new())
	var fastest := 0.0
	for i in 300:
		await get_tree().physics_frame
		fastest = maxf(fastest, car.speed_kmh())
		if parked.health.hp < 100.0:
			break
	driver.throttle = 0.0
	await _wait(1.0)
	var lost := 100.0 - parked.health.hp
	var expected := CarHealth.ram_damage(fastest, 1.0, 1.0)
	_check("ramming damages the parked car", lost > expected * 0.75 and lost < expected * 1.3, "%.1f damage at %.0f km/h, formula %.1f" % [lost, fastest, expected])
	_check("the parked car deals no damage back", car.health.hp > 98.0, "%.1f HP" % car.health.hp)
	car.free()
	parked.free()


## Real shadows are gone, so every car needs its painted patch at every graphics level.
func _test_car_shadow() -> void:
	var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(5750.0, 0.2, 0.0)), Script_.new())
	var visual := CarVisual.new(car)
	add_child(visual)
	var missing := PackedStringArray()
	for level: String in ["low", "medium", "high"]:
		Graphics.apply(level)
		await _wait(0.1)
		if not visual._blob.visible:
			missing.append(level)
	_check("every car has a shadow at every graphics level", missing.is_empty(), ", ".join(missing))
	Graphics.apply("medium")
	visual.free()
	car.free()


## The turbo flames must come out of the pipes at the back of the car, and only while it is used.
func _test_exhausts() -> void:
	var wrong := PackedStringArray()
	for id: String in ["ember", "ironhorn", "stinger"]:
		var driver := Script_.new()
		driver.throttle = 1.0
		var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(5780.0, 0.2, 0.0)), driver, id)
		var visual := CarVisual.new(car)
		add_child(visual)
		await _wait(0.5)
		var early := visual._flames.any(func(flame: TurboFlame) -> bool: return flame.visible)
		driver.turbo = true
		await _wait(0.5)
		var lit := visual._flames.all(func(flame: TurboFlame) -> bool: return flame.visible)
		var pipe: AABB = (visual._exhaust.find_child("body*") as MeshInstance3D).get_aabb().grow(0.05)
		for i in car.data.exhaust_tips.size():
			if not pipe.has_point(car.data.exhaust_tips[i]) or car.data.exhaust_aims[i].z < 0.7:
				wrong.append("%s pipe %d" % [id, i])
		if early or not lit:
			wrong.append("%s flames %s %s" % [id, early, lit])
		visual.free()
		car.free()
	_check("turbo flames come out of the exhaust pipes", wrong.is_empty(), ", ".join(wrong))


func _test_wreck() -> void:
	var driver := Script_.new()
	driver.throttle = 1.0
	var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(5800.0, 0.2, 0.0)), driver)
	await _wait(0.5)
	car.health.take(1000.0, null)
	await _wait(2.5)
	var speed := car.linear_velocity.length()
	_check("a wreck cannot drive or shoot", not car.health.alive and speed < 3.0 and not car.gun.firing, "%.1f m/s" % speed)
	car.revive(Transform3D(Basis.IDENTITY, Vector3(5800.0, 0.2, 50.0)))
	await _wait(1.0)
	_check("a destroyed car comes back whole", car.health.alive and car.health.hp == 100.0 and car.speed_kmh() > 15.0 and car.global_transform.basis.y.y > 0.95)
	car.free()


func _test_loose_props() -> void:
	var places := []
	for i in 6:
		places.append(Transform3D(Basis.IDENTITY, Vector3(5900.0 + (i % 3) * 0.7 - 0.7, 0.0, -(i / 3) * 0.7)))
	_arena._add_props("barrel", places)
	var group: LooseProps = _arena._loose[-1]
	await _wait(1.0)
	var calm := 0.0
	for body in group._bodies:
		calm = maxf(calm, body.linear_velocity.length())
	_check("untouched props stand still", calm < 0.05, "%.3f m/s" % calm)
	var driver := Script_.new()
	driver.throttle = 1.0
	var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(5900.0, 0.2, 40.0)), driver)
	var before := 0.0
	while car.global_position.z > 4.0:
		await get_tree().physics_frame
		before = car.speed_kmh()
	await _wait(1.0)
	var moved := 0
	for i in 6:
		moved += 1 if group._bodies[i].global_position.distance_to(places[i].origin) > 2.0 else 0
	_check("a car knocks barrels away", moved >= 5, "%d of 6 moved" % moved)
	_check("barrels barely slow the car", car.speed_kmh() > before * 0.8, "%.0f then %.0f km/h" % [before, car.speed_kmh()])
	car.free()
	_arena._loose.erase(group)
	group.free()


func _test_abilities() -> void:
	for id: String in ["ironhorn", "stinger"]:
		var data: CarData = load("res://data/cars/%s.tres" % id)
		_check("%s data is valid" % id, data.validate().is_empty() and data.weapon.validate().is_empty(), ", ".join(data.validate() + data.weapon.validate()))

	# EMBER: 36 damage in three seconds, without heat.
	var driver := Script_.new()
	var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(6300.0, 0.2, 0.0)), driver)
	var target := _make_car(Transform3D(Basis.IDENTITY, Vector3(6300.0, 0.2, -20.0)), Script_.new())
	driver.aim = Vector3(6300.0, 1.0, -20.0)
	await _wait(0.5)
	driver.ability = true
	await _wait(0.2)
	_check("an ability needs a full meter", car.ability.state == Ability.State.CHARGING)
	driver.ability = false
	car.ability.charge = 1.0
	await _wait(0.1)
	driver.ability = true
	await _wait(0.3)
	_check("an ability warns before it starts", car.ability.state == Ability.State.WARNING and target.health.hp == 100.0)
	var near := _make_car(Transform3D(Basis.IDENTITY, Vector3(6304.5, 0.2, 1.0)), Script_.new())
	await _wait(0.4)
	var before := car.health.hp
	var hit := {"collider": car, "position": car.global_position}
	near.gun._strike(hit, near.global_position, Vector3.LEFT, 10.0)
	var guarded := before - car.health.hp
	await _wait(3.0)
	var dealt := 100.0 - target.health.hp
	_check("the whirlwind only cuts cars within 6 metres and stops half of the bullets", is_equal_approx(guarded, 5.0) and near.health.hp < 90.0 and near.health.hp > 80.0, "%.1f HP left nearby" % near.health.hp)
	near.free()
	_check("Bullet Storm deals at most 36 damage", dealt > 31.0 and dealt <= 36.5 and car.gun.heat == 0.0, "%.0f damage" % dealt)
	_check("the meter starts again after the ability", car.ability.state == Ability.State.CHARGING and car.ability.charge < 0.4, "%.2f" % car.ability.charge)
	car.free()
	target.free()

	# IRONHORN: 35 damage, a car thrown away and half damage from the front.
	driver = Script_.new()
	driver.throttle = 1.0
	car = _make_car(Transform3D(Basis.IDENTITY, Vector3(6400.0, 0.2, 0.0)), driver, "ironhorn")
	target = _make_car(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(6400.0, 0.2, -30.0)), Script_.new())
	var bystander := _make_car(Transform3D(Basis.IDENTITY, Vector3(6406.0, 0.2, -31.0)), Script_.new())
	await _wait(0.3)
	car.ability.charge = 1.0
	driver.ability = true
	await _wait(0.6)
	var own_hp := car.health.hp
	car.health.take(20.0, target)
	_check("Stampede halves damage from the front", absf(own_hp - car.health.hp - 8.5) < 0.1, "%.1f damage" % (own_hp - car.health.hp))
	var highest := 0.0
	for i in 100:
		await get_tree().physics_frame
		highest = maxf(highest, target.global_position.y)
	await _wait(0.5)
	_check("Stampede deals 35 damage", absf(target.health.hp - 65.0) < 0.5, "%.0f HP left" % target.health.hp)
	_check("Stampede throws the other car", highest > 1.0 and target.global_position.distance_to(Vector3(6400.0, 0.0, -30.0)) > 12.0, "%.1f m high, %.0f m away" % [highest, target.global_position.distance_to(Vector3(6400.0, 0.0, -30.0))])
	_check("the shock wave throws cars beside the crash", is_equal_approx(bystander.health.hp, 92.0) and bystander.global_position.distance_to(Vector3(6406.0, 0.0, -31.0)) > 4.0, "%.0f HP, %.0f m away" % [bystander.health.hp, bystander.global_position.distance_to(Vector3(6406.0, 0.0, -31.0))])
	bystander.free()
	_check("IRONHORN stays on its wheels", car.global_transform.basis.y.y > 0.9)
	car.free()
	target.free()

	# STINGER: turbo and weapons off for 2.5 seconds, and a cloud that poisons everyone else.
	driver = Script_.new()
	car = _make_car(Transform3D(Basis.IDENTITY, Vector3(6500.0, 0.2, 0.0)), driver, "stinger")
	var enemy := Script_.new()
	enemy.fire = true
	target = _make_car(Transform3D(Basis(Vector3.UP, 0.4), Vector3(6500.0, 0.2, -18.0)), enemy)
	bystander = _make_car(Transform3D(Basis.IDENTITY, Vector3(6503.8, 0.2, -18.0)), Script_.new())
	driver.aim = Vector3(6500.0, 1.0, -18.0)
	await _wait(0.5)
	car.ability.charge = 1.0
	driver.ability = true
	await _wait(0.6)
	_check("Venom Sting switches weapons off", target.health.hp > 93.0 and target.health.hp < 97.0 and target.shocked > 2.0 and not target.gun.firing, "%.0f HP, %.1f s" % [target.health.hp, target.shocked])
	_check("the cloud also poisons the car beside it", bystander.poison.time > 3.0 and bystander.shocked == 0.0)
	bystander.global_position.x += 40.0
	await _wait(2.6)
	_check("weapons work again after 2.5 seconds", target.shocked == 0.0 and target.gun.firing)
	await _wait(2.0)
	_check("leaving the cloud costs 12 HP in 4 seconds", absf(bystander.health.hp - 88.0) < 1.6 and bystander.poison.time == 0.0, "%.1f HP" % bystander.health.hp)
	await _wait(3.5)
	_check("staying in the cloud costs more", target.health.hp < 76.0 and target.health.hp > 70.0 and target.poison.time == 0.0, "%.1f HP" % target.health.hp)
	_check("the poison never hurts STINGER itself", car.poison.time == 0.0)
	bystander.free()
	target.place(Transform3D(Basis.IDENTITY, Vector3(6500.0, 0.2, -34.0)))
	target.health.reset()
	driver.aim = Vector3(6500.0, 1.0, -34.0)
	driver.ability = false
	car.ability.charge = 1.0
	await _wait(0.3)
	driver.ability = true
	await _wait(0.8)
	_check("Venom Sting does not reach beyond 25 metres", target.health.hp == 100.0)
	await _wait(4.0)
	target.health.reset()
	target.poison.clear()
	target.place(Transform3D(Basis.IDENTITY, Vector3(6500.0, 0.2, -10.0)))
	await _wait(0.1)
	_check("STINGER deals 25 percent more from behind", is_equal_approx(car.deal_damage(target, 8.0), 10.0))
	target.place(Transform3D(Basis(Vector3.UP, PI), Vector3(6500.0, 0.2, -10.0)))
	await _wait(0.1)
	_check("but not from the front", is_equal_approx(car.deal_damage(target, 8.0), 8.0))
	car.free()
	target.free()


func _test_lamp() -> void:
	_arena._add_props("lamp", [Transform3D(Basis.IDENTITY, Vector3(5950.0, 0.0, 0.0))])
	var group: LooseProps = _arena._loose[-1]
	var lamp := group._bodies[0]
	_check("a standing lamp is lit", group.is_lit(0))
	var driver := Script_.new()
	driver.throttle = 1.0
	var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(5950.0, 0.2, 3.6)), driver)
	await _wait(2.0)
	_check("a slow car stops at a street lamp", lamp.standing and car.global_position.z > 0.5, "%.1f m before it" % car.global_position.z)
	car.place(Transform3D(Basis.IDENTITY, Vector3(5950.0, 0.2, 40.0)))
	var before := 0.0
	while lamp.standing and car.global_position.z > -10.0:
		before = car.speed_kmh()
		await get_tree().physics_frame
	await _wait(0.1)
	var after := car.speed_kmh()
	await _wait(3.0)
	_check("a fast car knocks a street lamp down", not lamp.standing and lamp.global_transform.basis.y.y < 0.3 and lamp.global_position.y > -0.5, "tilt %.2f" % lamp.global_transform.basis.y.y)
	_check("the lamp barely slows the car", after > before * 0.8 and after < before, "%.0f then %.0f km/h" % [before, after])
	_check("the light goes out", not group.is_lit(0))
	car.free()
	_arena._loose.erase(group)
	group.free()


## Without a map a bot must still find its way around a wall in front of its nose.
func _test_pilot_feelers() -> void:
	_arena._add_props("container0", [Transform3D(Basis.IDENTITY, Vector3(6300.0, 0.0, 0.0)), Transform3D(Basis.IDENTITY, Vector3(6306.1, 0.0, 0.0))])
	var driver := LoopDriver.new(PackedVector3Array([Vector3(6303.0, 0.0, -30.0), Vector3(6303.0, 0.0, 60.0)]))
	var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(6303.0, 0.2, 3.8)), driver)
	var time := 0.0
	var backed := false
	while driver._index == 0 and time < 15.0:
		await get_tree().physics_frame
		time += 1.0 / 60.0
		backed = backed or car.speed_kmh() < -5.0
	_check("a blocked bot backs up and drives around", backed and time < 12.0, "%.1f s" % time)
	car.free()


## Bots start with their nose against every wall, and the road lies behind it.
func _test_pilot() -> void:
	var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MAP))
	var kinds: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/props.json"))
	var list: Array[Car] = []
	for prop: Array in map["props"]:
		var kind: String = prop[0]
		if prop[2] > 0.1 or not (kind.begins_with("container") or kind == "barrier"):
			continue
		# Sideways between the walls of a gate there is no room to turn at all.
		if Vector2(prop[1] + 42.85, prop[3] - 42.25).length() < 5.0 or Vector2(prop[1] + 17.0, prop[3] - 18.0).length() < 5.0:
			continue
		for side: float in [-1.0, 1.0]:
			var out := Basis(Vector3.UP, deg_to_rad(prop[4])) * Vector3(0.0, 0.0, side)
			var at: Vector3 = Vector3(prop[1], 0.0, prop[3]) + out * (kinds[kind]["box"][0][5] * 0.5 + 2.6)
			if maxf(absf(at.x), absf(at.z)) > 54.0 or not _arena.routes.is_free(at + out * 0.5):
				continue
			var best := 0
			var best_score := -INF
			for i in _arena.loop_path.size():
				var way := _arena.loop_path[i] - at
				var score := way.normalized().dot(-out) - way.length() * 0.004
				if score > best_score:
					best_score = score
					best = i
			var path := PackedVector3Array()
			for i in _arena.loop_path.size():
				path.append(_arena.loop_path[(best + i) % _arena.loop_path.size()])
			var car := _make_car(Transform3D(Basis.looking_at(-out), at + Vector3.UP * 0.3), LoopDriver.new(path, 0, _arena.routes))
			# These cars share the arena without touching each other.
			car.collision_layer = 0
			car.collision_mask = 5
			car.title = str(at.round())
			list.append(car)
	var arrived := {}
	var still := PackedFloat32Array()
	still.resize(list.size())
	var longest := 0.0
	for frame in 60 * 25:
		await get_tree().physics_frame
		for i in list.size():
			if arrived.has(i):
				continue
			still[i] = still[i] + 1.0 / 60.0 if list[i].linear_velocity.length() < 1.0 else 0.0
			longest = maxf(longest, still[i])
			if (list[i].driver as LoopDriver)._index != 0:
				arrived[i] = frame / 60.0
	for i in list.size():
		if not arrived.has(i):
			print("      the bot from %s is still at %s, facing %.0f" % [list[i].title, list[i].global_position.round(), rad_to_deg(list[i].rotation.y)])
	var slowest := 0.0
	for time: float in arrived.values():
		slowest = maxf(slowest, time)
	_check("bots get out from behind every wall", arrived.size() == list.size() and longest < 4.0, "%d of %d, slowest %.0f s, longest stop %.1f s" % [arrived.size(), list.size(), slowest, longest])
	for car in list:
		car.free()


## Loads the real game, changes the car in the menu and fights with every special move.
func _test_game() -> void:
	_world.free()
	var game: Node = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await game.loaded
	_check("the game loads and waits in the menu", get_tree().paused and game._menu.visible and game.practice._targets.size() == 3)
	var wrong := PackedStringArray()
	for data: CarData in game.CARS:
		game._menu._car_card._pick(data)
		await get_tree().process_frame
		var driver := Script_.new()
		driver.throttle = 1.0
		driver.fire = true
		game._start_driving()
		game.player.driver = driver
		if game.player.data != data or game._hud.car != game.player or game.camera.target != game.player or game.cars[0] != game.player:
			wrong.append(data.id + " is not connected")
		game.player.ability.charge = 1.0
		await _wait(0.5)
		driver.ability = true
		await _wait(0.8)
		if data.id != "stinger" and not game.player.ability.is_active():
			wrong.append(data.id + " did not use its move")
		game._show_menu()
	_check("every car can be chosen and uses its special move", wrong.is_empty(), ", ".join(wrong))
	get_tree().paused = false
	var car_count := get_tree().get_nodes_in_group(&"cars").size()
	_check("no old cars stay behind", car_count == 4, "%d cars" % car_count)
	game.queue_free()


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
