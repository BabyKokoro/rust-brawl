extends TestBase
## How bots fight one car: whom they pick, how WARDEN and RAZE move, and the mines they remember.


func run() -> void:
	await _test_marks()
	await _test_sniper()
	await _test_meeting_point()
	await _test_mines()
	await _test_mined_item()


func _bot(id: String, at: Vector3, level := "normal") -> Car:
	return _make_car(Transform3D(Basis.IDENTITY, FLOOR + at), BotDriver.new(id, level, null, null), Bots.info(id)["car"])


func _still_car(at: Vector3, id := "ember") -> Car:
	var car := _make_car(Transform3D(Basis.IDENTITY, FLOOR + at), Script_.new(), id)
	car.health.immortal = true
	return car


## A full TALON has less HP than a damaged IRONHORN, but it is not the weaker one.
func _test_marks() -> void:
	var bot := _bot("magpie", Vector3(0.0, 0.2, 40.0))
	bot.freeze = true
	var full := _still_car(Vector3(-8.0, 0.2, 5.0), "talon")
	var damaged := _still_car(Vector3(8.0, 0.2, 5.0), "ironhorn")
	damaged.health.hp = damaged.health.max_hp * 0.8
	await _wait(0.5)
	_check("a bot picks its mark by the share of HP that is left", damaged.health.hp > full.health.hp and (bot.driver as BotDriver).marks.pick(2.0).car == damaged)
	for car: Car in [bot, full, damaged]:
		car.free()


## It stands and shoots, waits when the target is gone, and leaves when somebody is really close.
func _test_sniper() -> void:
	var bot := _bot("warden", Vector3(0.0, 0.2, 60.0))
	var target := _still_car(Vector3.UP * 0.2)
	var shots := [0]
	bot.gun.fired.connect(func(_from: Vector3, _to: Vector3, _hit: Dictionary) -> void: shots[0] += 1)
	await _wait(2.0)
	var home := bot.global_position
	await _wait(6.0)
	var moved := bot.global_position.distance_to(home)
	_check("WARDEN stands still and keeps shooting", moved < 3.0 and shots[0] >= 3, "%.1f m, %d shots" % [moved, shots[0]])
	var driver: BotDriver = bot.driver
	var fight := driver.moves._fight
	var seen := BotSenses.Sighting.new()
	seen.car = target
	seen.place = target.global_position
	seen.age = 1.0
	fight.update(0.1)
	fight.drive(seen, 0.1)
	var waits := fight.stands
	fight.update(0.1)
	fight.drive(seen, 5.0)
	_check("it watches the corner for a moment, and then takes another place instead of chasing", waits and not fight.stands and fight._perch.is_moving())
	fight._perch.reset()
	target.global_position = bot.global_position + Vector3(0.0, 0.0, -16.0)
	home = bot.global_position
	await _wait(3.0)
	_check("it leaves when somebody is close", bot.global_position.distance_to(home) > 12.0, "%.0f m" % bot.global_position.distance_to(home))
	bot.free()
	target.free()


func _test_meeting_point() -> void:
	var bot := _bot("raze", Vector3(0.0, 0.2, 40.0))
	var target := _still_car(Vector3.UP * 0.2)
	await _wait(0.1)
	var fight := (bot.driver as BotDriver).moves._fight
	var seen := BotSenses.Sighting.new()
	seen.car = target
	seen.place = target.global_position
	seen.velocity = Vector3(12.0, 0.0, 0.0)
	var at := fight.meeting_point(seen)
	var speed := bot.data.top_speed / Car.KMH * 0.8
	var mine := BotMoves.far(bot, at) / speed
	var other := at.distance_to(seen.place) / 12.0
	_check("RAZE drives to the place where both cars meet", at.x > seen.place.x + 10.0 and absf(mine - other) < 0.05, "%.1f s and %.1f s" % [mine, other])
	seen.velocity = Vector3.ZERO
	_check("a car that stands still is simply where it is", fight.meeting_point(seen).distance_to(seen.place) < 0.1)
	bot.free()
	target.free()


func _lay_mine(owner_car: Car, at: Vector3) -> Mine:
	var mine := Mine.new(owner_car)
	_world.add_child(mine)
	mine.global_position = FLOOR + at
	mine._drift = Vector3.ZERO
	mine.age = 2.0
	return mine


## The pilot of a bot, without anything else a bot does.
class MineDriver extends Driver:
	var pilot := Pilot.new()
	var goal: Vector3

	func drive(car: Car, input: DriverInput, delta: float) -> void:
		pilot.drive_to(car, input, goal, delta)
		pilot.keep_off_dangers(car, input)


## Drives past mines on its line, forwards and in reverse.
func _test_mines() -> void:
	var stranger := _still_car(Vector3(200.0, 0.2, 200.0))
	var bot := _bot("magpie", Vector3(0.0, 0.2, 70.0), "insane")
	var driver: BotDriver = bot.driver
	await _wait(0.1)
	var other := _lay_mine(stranger, Vector3(0.0, 0.4, 30.0))
	var own := _lay_mine(bot, Vector3(0.0, 0.4, 76.0))
	await _wait(0.3)
	_check("a bot remembers mines it sees, and its own behind its back", driver.senses.mines.size() == 2)
	bot.driver = Script_.new()
	var input := DriverInput.new()
	bot.linear_velocity = Vector3(0.0, 0.0, 6.0)
	input.throttle = -1.0
	await get_tree().physics_frame
	driver.pilot.dangers = driver.senses.mines
	driver.pilot.keep_off_dangers(bot, input)
	_check("it does not roll back over its own mine", input.brake or absf(input.steer) > 0.1, "steer %.1f, brake %s" % [input.steer, input.brake])
	own.free()
	bot.free()
	await _wait(0.1)
	var worst := INF
	for id: String in ["ember", "ironhorn", "stinger", "talon"]:
		var runner := MineDriver.new()
		runner.goal = FLOOR + Vector3(0.0, 0.0, -90.0)
		runner.pilot.dangers = PackedVector3Array([other.global_position])
		var car := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(0.5, 0.2, 80.0)), runner, id)
		car.linear_velocity = Vector3(0.0, 0.0, -20.0)
		for i in 60 * 4:
			await get_tree().physics_frame
			worst = minf(worst, other._distance_to(car) if is_instance_valid(other) else 0.0)
		car.free()
	_check("every car drives around a mine on its way at full speed", worst > float(Items.info("mine")["trigger_radius"]) and is_instance_valid(other), "%.1f m beside it" % worst)
	if is_instance_valid(other):
		other.free()
	stranger.free()
	var careless := BotSenses.new(null, 0.0)
	_check("a careless driver may overlook the mine of somebody else", careless._mine_care == 0.0 and float(Bots.levels()["easy"]["mine_memory"]) < 0.7 and float(Bots.info("raze")["mine_care"]) < 0.8)


func _test_mined_item() -> void:
	var field := ItemField.new([[FLOOR.x, FLOOR.z, 0.0]])
	_world.add_child(field)
	field.set_physics_process(false)
	field.places[0].kind = "heavy_rocket"
	var bot := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(0.0, 0.2, 40.0)), BotDriver.new("magpie", "hard", field, null))
	await _wait(0.4)
	var brain := (bot.driver as BotDriver).brain
	var before := brain._worth(field.places[0])
	(bot.driver as BotDriver).senses.mines = PackedVector3Array([FLOOR + Vector3(1.0, 0.3, 0.0)])
	_check("an item with a mine beside it is not worth it", before > 0.0 and brain._worth(field.places[0]) == 0.0)
	bot.free()
	field.free()
