extends TestBase
## How bots deal with two items: which one they use, when they stop collecting, and the item in the air.


const MISSED := -1.0
const FELL := -2.0


func run() -> void:
	_test_ramps()
	await _test_jump()
	await _test_choice()
	await _test_full()


func _air_place(field: ItemField) -> ItemField.Place:
	return field.places.filter(func(place: ItemField.Place) -> bool: return place.height > 0.0)[0]


func _test_ramps() -> void:
	var field := ItemField.new(_arena.map["items"])
	var routes := _arena.routes
	var jumps := routes.jumps_to(_air_place(field).at)
	var sound := jumps.all(func(jump: RouteMap.Jump) -> bool:
		return routes.is_free(jump.start) and not routes.is_void(jump.start) and jump.start.distance_to(jump.foot) >= RouteMap.SHORTEST_RUN)
	_check("the item in the air has ramps with a free run-up", jumps.size() >= 2 and sound, "%d ramps" % jumps.size())
	_check("a pad on the ground needs no ramp", field.places.filter(func(place: ItemField.Place) -> bool: return place.height == 0.0 and not routes.jumps_to(place.at).is_empty()).size() < 3)
	field.free()


## Every bot from several places: it takes the item in the air and does not land in the water.
## About 1 try in 150 keeps missing the ramp, so two of the twenty may have another go.
func _test_jump() -> void:
	var failed := PackedStringArray()
	var slowest := 0.0
	var second_tries := 2
	var starts: Array[Vector3] = [Vector3(20.0, 0.3, 60.0), Vector3(69.0, 0.3, 20.0), Vector3(105.0, 0.3, 100.0), Vector3(40.0, 0.3, 100.0), Vector3(100.0, 0.3, 35.0)]
	for id: String in Bots.ids():
		for start in starts:
			var time := await _jump(id, start)
			if time == MISSED and second_tries > 0:
				second_tries -= 1
				time = await _jump(id, start)
			if time < 0.0:
				failed.append("%s from %s: %s" % [id, start.round(), "fell" if time == FELL else "missed"])
			slowest = maxf(slowest, time)
	_check("every bot jumps for the item in the air", failed.is_empty(), ", ".join(failed) if failed else "slowest %.0f s, %d second tries" % [slowest, 2 - second_tries])


## The seconds until the bot has the item in the air, or MISSED or FELL.
func _jump(id: String, start: Vector3) -> float:
	var field := ItemField.new(_arena.map["items"])
	_world.add_child(field)
	var place := _air_place(field)
	field.set_physics_process(true)
	for other in field.places:
		other.wait = 999.0
	place.kind = "heavy_rocket"
	var bot := _make_car(Transform3D(Basis(Vector3.UP, randf() * TAU), start), BotDriver.new(id, "normal", field, _arena.routes), Bots.info(id)["car"])
	var driver: BotDriver = bot.driver
	var time := 0.0
	var lowest := INF
	var after := 0.0
	while time < 35.0 and after < 4.0:
		await get_tree().physics_frame
		time += 1.0 / 60.0
		lowest = minf(lowest, bot.global_position.y)
		if place.kind != "":
			# It has seen the item, as from any place with a view of the yard.
			driver.senses.items[place] = {"kind": place.kind, "age": 0.0, "empty_for": 0.0}
			# RAZE hardly cares for items, but he has to be able to.
			driver.brain._go_for(place)
		else:
			after += 1.0 / 60.0
	var is_taken := place.kind == ""
	bot.free()
	field.free()
	if lowest < -1.0:
		return FELL
	return time - after if is_taken else MISSED


func _sighting(car: Car, speed: float) -> BotSenses.Sighting:
	var seen := BotSenses.Sighting.new()
	seen.car = car
	seen.place = car.global_position
	seen.velocity = Vector3(speed, 0.0, 0.0)
	seen.age = 0.0
	return seen


func _test_choice() -> void:
	var bot := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(0.0, 0.3, 0.0)), BotDriver.new("raze", "normal", null, null), "ironhorn")
	var other := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(0.0, 0.3, -18.0)), Script_.new())
	await _wait(0.1)
	var driver: BotDriver = bot.driver
	bot.driver = Script_.new()
	var tricks := driver.tricks
	bot.slot.take("homing_missile")
	bot.slot.take("heavy_rocket")
	var near := tricks._best_item(_sighting(other, 20.0))
	other.global_position = FLOOR + Vector3(0.0, 0.3, -42.0)
	var far_fast := tricks._best_item(_sighting(other, 20.0))
	var far_slow := tricks._best_item(_sighting(other, 2.0))
	_check("a bot takes the rocket for a close or slow car, and missiles for a fast one far away", near == "heavy_rocket" and far_slow == "heavy_rocket" and far_fast == "homing_missile", "%s %s %s" % [near, far_slow, far_fast])
	bot.slot.clear()
	bot.slot.take("heavy_rocket")
	bot.slot.take("mine")
	bot.linear_velocity = Vector3(0.0, 0.0, -14.0)
	other.global_position = bot.global_position + Vector3(0.0, 0.0, 14.0)
	driver.senses.known = {other: _sighting(other, 0.0)}
	var followed := tricks._best_item(null)
	var input := DriverInput.new()
	tricks._wait = 0.0
	tricks._use_slot(input, null, 1.0 / 60.0)
	_check("a mine for a car that follows, and the wheel turns to it first", followed == "mine" and input.next_item and not input.fire_slot)
	bot.free()
	other.free()


## With both slots taken a bot leaves the weapons alone, on every way of choosing a goal.
func _test_full() -> void:
	var field := ItemField.new(_arena.map["items"])
	_world.add_child(field)
	field.set_physics_process(false)
	var bot := _make_car(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.3, 90.0)), BotDriver.new("magpie", "hard", field, _arena.routes))
	await _wait(0.1)
	var driver: BotDriver = bot.driver
	bot.driver = Script_.new()
	for place in field.places:
		place.kind = "homing_missile"
		driver.senses.items[place] = {"kind": place.kind, "age": 0.0, "empty_for": 0.0}
	bot.slot.take("mine")
	var one := driver.brain.items.best(field)
	bot.slot.take("mine")
	var two := driver.brain.items.best(field)
	_check("a bot with one item still wants a second one, and with two it wants none", one != null and two == null)
	var at_pads := 0
	for i in 200:
		driver.moves._roam.reset()
		var goal := driver.moves._roam.next(0.0)
		at_pads += int(field.places.any(func(place: ItemField.Place) -> bool: return place.at.distance_to(goal) < 2.0))
	_check("it does not drive from pad to pad then", at_pads == 0, "%d of 200" % at_pads)
	driver.senses.items[field.places[4]]["kind"] = "repair_kit"
	bot.health.hp *= 0.5
	_check("but a repair kit is still welcome", driver.brain.items.best(field) == field.places[4])
	bot.free()
	field.free()
