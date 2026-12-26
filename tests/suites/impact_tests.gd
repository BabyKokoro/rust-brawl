extends TestBase
## Fuel drums and bullet marks.


func run() -> void:
	await _test_fuel_drums()
	await _test_marks()


func _test_fuel_drums() -> void:
	var seen: Array[Vector3] = []
	_arena.props.exploded.connect(func(at: Vector3, _radius: float) -> void: seen.append(at))
	var spots: Array[Vector3] = []
	for prop: Array in _read_map()["props"]:
		if prop[0] == "fuel_drum":
			spots.append(Vector3(prop[1], 0.0, prop[3]))
	var group := spots.filter(func(at: Vector3) -> bool: return at.x < -98.0 and at.z > 60.0) as Array
	var spot: Vector3 = group[0]
	var sizes := {}
	for at in spots:
		var near_by := spots.filter(func(other: Vector3) -> bool: return other.distance_to(at) < 3.0).size()
		sizes[near_by] = sizes.get(near_by, 0) + 1
	_check("drums stand alone or in groups of three", sizes.keys().all(func(size: int) -> bool: return size in [1, 3]), str(sizes))
	var near := _make_car(Transform3D(Basis.IDENTITY, spot + Vector3(-3.4, 0.3, 0.0)), Script_.new())
	var driver := Script_.new()
	driver.aim = spot + Vector3.UP * 0.5
	var shooter := _make_car(Transform3D(Basis.IDENTITY, spot + Vector3(0.0, 0.3, 22.0)), driver)
	await _wait(0.5)
	driver.fire = true
	await _wait(1.2)
	var lost := near.health.max_hp - near.health.hp
	_check("shooting a drum blows up the whole group", seen.size() == group.size(), "%d drums" % seen.size())
	_check("a drum deals up to 15 damage to cars nearby", lost > 5.0 and lost <= 15.0 * group.size() and near.health.last_attacker() == shooter, "%.0f from %d drums" % [lost, group.size()])
	_check("the shooter far away is unhurt", shooter.health.hp == shooter.health.max_hp)
	near.free()
	shooter.free()
	await _test_drum_touch()
	await _wait(45.0)
	var back := 0
	for props: LooseProps in _arena.props.loose:
		for body: LooseBody in props._bodies:
			back += int(body.explodes and not body.gone)
	_check("exploded drums never come back", back == spots.size() - group.size(), "%d of %d left" % [back, spots.size()])


## Parking against a drum is safe. From 15 km/h it goes off.
func _test_drum_touch() -> void:
	var results := PackedStringArray()
	var ok := true
	for kmh: float in [10.0, 20.0, 60.0]:
		_arena.props.add("fuel_drum", [Transform3D(Basis.IDENTITY, FLOOR + Vector3(300.0, 0.0, 0.0))])
		var props: LooseProps = _arena.props.loose[-1]
		var car := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(300.0, 0.3, 8.0)), Script_.new())
		await _wait(0.3)
		for i in 60 * 3:
			car.linear_velocity = -car.global_transform.basis.z * kmh / Car.KMH + Vector3.UP * car.linear_velocity.y
			await get_tree().physics_frame
			if props._bodies[0].gone or car.global_position.z < FLOOR.z - 4.0:
				break
		var gone := props._bodies[0].gone
		ok = ok and gone == (kmh > 15.0)
		results.append("%.0f km/h %s" % [kmh, "explodes" if gone else "safe"])
		car.free()
		_arena.props.loose.erase(props)
		props.free()
	_check("a drum goes off from 15 km/h", ok, ", ".join(results))


func _test_marks() -> void:
	var effects := Effects.new()
	var impacts := BulletImpacts.new(effects)
	_world.add_child(effects)
	_world.add_child(impacts)
	var driver := Script_.new()
	var results := PackedStringArray()
	var ok := true
	for id: String in ["ember", "ironhorn", "stinger", "talon"]:
		var car := _make_car(Transform3D(Basis.looking_at(Vector3(0.0, 0.0, -1.0)), Vector3(48.0, 0.3, -28.0)), driver, id)
		car.gun.fired.connect(func(from: Vector3, _to: Vector3, hit: Dictionary) -> void:
			if not hit.is_empty():
				impacts.strike(from, hit, car.data.weapon))
		var before := impacts.count()
		driver.fire = true
		await _wait(0.6)
		driver.fire = false
		var added := impacts.count() - before
		# The Railgun only fires once in this time.
		ok = ok and added >= (1 if id == "talon" else 3)
		results.append("%s %d" % [id, added])
		car.free()
		await _wait(0.1)
	_check("bullets leave marks on the warehouse wall", ok, ", ".join(results))
	await _wait(BulletImpacts.LIFE + 0.5)
	_check("marks fade away", impacts.count() == 0)
	impacts.free()
	effects.free()
