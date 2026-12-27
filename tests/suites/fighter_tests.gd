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
	await _test_tactics()
	await _test_resolve()
	await _test_fight()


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
				first = i / 60.0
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


## What Hard and Insane do and Normal does not.
func _test_tactics() -> void:
	var field := ItemField.new(_arena.map["items"])
	_world.add_child(field)
	var pads := field.places.filter(func(pad: ItemField.Place) -> bool: return pad.height == 0.0)
	var pad: ItemField.Place = pads[5]
	# A hurt bot drives to the repair kit it has seen, although an enemy stands there too.
	var healed := {}
	for level: String in ["hard", "insane"]:
		pad.kind = "repair_kit"
		var bot := _make_car(Transform3D(Basis.IDENTITY, pad.at + Vector3(0.0, 0.3, -24.0)).looking_at(pad.at + Vector3.UP * 0.3), BotDriver.new("warden", level, field, _arena.routes), "talon")
		await _wait(0.3)
		bot.health.take(55.0, null)
		(bot.driver as BotDriver).senses.items[pad] = {"kind": "repair_kit", "age": 0.0, "empty_for": 0.0}
		await _wait(1.0)
		healed[level] = (bot.driver as BotDriver).brain.action == BotBrain.Action.REPAIR
		bot.free()
	_check("a hurt bot goes for a repair kit first", healed["hard"] and healed["insane"], str(healed))
	# Two bots know the same empty pad. Only the better one knows that it will be full in a moment.
	var worth := {}
	for level: String in ["normal", "hard"]:
		var bot := _make_car(Transform3D(Basis.IDENTITY, pad.at + Vector3(0.0, 0.3, -20.0)), BotDriver.new("magpie", level, field, _arena.routes))
		await _wait(0.1)
		var driver: BotDriver = bot.driver
		driver.senses.items[pad] = {"kind": "", "age": 1.0, "empty_for": 24.0}
		worth[level] = driver.brain._worth(pad)
		bot.free()
	_check("a good bot knows when a pad is filled again", worth["normal"] == 0.0 and worth["hard"] > 0.3, str(worth))
	# MAGPIE sees a car on its way to an item and wants it even more.
	pad.kind = "homing_missile"
	var thief := _make_car(Transform3D(Basis.IDENTITY, pad.at + Vector3(0.0, 0.3, -20.0)), BotDriver.new("magpie", "hard", field, _arena.routes))
	await _wait(0.1)
	var brain: BotBrain = (thief.driver as BotDriver).brain
	var eyes: BotSenses = (thief.driver as BotDriver).senses
	eyes.items[pad] = {"kind": "homing_missile", "age": 0.0, "empty_for": 0.0}
	var other := _make_car(Transform3D(Basis.IDENTITY, pad.at + Vector3(28.0, 0.3, 0.0)), Script_.new())
	var seen := BotSenses.Sighting.new()
	seen.car = other
	seen.place = other.global_position
	seen.velocity = Vector3(-15.0, 0.0, 0.0)
	seen.age = 0.0
	eyes.known[other] = seen
	var steals := brain._can_steal(pad)
	seen.velocity = Vector3(15.0, 0.0, 0.0)
	_check("MAGPIE steals an item from a car that drives to it", steals and not brain._can_steal(pad))
	thief.free()
	other.free()
	field.free()


## A decision holds until it is done. Only something more important ends it sooner.
func _test_resolve() -> void:
	var field := ItemField.new(_arena.map["items"])
	_world.add_child(field)
	var pads := field.places.filter(func(pad: ItemField.Place) -> bool: return pad.height == 0.0)
	var pad: ItemField.Place = pads[5]
	pad.kind = "homing_missile"
	var bot := _make_car(Transform3D(Basis.IDENTITY, pad.at + Vector3(0.0, 0.3, -30.0)), BotDriver.new("magpie", "insane", field, _arena.routes))
	await _wait(0.1)
	var brain: BotBrain = (bot.driver as BotDriver).brain
	var senses: BotSenses = (bot.driver as BotDriver).senses
	bot.freeze = true
	bot.driver = Script_.new()
	var rival := BotSenses.Sighting.new()
	var other := _make_car(Transform3D(Basis.IDENTITY, pad.at + Vector3(20.0, 0.3, -40.0)), Script_.new())
	rival.car = other
	rival.place = other.global_position
	rival.age = 0.0
	senses.known = {}
	senses.items = {pad: {"kind": "homing_missile", "age": 0.0, "empty_for": 0.0}}
	brain.reset()
	brain.think(field)
	var goes := brain.action == BotBrain.Action.ITEM and brain.place == pad
	senses.known[other] = rival
	var stays := true
	for i in 12:
		brain.think(field)
		stays = stays and brain.action == BotBrain.Action.ITEM
	_check("a bot on its way to an item does not turn away for a fight", goes and stays)
	senses.items[pad]["kind"] = ""
	brain.think(field)
	_check("but it stops when the item is gone", brain.action != BotBrain.Action.ITEM)
	# Hurt and without a repair kit: one retreat, and then it fights again instead of running forever.
	bot.health.hp = bot.health.max_hp * 0.3
	brain.reset()
	var actions := []
	for i in 80:
		brain.think(field)
		if actions.is_empty() or actions[-1] != brain.action:
			actions.append(brain.action)
	_check("a hurt bot retreats once and then fights again", actions == [BotBrain.Action.FLEE, BotBrain.Action.ATTACK], str(actions.map(func(one: int) -> String: return BotBrain.Action.keys()[one])))
	bot.free()
	other.free()
	field.free()


## All four on the docks for a minute.
func _test_fight() -> void:
	var field := ItemField.new(_arena.map["items"])
	_world.add_child(field)
	field.start()
	var cars: Array[Car] = []
	var hurt := [0.0]
	for i in 4:
		var id: String = Bots.ids()[i]
		var car := _make_car(_arena.spawns[i].translated(Vector3.UP * 0.4), BotDriver.new(id, "normal", field, _arena.routes), Bots.info(id)["car"])
		car.health.damaged.connect(func(amount: float, attacker: Car) -> void:
			if attacker and attacker != car:
				hurt[0] += amount)
		car.health.destroyed.connect(func(_attacker: Car) -> void: car.revive.call_deferred(_arena.spawns[i]))
		cars.append(car)
	var still := {}
	var longest := 0.0
	var actions := {}
	for i in 60 * 60:
		await get_tree().physics_frame
		for car in cars:
			still[car] = still.get(car, 0.0) + 1.0 / 60.0 if car.linear_velocity.length() < 1.0 else 0.0
			longest = maxf(longest, still[car])
			if (car.driver as BotDriver).brain:
				actions[(car.driver as BotDriver).brain.action] = true
	_check("four bots fight for a minute without getting stuck", longest < 5.0 and hurt[0] > 80.0 and actions.size() >= 4, "longest stop %.1f s, %.0f damage, %d kinds of action" % [longest, hurt[0], actions.size()])
	for car in cars:
		car.free()
	field.free()
