extends TestBase
## TALON: the Railgun and Sky Strike.

const HOME := Vector3(6600.0, 0.2, 0.0)


func run() -> void:
	await _test_railgun()
	await _test_sky_strike()
	await _test_strike_spots()


func _test_railgun() -> void:
	var driver := Script_.new()
	var car := _make_car(Transform3D(Basis.IDENTITY, HOME), driver, "talon")
	var target := _make_car(Transform3D(Basis.IDENTITY, HOME + Vector3(0.0, 0.0, -60.0)), Script_.new())
	driver.aim = HOME + Vector3(0.0, 0.8, -60.0)
	await _wait(0.5)
	var shots: Array[float] = []
	car.gun.fired.connect(func(_from: Vector3, _to: Vector3, _hit: Dictionary) -> void: shots.append(target.health.hp))
	driver.fire = true
	await _wait(0.1)
	_check("one Railgun shot takes 16 HP from 60 metres", is_equal_approx(target.health.hp, 84.0) and shots.size() == 1, "%.1f HP left" % target.health.hp)
	await _wait(5.0)
	_check("the Railgun overheats after 4 shots", shots.size() == 4 and is_equal_approx(target.health.hp, 36.0), "%d shots, %.1f HP left" % [shots.size(), target.health.hp])
	driver.fire = false
	target.free()
	var weapon := car.data.weapon
	_check("the Railgun is weak from close by", is_equal_approx(weapon.damage_at(10.0), 8.0) and is_equal_approx(weapon.damage_at(24.0), 12.0) and is_equal_approx(weapon.damage_at(28.0), 16.0) and is_equal_approx(weapon.damage_at(90.0), 16.0))
	car.free()


func _test_sky_strike() -> void:
	var driver := Script_.new()
	var car := _make_car(Transform3D(Basis.IDENTITY, HOME), driver, "talon")
	var middle := HOME + Vector3(0.0, -0.2, -50.0)
	var direct := _make_car(Transform3D(Basis.IDENTITY, middle + Vector3(1.0, 0.2, -2.0)), Script_.new())
	var beside := _make_car(Transform3D(Basis.IDENTITY, middle + Vector3(-4.8, 0.2, 0.0)), Script_.new())
	var windy := _make_car(Transform3D(Basis.IDENTITY, middle + Vector3(8.5, 0.2, 0.0)), Script_.new())
	var outside := _make_car(Transform3D(Basis.IDENTITY, middle + Vector3(0.0, 0.2, 13.0) + Vector3.RIGHT * 6.0), Script_.new())
	driver.aim = middle
	await _wait(0.4)
	var spots: Array[Vector3] = []
	(car.ability as SkyStrike).marked.connect(func(eagle: DivingEagle) -> void: spots.append(eagle.global_position))
	car.ability.charge = 1.0
	driver.ability = true
	await _wait(0.6)
	_check("Sky Strike marks the spot the gun points at", spots.size() == 1 and spots[0].distance_to(middle) < 0.6, str(spots))
	await _wait(0.6)
	_check("there is time to drive away from Sky Strike", direct.health.hp == 100.0 and beside.health.hp == 100.0)
	var start := windy.global_position
	await _wait(0.6)
	_check("Sky Strike deals 30 in the middle, 12 around it and nothing further out", is_equal_approx(direct.health.hp, 70.0) and is_equal_approx(beside.health.hp, 88.0) and windy.health.hp == 100.0, "%.0f, %.0f and %.0f HP left" % [direct.health.hp, beside.health.hp, windy.health.hp])
	var highest := 0.0
	for i in 60:
		await get_tree().physics_frame
		highest = maxf(highest, direct.global_position.y)
	_check("the wind throws every car within 10 metres", highest > 1.2 and windy.global_position.x - start.x > 3.0, "%.1f m high, %.1f m away" % [highest, windy.global_position.x - start.x])
	_check("a car outside the wind stays where it is", outside.global_position.distance_to(middle + Vector3(6.0, 0.0, 13.0)) < 0.5 and outside.health.hp == 100.0)

	# Aiming at its own feet hurts nobody, and the eagle still lands when TALON is gone.
	for other: Car in [beside, windy, outside, direct]:
		other.free()
	var hp := car.health.hp
	driver.ability = false
	driver.aim = car.global_position + Vector3(0.0, 0.0, -4.0)
	await _wait(0.6)
	car.ability.charge = 1.0
	driver.ability = true
	await _wait(2.4)
	_check("Sky Strike does not hurt its own TALON", car.health.hp == hp)
	var victim := _make_car(Transform3D(Basis.IDENTITY, middle + Vector3.UP * 0.2), Script_.new())
	var eagle := DivingEagle.new(car, Rules.read("abilities")["sky_strike"])
	_world.add_child(eagle)
	eagle.global_position = middle
	await _wait(0.3)
	car.free()
	await _wait(1.2)
	_check("the eagle still lands when TALON is gone", is_equal_approx(victim.health.hp, 70.0), "%.0f HP left" % victim.health.hp)
	victim.free()
	await _wait(1.0)
	_check("the eagle is gone afterwards", not is_instance_valid(eagle))


## The spot is always on the ground, also when the gun points at the sky.
func _test_strike_spots() -> void:
	var driver := Script_.new()
	var car := _make_car(Transform3D(Basis.IDENTITY, HOME), driver, "talon")
	driver.aim = HOME + Vector3(0.0, 40.0, -90.0)
	await _wait(0.5)
	var spot := (car.ability as SkyStrike).find_spot()
	_check("aiming at the sky marks the ground far away", absf(spot.y) < 0.1 and spot.distance_to(HOME) > 70.0 and spot.distance_to(HOME) < 92.0, str(spot.round()))
	car.free()
