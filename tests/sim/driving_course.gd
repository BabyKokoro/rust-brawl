extends TestBase
## Times every car on a drive from pad to pad on Sunset Docks, once for each difficulty.
## Usage: godot --headless --path . --fixed-fps 60 res://tests/sim/driving_course.tscn -- stops=12 rounds=2

const LIMIT := 45.0  ## Seconds for one stop.


## Drives to one place after another.
class Tourist extends Driver:
	var pilot := Pilot.new()
	var goal := Vector3.ZERO
	func drive(car: Car, input: DriverInput, delta: float) -> void:
		pilot.drive_to(car, input, goal, delta)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var options := {"stops": 12.0, "rounds": 2.0}
	for word in OS.get_cmdline_user_args():
		options[word.get_slice("=", 0)] = float(word.get_slice("=", 1))
	_map = "res://data/maps/sunset_docks.json"
	Controls.register()
	await _build_world()
	for level: String in Bots.levels():
		var total := {"time": 0.0, "way": 0.0, "crashes": 0, "backs": 0, "falls": 0, "late": 0, "drift": 0.0}
		for id: String in ["ember", "ironhorn", "stinger", "talon"]:
			for lap in int(options["rounds"]):
				await _drive(id, level, int(options["stops"]), lap, total)
		print("%-7s %4.0f s  %3.0f km/h  crashes %d  backed up %d  in the water %d  gave up %d  drifting %.0f%%" % [level, total["time"], total["way"] / total["time"] * Car.KMH, total["crashes"], total["backs"], total["falls"], total["late"], 100.0 * total["drift"] / total["time"]])
	get_tree().quit()


func _drive(id: String, level: String, stops: int, lap: int, total: Dictionary) -> void:
	seed(100 + lap)
	var pads: Array = _arena.map["items"].filter(func(pad: Array) -> bool: return pad.size() < 4)
	pads.shuffle()
	var driver := Tourist.new()
	driver.pilot.routes = _arena.routes
	driver.pilot.train(Bots.levels()[level].get("driving", {}))
	var car := _make_car(_arena.spawns[lap % _arena.spawns.size()].translated(Vector3.UP * 0.4), driver, id)
	car.health.immortal = true
	for i in stops:
		driver.goal = Vector3(pads[i % pads.size()][0], 0.0, pads[i % pads.size()][1])
		var time := 0.0
		var tries := 0
		var before := car.linear_velocity
		var was_wet := false
		while time < LIMIT and Vector2(car.global_position.x - driver.goal.x, car.global_position.z - driver.goal.z).length() > 3.0:
			await get_tree().physics_frame
			time += 1.0 / 60.0
			total["way"] += car.linear_velocity.length() / 60.0
			total["drift"] += int(car.drifting) / 60.0
			var lost := Vector2(before.x - car.linear_velocity.x, before.z - car.linear_velocity.z).length()
			total["crashes"] += int(lost > 3.5 and car.global_position.y > -0.5)
			before = car.linear_velocity
			total["backs"] += int(driver.pilot.tries > tries)
			tries = driver.pilot.tries
			var wet := car.global_position.y < -1.0
			total["falls"] += int(wet and not was_wet)
			was_wet = wet
		if time >= LIMIT:
			print("   %s %s did not reach %s, stopped at %s" % [level, id, driver.goal, car.global_position.round()])
		total["time"] += time
		total["late"] += int(time >= LIMIT)
	car.free()
