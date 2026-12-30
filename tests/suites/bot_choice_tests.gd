extends TestBase
## What the bots decide: the tactics of every difficulty, sticking to a decision, whom they shoot at, and narrow lanes.


func run() -> void:
	await _test_tactics()
	await _test_resolve()
	await _test_marks()
	await _test_lane()
	await _test_fight()


func _make_bot(id: String, at: Transform3D, level := "normal") -> Car:
	return _make_car(at, BotDriver.new(id, level, null, null), Bots.info(id)["car"])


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
		worth[level] = driver.brain.items.worth(pad)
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
	var steals := brain.items.can_steal(pad)
	seen.velocity = Vector3(15.0, 0.0, 0.0)
	_check("MAGPIE steals an item from a car that drives to it", steals and not brain.items.can_steal(pad))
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
	_check("a hurt bot retreats once and then fights again", actions == [BotBrain.Action.FLEE, BotBrain.Action.FIGHT], str(actions.map(func(one: int) -> String: return BotBrain.Action.keys()[one])))
	bot.free()
	other.free()
	field.free()


## The gun takes the weakest car in front of it, also while the bot drives after someone else.
func _test_marks() -> void:
	var bot := _make_bot("magpie", Transform3D(Basis.IDENTITY, FLOOR + Vector3(0.0, 0.2, 40.0)), "insane")
	bot.freeze = true
	var cars: Array[Car] = []
	for place: Vector3 in [Vector3(-9.0, 0.2, 5.0), Vector3(9.0, 0.2, 5.0), Vector3(30.0, 0.2, 40.0)]:
		var car := _make_car(Transform3D(Basis.IDENTITY, FLOOR + place), Script_.new())
		car.freeze = true
		cars.append(car)
	cars[1].health.hp = 40.0
	cars[2].health.hp = 10.0
	await _wait(0.5)
	var marks: BotMarks = (bot.driver as BotDriver).marks
	_check("a bot shoots at the weakest car in front of its gun", marks.pick(0.0).car == cars[1])
	marks._held = 0.0
	cars[0].health.hp = 30.0
	(bot.driver as BotDriver).senses.known[cars[0]].health = 0.3
	var stays := marks.pick(0.1).car == cars[1]
	_check("it stays with one car for a second, and then takes the weaker one", stays and marks.pick(1.0).car == cars[0])
	cars[0].health.protection = 5.0
	_check("it leaves a protected car alone", marks.pick(0.0).car == cars[1])
	cars[1].health.protection = 0.0
	var brain: BotBrain = (bot.driver as BotDriver).brain
	brain.action = BotBrain.Action.FLEE
	var hp := cars[1].health.hp
	for i in 60 * 3:
		brain.action = BotBrain.Action.FLEE
		brain._hold = 5.0
		bot.ability.charge = 0.0
		await get_tree().physics_frame
	_check("it also shoots while it runs away", cars[1].health.hp < hp, "%.0f HP left" % cars[1].health.hp)
	for car: Car in cars + [bot]:
		car.free()


## Between two rows of containers it has one plan: push on, race to the end, or back out.
func _test_lane() -> void:
	var at := FLOOR + Vector3(-300.0, 0.0, 0.0)
	var rows: Array = []
	for i in 7:
		for side: float in [-1.0, 1.0]:
			rows.append(Transform3D(Basis(Vector3.UP, PI / 2.0), at + Vector3(side * 5.0, 0.0, i * 6.2 - 18.6)))
	_arena.props.add("container0", rows)
	await _wait(0.1)
	var plans := {}
	var moved := {}
	for info: Array in [["slick", 1.0, -14.0, 100.0], ["slick", 0.2, -14.0, 100.0], ["raze", 1.0, -14.0, 100.0], ["slick", 1.0, 12.0, 100.0]]:
		var bot := _make_bot(info[0], Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.2, 0.0)), "hard")
		var enemy := _make_car(Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.2, info[2])), Script_.new())
		bot.health.immortal = true
		bot.health.hp = bot.health.max_hp * float(info[1])
		var seen := {}
		for i in 60 * 2:
			await get_tree().physics_frame
			bot.ability.charge = 0.0
			bot.health.hp = bot.health.max_hp * float(info[1])
			if (bot.driver as BotDriver).moves:
				seen[BotLane.Plan.keys()[(bot.driver as BotDriver).moves._lane.plan]] = true
		var key := "%s %d%% %s" % [info[0], info[1] * 100, "ahead" if info[2] < 0.0 else "behind"]
		plans[key] = seen
		moved[key] = at.z - bot.global_position.z
		bot.free()
		enemy.free()
	var ok: bool = plans["slick 100% ahead"].has("PUSH") and plans["slick 20% ahead"].has("LEAVE") and plans["raze 100% ahead"].has("RAM") and plans["slick 100% behind"].has("RACE")
	_check("between two walls a bot has a plain plan", ok, str(plans))
	_check("it backs out when it is weak and races away from someone behind it", moved["slick 20% ahead"] < -6.0 and moved["slick 100% behind"] > 14.0, str(moved))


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
			# WARDEN stands still on purpose while it shoots.
			var moves := (car.driver as BotDriver).moves
			var stands := car.linear_velocity.length() < 1.0 and not (moves and moves.is_sniping())
			still[car] = still.get(car, 0.0) + 1.0 / 60.0 if stands else 0.0
			longest = maxf(longest, still[car])
			if (car.driver as BotDriver).brain:
				actions[(car.driver as BotDriver).brain.action] = true
	_check("four bots fight for a minute without getting stuck", longest < 5.0 and hurt[0] > 80.0 and actions.size() >= 4, "longest stop %.1f s, %.0f damage, %d kinds of action" % [longest, hurt[0], actions.size()])
	for car in cars:
		car.free()
	field.free()
