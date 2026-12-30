extends Node
## Lets the four bots fight without anyone watching, and prints how they did.
## With level=mixed every bot gets another difficulty in every match, to compare the difficulties.
## Usage: godot --headless --path . --fixed-fps 60 res://tests/sim/bot_sim.tscn -- matches=100 seconds=180 level=normal seed=1

const STILL_SPEED := 1.0

var _main: Node3D
var _stats: Dictionary = {}  ## Bot id to its numbers.
var _options := {"matches": 10.0, "seconds": 180.0, "level": "normal", "seed": 1.0}
var _still: Dictionary = {}
var _longest_still: float = 0.0
var _stuck: Array[String] = []
var _falls: Array[String] = []
var _by_level: Dictionary = {}  ## Difficulty to kills and deaths.
var _trail: Dictionary = {}
var _log := SimLog.new()


func _ready() -> void:
	for word in OS.get_cmdline_user_args():
		var pair := word.split("=")
		_options[pair[0]] = pair[1] if pair[0] == "level" else float(pair[1])
	Maps.chosen = "sunset_docks"
	Save.is_temporary = true
	seed(int(_options["seed"]))
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _main.loaded
	if _options["level"] != "mixed":
		Bots.difficulty = _options["level"]
	for id: String in Bots.ids():
		_stats[id] = {"wins": 0.0, "kills": 0, "deaths": 0, "damage": 0.0, "shots": 0, "hits": 0, "moves": 0, "items": 0, "falls": 0, "full": 0, "useless": 0, "jumps": 0, "used": {}, "ranges": PackedFloat32Array(), "actions": {}}
	get_tree().paused = false
	_main.menus.hide_all()
	MatchSetup.mode = "deathmatch"
	MatchSetup.duration = int(_options["seconds"]) + 60
	_main.items.taken.connect(func(place: ItemField.Place, car: Car, _kind: String) -> void:
		_add(car, "items")
		if place.height > 0.0:
			_add(car, "jumps"))
	_main.arena.water.splashed.connect(func(at: Vector3, _speed: float) -> void: _count_fall(at))
	for level: String in Bots.levels():
		_by_level[level] = [0, 0]
	for i in int(_options["matches"]):
		await _play(i)
	_report()
	get_tree().quit()


func _play(index: int) -> void:
	_main.session.stop()
	_main.session.start(Bots.ids(), false)
	_give_view_to(_main.session.rivals[0], index == 0)
	while not _main.session.is_running():
		await get_tree().physics_frame
	_still.clear()
	if _options["level"] == "mixed":
		for i in _main.session.rivals.size():
			var car: Car = _main.session.rivals[i]
			car.driver = BotDriver.new(Bots.ids()[i], Bots.levels().keys()[(i + index) % 4], _main.items, _main.arena.routes)
	for car: Car in _main.session.rivals:
		car.gun.fired.connect(func(_from: Vector3, _to: Vector3, hit: Dictionary) -> void:
			_add(car, "shots")
			if not hit.is_empty() and hit.collider is Car:
				_add(car, "hits"))
		car.slot.launched.connect(func(shot: Node3D) -> void:
			var used: Dictionary = _stats[_id(car)]["used"]
			used[shot.kind] = used.get(shot.kind, 0) + 1)
		car.ability.started.connect(func() -> void: _add(car, "moves"))
		car.health.damaged.connect(func(amount: float, attacker: Car) -> void:
			if attacker and attacker != car:
				_add(attacker, "damage", amount))
	_log.start_match(_main.session.rivals)
	for second in int(_options["seconds"]):
		for i in 60:
			await get_tree().physics_frame
			_watch(1.0 / 60.0)
		for car: Car in _main.session.rivals:
			var target := (car.driver as BotDriver).brain.target
			if target and target.age < 0.3 and (car.driver as BotDriver).brain.action == BotBrain.Action.FIGHT:
				_stats[_id(car)]["ranges"].append(car.global_position.distance_to(target.place))
			var actions: Dictionary = _stats[_id(car)]["actions"]
			var name: String = BotBrain.Action.keys()[(car.driver as BotDriver).brain.action]
			actions[name] = actions.get(name, 0) + 1
			if car.slot.is_full():
				_add(car, "full")
				_add(car, "useless", int(_drives_to_weapon(car)))
	var most := 0
	var winners: Array[Car] = []
	for car: Car in _main.session.rivals:
		var line: Tally.Line = _main.session.tally.of(car)
		var kills := line.kills
		_add(car, "kills", kills)
		var tally: Array = _by_level[Bots.levels().find_key((car.driver as BotDriver).level)]
		tally[0] += kills
		tally[1] += line.deaths
		_add(car, "deaths", line.deaths)
		if kills > most:
			most = kills
			winners.clear()
		if kills == most and most > 0:
			winners.append(car)
	for car in winners:
		_add(car, "wins", 1.0 / winners.size())


## With all slots taken a weapon pad is no place to go.
func _drives_to_weapon(car: Car) -> bool:
	var goal := (car.driver as BotDriver).moves.goal
	return _main.items.places.any(func(place: ItemField.Place) -> bool:
		return place.at.distance_to(goal) < 1.0 and place.kind != "" and Items.is_weapon(place.kind))


## The game always has a player. Here a bot takes over the camera, and the player's car leaves.
func _give_view_to(car: Car, is_first: bool) -> void:
	var old: Car = _main.player
	if is_first:
		_main._car_audio.free()
		_main._car_audio = null
	_main.player = car
	_main._view.player = car
	_main.camera.follow(car)
	if is_first:
		_main.remove_car(old)


func _watch(delta: float) -> void:
	_log.watch(delta)
	for car: Car in _main.session.rivals:
		# WARDEN stands still on purpose while it shoots.
		var stands := car.health.alive and car.linear_velocity.length() < STILL_SPEED and not (car.driver as BotDriver).moves.is_sniping()
		_still[car] = _still.get(car, 0.0) + delta if stands else 0.0
		if _still[car] > 5.0 and _still[car] - delta <= 5.0:
			var brain: BotBrain = (car.driver as BotDriver).brain
			_stuck.append("%s at %s, %s, goal %s, tries %d" % [car.title, car.global_position.round(), BotBrain.Action.keys()[brain.action], (car.driver as BotDriver).moves.goal.round(), (car.driver as BotDriver).pilot.tries])
		if Engine.get_physics_frames() % 15 == 0 and car.global_position.y > -0.5:
			var pilot := (car.driver as BotDriver).pilot
			_trail[car] = ("%s [%s %d,%d %dkmh h%.1f r%.0f t%.0f]" % [_trail.get(car, ""), "B" if pilot.mode == Pilot.Mode.BACK else "D", car.global_position.x, car.global_position.z, car.speed_kmh(), pilot._heading, pilot._room, car.input.throttle]).right(170)
		_longest_still = maxf(_longest_still, _still[car])


func _count_fall(at: Vector3) -> void:
	for car: Car in _main.session.rivals:
		if Vector2(car.global_position.x - at.x, car.global_position.z - at.z).length() < 1.0:
			_add(car, "falls")
			var driver := car.driver as BotDriver
			_falls.append("%s at %s, %s%s, goal %s, %d km/h %s" % [car.title, at.round(), BotBrain.Action.keys()[driver.brain.action], " pushed" if car.health.recently_attacked() else "", driver.moves.goal.round(), car.linear_velocity.length() * Car.KMH, (" dodging" if driver.dodge._left > 0.0 else "") + " " + _trail.get(car, "")])


func _id(car: Car) -> String:
	return (car.driver as BotDriver).id


func _add(car: Car, key: String, amount: Variant = 1) -> void:
	if is_instance_valid(car) and car.driver is BotDriver:
		_stats[_id(car)][key] += amount


func _report() -> void:
	var matches: float = _options["matches"]
	print("%d matches of %d seconds, %s" % [matches, _options["seconds"], _options["level"]])
	for id: String in _stats:
		var row: Dictionary = _stats[id]
		print("%-7s wins %3.0f%%  kills %.1f  deaths %.1f  damage %3.0f  hits %2.0f%%  moves %.1f  items %.1f  falls %.2f" % [id, row["wins"] / matches * 100.0, row["kills"] / matches, row["deaths"] / matches, row["damage"] / matches, 100.0 * row["hits"] / maxf(row["shots"], 1.0), row["moves"] / matches, row["items"] / matches, row["falls"] / matches])
		var seconds: float = matches * _options["seconds"]
		print("        both slots taken %.0f%% of the time, and %.1f%% on the way to a weapon anyway. In the air: %d. Used: %s" % [100.0 * row["full"] / seconds, 100.0 * row["useless"] / seconds, row["jumps"], row["used"]])
		var total := 0.0
		var ranges: PackedFloat32Array = row["ranges"]
		ranges.sort()
		print("        fights from %.0f m, half of the time between %.0f and %.0f m" % [ranges[ranges.size() / 2], ranges[ranges.size() / 4], ranges[ranges.size() * 3 / 4]])
		for name: String in row["actions"]:
			total += row["actions"][name]
		print("        " + ", ".join(row["actions"].keys().map(func(name: String) -> String: return "%s %.0f%%" % [name.to_lower(), 100.0 * row["actions"][name] / total])))
	if _options["level"] == "mixed":
		for level: String in _by_level:
			print("%-7s kills %.2f  deaths %.2f" % [level, _by_level[level][0] / matches, _by_level[level][1] / matches])
	_log.report()
	print("longest stop %.1f s, stops over 5 s: %d" % [_longest_still, _stuck.size()])
	for line in _stuck.slice(0, 25) + _falls.slice(0, 40):
		print("   " + line)
