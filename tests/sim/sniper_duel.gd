extends TestBase
## WARDEN alone against RAZE, on many places of Sunset Docks. It shows how well WARDEN keeps its distance.
## Usage: godot --headless --path . --fixed-fps 60 res://tests/sim/sniper_duel.tscn -- duels=40 seed=7 charge=1
## With charge=1 WARDEN starts with its Sky Strike ready.

const START := 62.0  ## Metres between both cars.
const SECONDS := 20
const RUSH := 6  ## Seconds that count as the first rush.
const CLOSE := 28.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var options := {"duels": 40.0, "seed": 7.0, "charge": 0.0}
	for word in OS.get_cmdline_user_args():
		options[word.get_slice("=", 0)] = float(word.get_slice("=", 1))
	_map = "res://data/maps/sunset_docks.json"
	Controls.register()
	await _build_world()
	seed(int(options["seed"]))
	var close := 0
	var taken := [0.0]
	var dealt := [0.0]
	var nearest := PackedFloat32Array()
	while nearest.size() < int(options["duels"]):
		var here := Vector3(randf_range(-105.0, 105.0), 0.4, randf_range(-105.0, 105.0))
		var there := here + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * START
		if maxf(absf(there.x), absf(there.z)) > 105.0 or not _arena.routes.is_free(here) or not _arena.routes.is_open(here, there):
			continue
		var sniper := _enter("warden", here, there, taken)
		var hunter := _enter("raze", there, here, dealt)
		sniper.ability.charge = options["charge"]
		var least := INF
		for step in 60 * SECONDS:
			await get_tree().physics_frame
			var gap := sniper.global_position.distance_to(hunter.global_position)
			if step < 60 * RUSH:
				least = minf(least, gap)
			close += int(gap < CLOSE)
		nearest.append(least)
		sniper.free()
		hunter.free()
	nearest.sort()
	var count := nearest.size()
	print("RAZE within %d m: %.0f%% of the time. Nearest in the first %d s: %.0f m in the middle of all duels. Damage taken %.0f, dealt %.0f per duel" % [CLOSE, 100.0 * close / (count * 60.0 * SECONDS), RUSH, nearest[count / 2], taken[0] / count, dealt[0] / count])
	get_tree().quit()


func _enter(id: String, at: Vector3, towards: Vector3, damage: Array) -> Car:
	var car := _make_car(Transform3D(Basis.looking_at(BotMoves.flat(towards - at)), at), BotDriver.new(id, "insane", null, _arena.routes), Bots.info(id)["car"])
	car.health.immortal = true
	car.health.damaged.connect(func(amount: float, _attacker: Car) -> void: damage[0] += amount)
	return car
