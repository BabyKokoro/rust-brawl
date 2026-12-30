extends TestBase
## The bots: what they see, how well they aim and whether their characters show.

const LINES := ["grudge", "kill", "low_hp", "rival"]


func run() -> void:
	_test_data()
	await _test_sight()
	await _test_aim()
	await _test_characters()
	await _test_no_circles()
	await _test_pickup()


func _test_data() -> void:
	var wrong := PackedStringArray()
	var used := {}
	for id: String in Bots.ids():
		var info := Bots.info(id)
		if not ResourceLoader.exists("res://data/cars/%s.tres" % info["car"]) or used.has(info["car"]):
			wrong.append("%s car" % id)
		used[info["car"]] = true
		if info["range_min"] >= info["range_max"] or info["accuracy"] > 1.0 or info["reaction_time"] < 0.1:
			wrong.append("%s numbers" % id)
		for kind: String in LINES:
			if (info["lines"][kind] as Array).size() < 3:
				wrong.append("%s %s lines" % [id, kind])
	_check("every bot has its own car, sound numbers and enough to say", wrong.is_empty(), ", ".join(wrong))
	var cheats := PackedStringArray()
	for id: String in Bots.levels():
		for key: String in Bots.levels()[id]:
			if key.contains("hp") or key.contains("damage") or key.contains("speed"):
				cheats.append(id)
	_check("no difficulty changes HP, damage or speed", cheats.is_empty() and Bots.levels().size() == 4)


func _make_bot(id: String, at: Transform3D, level := "normal") -> Car:
	return _make_car(at, BotDriver.new(id, level, null, null), Bots.info(id)["car"])


## A bot does not see through a container or behind its back, but it hears what is close.
func _test_sight() -> void:
	var bot := _make_bot("raze", Transform3D(Basis.IDENTITY, FLOOR + Vector3(0.0, 0.2, 0.0)))
	var ahead := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(0.0, 0.2, -60.0)), Script_.new())
	var behind := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(0.0, 0.2, 58.0)), Script_.new())
	var close := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(2.0, 0.2, 14.0)), Script_.new())
	var hidden := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(-30.0, 0.2, -30.0)), Script_.new())
	_arena.props.add("container0", [Transform3D(Basis(Vector3.UP, PI / 4.0), FLOOR + Vector3(-20.0, 0.0, -20.0))])
	bot.freeze = true
	await _wait(0.5)
	var known: Dictionary = (bot.driver as BotDriver).senses.known
	_check("a bot sees ahead and hears close by, and behind a wall it only has the dot on its minimap", known.has(ahead) and known.has(close) and not known.has(behind) and known.has(hidden) and (known[hidden] as BotSenses.Sighting).age >= 0.6 and not (bot.driver as BotDriver).senses.visible_rivals().any(func(one: BotSenses.Sighting) -> bool: return one.car == hidden), "%s %s %s %s" % [known.has(ahead), known.has(close), known.has(behind), known.has(hidden)])
	behind.gun.data = behind.data.weapon
	bot.health.take(1.0, behind)
	_check("a hit tells it where the attacker is", known.has(behind))
	for car: Car in [bot, ahead, behind, close, hidden]:
		car.free()


## Fires from a fixed place at a car in the open. The share of hits follows the accuracy in the data.
func _test_aim() -> void:
	var rows := PackedStringArray()
	var fits := true
	var shares: Array[float] = []
	for level: String in ["easy", "insane"]:
		var bot := _make_bot("warden", Transform3D(Basis.IDENTITY, FLOOR + Vector3(0.0, 0.2, 60.0)), level)
		var target := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(0.0, 0.2, 15.0)), Script_.new())
		target.health.immortal = true
		bot.freeze = true
		target.freeze = true
		var count := [0, 0]
		bot.gun.fired.connect(func(_from: Vector3, _to: Vector3, hit: Dictionary) -> void:
			count[0] += 1
			count[1] += int(not hit.is_empty() and hit.collider is Car))
		var first := 0.0
		for i in 60 * 150:
			await get_tree().physics_frame
			bot.ability.charge = 0.0
			if count[0] == 0:
				first = (i + 2) / 60.0
		var wanted := (bot.driver as BotDriver).aim.accuracy
		var share: float = float(count[1]) / maxf(count[0], 1.0)
		fits = fits and absf(share - wanted) < 0.16 and first >= (bot.driver as BotDriver).aim.reaction
		shares.append(share)
		rows.append("%s %.0f%% of %d, wanted %.0f%%, first after %.2f s" % [level, share * 100.0, count[0], wanted * 100.0, first])
		bot.free()
		target.free()
	_check("bots react late and miss as often as their data says", fits and shares[1] > shares[0] + 0.15, "; ".join(rows))


## RAZE comes close and rams, WARDEN stays away.
func _test_characters() -> void:
	var middle := {}
	for id: String in ["raze", "warden"]:
		var bot := _make_bot(id, Transform3D(Basis.IDENTITY, FLOOR + Vector3(0.0, 0.2, 55.0)))
		var target := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(0.0, 0.2, 0.0)), Script_.new())
		target.health.immortal = true
		var distances := PackedFloat32Array()
		for i in 60 * 20:
			await get_tree().physics_frame
			distances.append(bot.global_position.distance_to(target.global_position))
		distances.sort()
		middle[id] = distances[distances.size() / 2]
		bot.free()
		target.free()
	_check("RAZE fights close and WARDEN from far away", middle["raze"] < 30.0 and middle["warden"] > 34.0, "%.0f m and %.0f m" % [middle["raze"], middle["warden"]])


## A place right beside the car lies inside its turning circle. It must not drive around it forever.
func _test_no_circles() -> void:
	var times := PackedStringArray()
	var slowest := 0.0
	for id: String in ["ember", "ironhorn", "stinger", "talon"]:
		for spot: Vector3 in [Vector3(5.0, 0.0, 0.0), Vector3(-3.0, 0.0, 6.0)]:
			var start := FLOOR + Vector3(0.0, 0.2, 30.0)
			var driver := LoopDriver.new(PackedVector3Array([start + spot]), 0)
			var car := _make_car(Transform3D(Basis.IDENTITY, start), driver, id)
			car.linear_velocity = Vector3(0.0, 0.0, -14.0)
			await _wait(0.4)
			var time := 0.0
			while Vector2(car.global_position.x - start.x - spot.x, car.global_position.z - start.z - spot.z).length() > 2.4 and time < 20.0:
				await get_tree().physics_frame
				time += 1.0 / 60.0
			slowest = maxf(slowest, time)
			times.append("%.1f" % time)
			car.free()
	_check("a car reaches a place right beside it", slowest < 12.0, "seconds: " + ", ".join(times))


## An item close by is reached at once, from every side and at every speed.
func _test_pickup() -> void:
	var list: Array[Dictionary] = []
	for id: String in ["ember", "ironhorn", "stinger", "talon"]:
		for speed: float in [4.0, 14.0, 24.0]:
			for turn: float in [20.0, 90.0, 160.0]:
				var start := FLOOR + Vector3((list.size() % 9) * 80.0 - 320.0, 0.2, (list.size() / 9) * 110.0 - 165.0)
				var spot := start + Vector3(sin(deg_to_rad(turn)), 0.0, -cos(deg_to_rad(turn))) * 16.0
				var driver := LoopDriver.new(PackedVector3Array([spot]), 0)
				driver.pilot.is_exact = true
				var car := _make_car(Transform3D(Basis.IDENTITY, start), driver, id)
				car.linear_velocity = Vector3(0.0, 0.0, -speed)
				list.append({"car": car, "spot": spot, "time": INF, "turned": 0.0, "yaw": 0.0})
	for i in 60 * 12:
		await get_tree().physics_frame
		for run_now in list:
			var car: Car = run_now["car"]
			if run_now["time"] < INF:
				continue
			run_now["turned"] += absf(wrapf(car.global_rotation.y - run_now["yaw"], -PI, PI))
			run_now["yaw"] = car.global_rotation.y
			if Vector2(car.global_position.x - run_now["spot"].x, car.global_position.z - run_now["spot"].z).length() < Items.rule("pickup_radius"):
				run_now["time"] = i / 60.0
	var slowest: float = list.map(func(run_now: Dictionary) -> float: return run_now["time"]).max()
	var circles := list.filter(func(run_now: Dictionary) -> bool: return run_now["turned"] > TAU * 0.9).size()
	_check("a car drives to an item close by without circling", slowest < 7.0 and circles == 0, "slowest %.1f s, %d circles" % [slowest, circles])
	for run_now in list:
		(run_now["car"] as Car).free()
