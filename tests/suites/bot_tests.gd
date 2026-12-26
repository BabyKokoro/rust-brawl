extends TestBase
## How bots find their way.


func run() -> void:
	await _test_pilot_feelers()
	await _test_pilot()
	await _test_traffic()


## Without a map a bot must still find its way around a wall in front of its nose.
func _test_pilot_feelers() -> void:
	_arena.props.add("container0", [Transform3D(Basis.IDENTITY, Vector3(6300.0, 0.0, 0.0)), Transform3D(Basis.IDENTITY, Vector3(6306.1, 0.0, 0.0))])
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
	var map: Dictionary = _read_map()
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
