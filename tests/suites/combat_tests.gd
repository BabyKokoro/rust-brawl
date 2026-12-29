extends TestBase
## Guns, crashes, wrecks, and props that fly around.


func run() -> void:
	await _test_crosshair()
	await _test_gun()
	await _test_heat()
	await _test_gun_limits()
	await _test_ram()
	await _test_wreck()
	await _test_loose_props()
	await _test_lamp()


## The crosshair stops at its limits on all four sides, and leaves them as soon as the mouse turns back.
func _test_crosshair() -> void:
	var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(6100.0, 0.2, 0.0)), Script_.new())
	var target := _make_car(Transform3D(Basis.IDENTITY, Vector3(6101.0, 0.2, -14.0)), Script_.new())
	var camera := Camera3D.new()
	add_child(camera)
	camera.look_at_from_position(Vector3(6100.0, 4.2, 9.0), Vector3(6100.0, 1.2, -10.0))
	camera.make_current()
	var aim := Crosshair.new(MouseLock.new())
	add_child(aim)
	aim.start(car)
	await _wait(0.3)
	var size := get_viewport().get_visible_rect().size
	_check("without the mouse the crosshair waits straight ahead", not aim.is_used and absf(aim.spot.x - size.x * 0.5) < 2.0)
	var from := aim.spot
	aim.move(Vector2(37.0, -21.0))
	_check("the crosshair moves exactly like the mouse", aim.is_used and aim.spot.is_equal_approx(from + Vector2(37.0, -21.0)))
	var ends := {}
	var is_free := true
	for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		for i in 60:
			aim.move(way * 50.0)
		ends[way] = aim.spot
		aim.move(-way * 5.0)
		is_free = is_free and is_equal_approx(aim.spot.distance_to(ends[way]), 5.0)
		aim.move(-way * 200.0)
	_check("it stops at all four sides", ends[Vector2.LEFT].x > size.x * 0.05 and absf(ends[Vector2.LEFT].x + ends[Vector2.RIGHT].x - size.x) < 4.0 and is_equal_approx(ends[Vector2.UP].y, AimView.EDGE) and is_equal_approx(ends[Vector2.DOWN].y, size.y - AimView.EDGE), "%.0f to %.0f of %.0f pixels" % [ends[Vector2.LEFT].x, ends[Vector2.RIGHT].x, size.x])
	_check("and turns back at once, however far the mouse went", is_free)
	aim._mouse.free()
	aim.free()
	car.free()
	target.free()
	camera.free()


## Clicking must not beat holding the button, for any gun.
func _test_heat() -> void:
	for id: String in ["ember", "ironhorn", "stinger", "talon"]:
		var driver := Script_.new()
		var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(5700.0, 0.2, 0.0)), driver, id)
		var shots := {"held": 0, "clicked": 0, "slow": 0}
		var hot := {"held": 0, "clicked": 0, "slow": 0}
		var interval := 1.0 / car.data.weapon.fire_rate
		var slow := interval * (1.0 + car.data.weapon.cooldown / car.data.weapon.heat_limit) * 1.15
		for way: String in shots:
			car.gun.reset()
			await _wait(interval)
			var count := func(_from: Vector3, _to: Vector3, _hit: Dictionary) -> void: shots[way] += 1
			var burn := func() -> void: hot[way] += 1
			car.gun.fired.connect(count)
			car.gun.overheated.connect(burn)
			var pause := maxi(ceili((interval if way == "clicked" else slow) * 60.0), 2)
			for tick in 60 * 20:
				driver.fire = way == "held" or tick % pause == 0
				await get_tree().physics_frame
			car.gun.fired.disconnect(count)
			car.gun.overheated.disconnect(burn)
		_check("%s: clicking fast overheats the gun too" % id, hot["held"] > 0 and hot["clicked"] > 0, str(hot))
		_check("%s: clicking is no better than holding" % id, shots["clicked"] <= shots["held"] * 1.08 and shots["slow"] <= shots["held"] * 1.08, str(shots))
		_check("%s: slow shots never overheat the gun" % id, hot["slow"] == 0)
		car.free()


func _test_gun() -> void:
	var shooter_driver := Script_.new()
	var shooter := _make_car(Transform3D(Basis.IDENTITY, Vector3(5500.0, 0.2, 0.0)), shooter_driver)
	var target := _make_car(Transform3D(Basis.IDENTITY, Vector3(5500.0, 0.2, -25.0)), Script_.new())
	await _wait(0.5)
	shooter_driver.fire = true
	await _wait(2.0)
	var dealt := 100.0 - target.health.hp
	_check("the gun hits a car ahead for 11.6 damage per second", absf(dealt - 23.2) <= 3.0, "%.0f damage in 2 s" % dealt)
	await _wait(2.1)
	_check("the gun overheats after 4 seconds", shooter.gun.cooling, "heat %.2f" % shooter.gun.heat)
	await _wait(1.6)
	var still := shooter.gun.cooling
	await _wait(0.5)
	shooter_driver.fire = false
	await _wait(0.1)
	_check("the gun is ready again after 2 seconds", still and not shooter.gun.cooling)
	var hp := target.health.hp
	_arena.props.add("container0", [Transform3D(Basis.IDENTITY, Vector3(5500.0, 0.0, -12.0))])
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
		places.append(Transform3D(Basis.IDENTITY, Vector3(5900.0 + (i % 3) * 1.25 - 1.25, 0.0, -(i / 3) * 1.25)))
	_arena.props.add("crate", places)
	var group: LooseProps = _arena.props.loose[-1]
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
	_check("a car knocks crates away", moved >= 5, "%d of 6 moved" % moved)
	_check("crates barely slow the car", car.speed_kmh() > before * 0.8, "%.0f then %.0f km/h" % [before, car.speed_kmh()])
	car.free()
	_arena.props.loose.erase(group)
	group.free()


func _test_lamp() -> void:
	_arena.props.add("lamp", [Transform3D(Basis.IDENTITY, Vector3(5950.0, 0.0, 0.0))])
	var group: LooseProps = _arena.props.loose[-1]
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
	_arena.props.loose.erase(group)
	group.free()
