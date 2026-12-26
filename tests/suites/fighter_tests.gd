extends TestBase
## The bots: what they see, how well they aim and whether their characters show.

const LINES := ["grudge", "kill", "low_hp", "rival"]


func run() -> void:
	_test_data()
	await _test_sight()
	await _test_aim()
	await _test_characters()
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
	var behind := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(0.0, 0.2, 50.0)), Script_.new())
	var close := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(2.0, 0.2, 14.0)), Script_.new())
	var hidden := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(-30.0, 0.2, -30.0)), Script_.new())
	_arena.props.add("container0", [Transform3D(Basis(Vector3.UP, PI / 4.0), FLOOR + Vector3(-20.0, 0.0, -20.0))])
	bot.freeze = true
	await _wait(0.5)
	var known: Dictionary = (bot.driver as BotDriver).senses.known
	_check("a bot sees ahead and hears close by, but not through walls or behind it", known.has(ahead) and known.has(close) and not known.has(behind) and not known.has(hidden), "%s %s %s %s" % [known.has(ahead), known.has(close), known.has(behind), known.has(hidden)])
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
