extends TestBase
## Four bots fight on Sunset Docks without pictures and sounds, and every place they pass goes into one number.
## Tidying the code must not change that number. Any change to how the game plays does.
## Usage: godot --headless --path . --fixed-fps 60 res://tests/sim/fingerprint.tscn -- seconds=90 fights=4

const STEP := 6  ## Physics steps from one look to the next.


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var options := {"seconds": 90, "fights": 4}
	for word in OS.get_cmdline_user_args():
		options[word.get_slice("=", 0)] = int(word.get_slice("=", 1))
	_map = "res://data/maps/sunset_docks.json"
	Controls.register()
	await _build_world()
	for i: int in options["fights"]:
		seed(1000 + i)
		var level: String = Bots.levels().keys()[3 - i % 4]
		print("%-7s %s" % [level, await _fight(level, options["seconds"])])
	get_tree().quit()


func _fight(level: String, seconds: int) -> String:
	_arena.props.restore()
	var field := ItemField.new(_arena.map["items"])
	_world.add_child(field)
	field.luck.seed = 7
	field.start()
	var cars: Array[Car] = []
	var deaths := [0]
	for i in Bots.ids().size():
		var id: String = Bots.ids()[i]
		var spawn := _arena.spawns[i].translated(Vector3.UP * 0.4)
		var car := _make_car(spawn, BotDriver.new(id, level, field, _arena.routes), Bots.info(id)["car"])
		car.health.destroyed.connect(func(_attacker: Car) -> void:
			deaths[0] += 1
			car.revive.call_deferred(spawn))
		cars.append(car)
	var sum := 0
	for step in seconds * 60:
		await get_tree().physics_frame
		if step % STEP == 0:
			for car in cars:
				sum = hash([sum, car.global_position, car.linear_velocity, car.health.hp, car.gun.yaw, car.ability.charge, car.slot.kind])
	for car in cars:
		car.free()
	field.free()
	for group: StringName in [&"mines", &"missiles", &"ground_dangers"]:
		get_tree().call_group(group, &"free")
	return "%d, %d destroyed" % [sum, deaths[0]]
