extends TestBase
## The map Sunset Docks: roads, edges and water.


func run() -> void:
	_test_map_data()
	_test_routes()
	await _test_lanes()
	await _test_jump()
	await _test_fall()
	await _test_pushed_off()
	await _test_edge_pilot()
	await _test_on_barrier()
	await _test_pocket()
	await _test_traffic()


## Between the crane deck, a crane leg and the canal there is hardly room to turn.
func _test_pocket() -> void:
	var times := PackedStringArray()
	var stuck := 0
	for id: String in ["ember", "ironhorn", "stinger", "talon"]:
		for side: float in [-1.0, 1.0]:
			var goal := Vector3(0.0, 0.0, 74.0)
			var driver := LoopDriver.new(PackedVector3Array([goal, goal + Vector3(20.0, 0.0, 0.0)]), 0, _arena.routes)
			var car := _make_car(Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3(20.5, 0.3, 11.6)), driver, id)
			var time := 0.0
			while car.global_position.z < 26.0 and time < 30.0:
				await get_tree().physics_frame
				time += 1.0 / 60.0
			stuck += int(time >= 30.0)
			times.append("%.0f" % time)
			car.free()
	_check("every car gets out of the narrow corner at the crane", stuck == 0, "seconds: " + ", ".join(times))


func _test_map_data() -> void:
	var map := _read_map()
	var props: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/props.json"))
	var unknown := map["props"].filter(func(prop: Array) -> bool: return not props.has(prop[0])) as Array
	_check("Sunset Docks uses known props", unknown.is_empty(), "%d props" % map["props"].size())
	var spawns: Array = map["spawns"]
	_check("it has at least 8 spawns, clear of obstacles", spawns.size() >= 8 and _closest(spawns, map["props"]) > 3.0, "%.1f m" % _closest(spawns, map["props"]))
	# Wherever the first car starts, three more must fit at the minimum distance.
	var least: float = map["min_spawn_distance"]
	var worst := 99
	for first: Array in spawns:
		var used := [first]
		for other: Array in spawns:
			if used.all(func(spot: Array) -> bool: return Vector2(spot[0] - other[0], spot[1] - other[1]).length() >= least):
				used.append(other)
		worst = mini(worst, used.size())
	_check("four cars always start 60 m apart", worst >= int(map["max_cars"]), "%d places" % worst)
	_check("it has 14 item places", map["items"].size() == 14)
	_check("the test road is clear", _closest(map["loop_path"], map["props"]) > 2.5, "%.1f m" % _closest(map["loop_path"], map["props"]))


func _test_routes() -> void:
	var routes := _arena.routes
	_check("the canal is no floor, bridges and deck are", routes.is_void(Vector3(50, 0, 0)) and not routes.is_void(Vector3(92, 0, 0)) and not routes.is_void(Vector3(0, 0, 0)))
	var over := routes.find(Vector3(60, 0, -33), Vector3(60, 0, 33))
	var wet := 0
	for point in over:
		wet += int(routes.is_void(point))
	_check("a route to the other dock uses a crossing", over.size() > 60 and wet == 0, "%d m" % over.size())
	var blocked := 0
	for place: Array in _read_map()["items"]:
		blocked += int(routes.find(Vector3(0, 0, -50), Vector3(place[0], 0, place[1])).is_empty())
	_check("every item can be reached", blocked == 0)


func _test_jump() -> void:
	var results := PackedStringArray()
	var ok := true
	for id: String in ["ember", "ironhorn", "stinger", "talon"]:
		var driver := Script_.new()
		driver.throttle = 1.0
		driver.turbo = true
		var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(-29.0, 0.3, 82.0)), driver, id)
		var speed := 0.0
		for i in 60 * 8:
			await get_tree().physics_frame
			if car.global_position.z > 11.0:
				speed = car.speed_kmh()
			if car.global_position.z < -32.0:
				break
		ok = ok and car.global_position.z < -30.0 and car.global_position.y > -0.3 and car.health.hp == car.health.max_hp
		results.append("%s %.0f km/h" % [id, speed])
		car.free()
	_check("every car can jump over the canal with turbo", ok, ", ".join(results))


func _test_fall() -> void:
	var driver := Script_.new()
	driver.throttle = 1.0
	var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(78.0, 0.3, 26.0)), driver)
	var lowest := 0.0
	for i in 60 * 5:
		await get_tree().physics_frame
		lowest = minf(lowest, car.global_position.y)
		if lowest < -3.0 and car.global_position.y > -0.5:
			break
	driver.throttle = 0.0
	await _wait(1.0)
	_check("a car that falls into the canal loses 15 HP", absf(car.health.max_hp - car.health.hp - 15.0) < 0.1, "%.0f HP" % car.health.hp)
	_check("and comes back on the dock", car.grounded_wheels == 4 and not _arena.routes.is_void(car.global_position) and car.global_position.y > -0.2, str(car.global_position.round()))
	car.free()


func _test_pushed_off() -> void:
	var victim := _make_car(Transform3D(Basis.IDENTITY, Vector3(60.0, 0.3, 30.0)), Script_.new(), "ironhorn")
	var attacker := _make_car(Transform3D(Basis.IDENTITY, Vector3(20.0, 0.3, 30.0)), Script_.new())
	await _wait(0.5)
	victim.health.hp = 10.0
	attacker.deal_damage(victim, 1.0)
	var credit: Array[Car] = []
	victim.health.destroyed.connect(func(by: Car) -> void: credit.append(by))
	victim.teleport(Transform3D(Basis.IDENTITY, Vector3(60.0, 1.0, 0.0)))
	await _wait(1.5)
	_check("the attacker gets the credit when the water finishes a car", credit.size() == 1 and credit[0] == attacker)
	victim.free()
	attacker.free()


## A bot that wants something on the other side of the water must not drive into it.
func _test_edge_pilot() -> void:
	var path := PackedVector3Array([Vector3(66, 0, -30), Vector3(66, 0, 30)])
	var car := _make_car(Transform3D(Basis.IDENTITY.rotated(Vector3.UP, PI), Vector3(66.0, 0.3, -24.0)), LoopDriver.new(path, 1, _arena.routes))
	var lowest := 0.0
	var time := 0.0
	while time < 40.0 and car.global_position.distance_to(path[1]) > 13.0:
		await get_tree().physics_frame
		time += 1.0 / 60.0
		lowest = minf(lowest, car.global_position.y)
	_check("a bot drives around the canal instead of into it", time < 40.0 and lowest > -0.5, "%.0f s" % time)
	car.free()


## Pushed onto the barrier at the shore, a car hangs there. The button has to put it on the ground again.
func _test_on_barrier() -> void:
	var driver := Script_.new()
	var car := _make_car(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(99.0, 1.5, -118.8)), driver, "stinger")
	await _wait(1.5)
	var hung := car.grounded_wheels < 2
	car.recovery._move_to(car.recovery._find_free_spot())
	await _wait(1.0)
	_check("the unstick button never leaves a car on top of a barrier", hung and car.grounded_wheels == 4, "%s, %d wheels" % [car.global_position.round(), car.grounded_wheels])
	car.free()
