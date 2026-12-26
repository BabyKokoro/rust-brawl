extends TestBase
## Speed, steering, brakes, jumps, and getting out of trouble.


func run() -> void:
	await _test_rest()
	await _test_speed()
	await _test_steering()
	await _test_drift()
	await _test_brakes()
	await _test_ramp()
	await _test_flip()
	await _test_recovery()
	await _test_lanes()
	await _test_wall()
	await _test_hit_surfaces()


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
	_arena.props.add("barrier", [Transform3D(Basis.IDENTITY, Vector3(5300.0, 0.0, -1.0)), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(5302.0, 0.0, 0.6)), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(5298.0, 0.0, 0.6))])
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
	var kinds := {"container0": "metal", "barrier": "concrete", "crate": "wood", "tyre": "rubber"}
	var place := 0.0
	for kind: String in kinds:
		place += 40.0
		# Four high, because a car drives over a single tyre.
		var pile := []
		for level in 4:
			pile.append(Transform3D(Basis.IDENTITY, Vector3(4000.0 + place, level * 0.27, 200.0)))
		_arena.props.add(kind, pile)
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
