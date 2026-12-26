extends TestBase
## The numbers in data/ and the formulas that use them.

## Runs every automated test without a screen.
## Usage: godot --headless --path . --fixed-fps 60 res://tests/run_tests.tscn

const EMBER := "res://data/cars/ember.tres"


func run() -> void:
	_test_data()
	_test_turbo()
	_test_fps_math()
	_test_combat_math()


func _test_data() -> void:
	var data: CarData = load(EMBER)
	_check("car data is valid", data.validate().is_empty(), ", ".join(data.validate()))
	_check("EMBER matches the design", data.max_hp == 100 and is_equal_approx(data.top_speed, 110.0) and is_equal_approx(data.turbo_speed, 145.0))
	var broken: CarData = data.duplicate()
	broken.turbo_speed = 50.0
	_check("bad car data is reported", broken.validate().size() == 1)
	var map: Dictionary = _read_map()
	var props: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/props.json"))
	var unknown := 0
	var outside := 0
	for prop: Array in map["props"]:
		unknown += 0 if props.has(prop[0]) else 1
		outside += 1 if maxf(absf(prop[1]), absf(prop[3])) > map["half_size"] else 0
	_check("arena uses known props inside the map", unknown == 0 and outside == 0, "%d props" % map["props"].size())
	_check("arena has at least 8 spawns", map["spawns"].size() >= 8)
	var spawn_gap := _closest(map["spawns"], map["props"])
	_check("spawns are clear of obstacles", spawn_gap > 3.0, "%.1f m" % spawn_gap)
	var road_gap := _closest(map["loop_path"], map["props"])
	_check("test road is clear of obstacles", road_gap > 3.0, "%.1f m" % road_gap)
	var sounds: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/impact_sounds.json"))
	var missing := PackedStringArray()
	for surface: String in sounds:
		for file: String in sounds[surface]:
			if not ResourceLoader.exists("res://assets/audio/" + file):
				missing.append(file)
	for kind: String in props:
		if not sounds.has(props[kind]["surface"]):
			missing.append(kind)
	_check("every surface has a sound", missing.is_empty() and sounds.has("car"), ", ".join(missing))
	var levels: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/graphics.json"))
	_check("three graphics levels", levels.has_all(["low", "medium", "high"]))


func _test_turbo() -> void:
	var data: CarData = load(EMBER)
	var turbo := Turbo.new()
	var time := 0.0
	while turbo.charge > 0.0 and time < 10.0:
		turbo.update(data, true, false, 0.01)
		time += 0.01
	_check("turbo lasts 3 seconds", absf(time - 3.0) < 0.05, "%.2f s" % time)
	turbo.update(data, true, false, 0.01)
	_check("empty turbo switches off", not turbo.active)
	var normal := _refill_time(data, false)
	var drifting := _refill_time(data, true)
	_check("turbo refills in 8 seconds", absf(normal - 8.0) < 0.1, "%.2f s" % normal)
	_check("drifting refills twice as fast", absf(drifting - 4.0) < 0.1, "%.2f s" % drifting)


func _refill_time(data: CarData, drifting: bool) -> float:
	var turbo := Turbo.new()
	turbo.charge = 0.0
	var time := 0.0
	while turbo.charge < 1.0 and time < 20.0:
		turbo.update(data, false, drifting, 0.01)
		time += 0.01
	return time


func _test_fps_math() -> void:
	var frames := PackedFloat32Array()
	for i in 99:
		frames.append(0.02)
	frames.append(0.1)
	var stats := FpsTest.measure(frames)
	_check("FPS average and slowest frames", absf(stats.x - 48.08) < 0.1 and absf(stats.y - 10.0) < 0.1, "%.1f / %.1f" % [stats.x, stats.y])


func _test_combat_math() -> void:
	var gun: WeaponData = load("res://data/weapons/machine_gun.tres")
	_check("weapon data is valid", gun.validate().is_empty(), ", ".join(gun.validate()))
	_check("Machine Gun matches the design", is_equal_approx(gun.damage * gun.fire_rate, 10.0) and is_equal_approx(gun.max_range, 60.0) and is_equal_approx(gun.aim_limit, 30.0))
	var data: CarData = load(EMBER).duplicate()
	data.armor = 0.15
	var health := CarHealth.new(data)
	_check("armor cuts 20 damage to 17", is_equal_approx(health.take(20.0, null), 17.0) and is_equal_approx(health.hp, 83.0))
	_check("ram damage follows the formula", is_equal_approx(CarHealth.ram_damage(100.0, 1.0, 1.4), 21.0) and CarHealth.ram_damage(35.0, 1.0, 1.0) == 0.0 and is_equal_approx(CarHealth.ram_damage(400.0, 1.0, 1.0), 30.0))
	health.reset(2.0)
	_check("a returning car is protected", health.take(50.0, null) == 0.0)
	health.update(2.1)
	health.take(500.0, null)
	_check("a car without HP is destroyed once", not health.alive and health.hp == 0.0 and health.take(5.0, null) == 0.0)
	var sounds: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/combat_sounds.json"))
	var missing := PackedStringArray()
	for name: String in sounds:
		for file: String in sounds[name]["files"]:
			if not ResourceLoader.exists("res://assets/audio/" + file):
				missing.append(file)
	_check("every combat sound exists", missing.is_empty(), ", ".join(missing))
	var map: Dictionary = _read_map()
	var spots := []
	for target: Dictionary in Rules.read("practice")["targets"][map["id"]]:
		spots.append(target["at"])
	_check("practice targets stand in free places", _closest(spots, map["props"]) > 1.6, "%.1f m" % _closest(spots, map["props"]))
