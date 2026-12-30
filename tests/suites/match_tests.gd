extends TestBase
## Matches from the setup to the result, driving and watching, on the real game.

var _game: Node
var _fight: Match


func run() -> void:
	_test_setup()
	_test_tally()
	_test_auto_scale()
	_world.free()
	Maps.chosen = "sunset_docks"
	_game = load("res://scenes/main.tscn").instantiate()
	add_child(_game)
	await _game.loaded
	_fight = _game.session
	await _test_screens()
	await _test_start()
	await _test_last_car()
	await _test_time_out()
	await _test_deathmatch()
	await _test_restart()
	await _test_watching()
	_game.queue_free()
	MatchSetup.mode = "last_car_standing"
	MatchSetup.is_ai = false
	MatchSetup.duration = 300
	MatchSetup.car_count = 4


func _test_setup() -> void:
	var wrong := PackedStringArray()
	for round_now in 60:
		MatchSetup.car_id = ["ember", "ironhorn", "stinger", "talon"].pick_random()
		MatchSetup.car_count = randi_range(2, 4)
		if randi() % 3 == 0:
			MatchSetup.shuffle()
		else:
			MatchSetup.swap_rival(randi() % (MatchSetup.car_count - 1))
		var list := MatchSetup.opponents()
		var cars := {MatchSetup.car_id: true}
		for id: String in list:
			cars[Bots.info(id)["car"]] = true
		if list.size() != MatchSetup.car_count - 1 or cars.size() != MatchSetup.car_count:
			wrong.append("%s with %s, %d cars" % [list, MatchSetup.car_id, MatchSetup.car_count])
	_check("no car drives twice in a match, whatever is chosen", wrong.is_empty(), ", ".join(wrong.slice(0, 3)))
	MatchSetup.car_count = 2
	MatchSetup.car_id = "ember"
	var before: String = MatchSetup.opponents()[0]
	var seen := {}
	for i in 3:
		MatchSetup.swap_rival(0)
		seen[MatchSetup.opponents()[0]] = true
	_check("changing a driver brings every other bot in turn", seen.size() == 3 and MatchSetup.opponents()[0] == before, ", ".join(seen.keys()))
	MatchSetup.mode = "team_deathmatch"
	_check("teams may use the same car", MatchSetup.rivals_free().size() == Bots.ids().size())
	MatchSetup.mode = "last_car_standing"
	_test_people()
	MatchSetup.car_count = 4
	var missing := PackedStringArray()
	for id: String in Bots.ids():
		if not ResourceLoader.exists("res://assets/ui/%s.png" % Bots.picture(id)) or not Bots.info(id).has("trait"):
			missing.append(id)
		for kind: String in ["win", "lose"]:
			if (Bots.info(id)["lines"].get(kind, []) as Array).size() < 3:
				missing.append("%s %s" % [id, kind])
	for id in Maps.IDS:
		if not ResourceLoader.exists("res://assets/ui/map_%s.webp" % id) or (Maps.arenas().has(id) and not ResourceLoader.exists("res://assets/ui/map_%s_view.webp" % id)):
			missing.append(id)
	_check("every bot and map has its picture, and bots have something to say at the end", missing.is_empty(), ", ".join(missing))


## Names, stories and the list of changes.
func _test_people() -> void:
	var missing := PackedStringArray()
	for id: String in Bots.ids():
		for key: String in ["real_name", "age", "country", "job", "story", "reason"]:
			if not Drivers.info(id).has(key):
				missing.append("%s %s" % [id, key])
		if not ResourceLoader.exists("res://assets/ui/driver_%s.webp" % id):
			missing.append("face of %s" % id)
	_check("every driver has a face, a country and a story", missing.is_empty(), ", ".join(missing))
	Save.forget_all()
	var names := [Drivers.player_name(), Drivers.clean_name("  baby <b>Kokoro!  "), Drivers.clean_name("A very long name indeed"), Drivers.clean_name("???")]
	_check("a name only has signs the game can draw, and is never empty", names == ["PLAYER", "BABY BKOKORO", "A VERY LONG", "PLAYER"], str(names))
	var newest: String = NewsScreen.versions()[0]["version"]
	var fresh := NewsScreen.has_news()
	Save.write("seen_version", "0.6.1")
	var after_update := NewsScreen.has_news()
	NewsScreen.mark_seen()
	_check("the changes are shown once after an update, and not to a new player", not fresh and after_update and not NewsScreen.has_news())
	_check("the newest entry is about this version", newest == ProjectSettings.get_setting("application/config/version"), newest)
	Save.write("name", "KOKORO")


## Only the numbers, without a map.
func _test_tally() -> void:
	var list: Array[Car] = []
	for i in 4:
		var car := _make_car(FLOOR_AT.translated(Vector3(i * 12.0, 0.0, 0.0)), Driver.new())
		car.title = "ABCD"[i]
		list.append(car)
	var a := list[0]
	var b := list[1]
	var c := list[2]
	var d := list[3]
	var tally := Tally.new()
	for car in list:
		tally.add(car)
	_check("an untouched Deathmatch is a draw", tally.winner() == null and tally.place_of(d) == 1)
	tally.time = 20.0
	tally.hurt(b, 30.0, c)
	tally.time = 22.0
	tally.hurt(b, 70.0, a)
	tally.hurt(b, 5.0, b)
	tally.wreck(b, a)
	_check("a wreck counts for the killer, the victim and the helper", tally.of(a).kills == 1 and tally.of(b).deaths == 1 and tally.of(c).assists == 1 and tally.of(a).assists == 0 and is_equal_approx(tally.of(a).damage, 70.0) and tally.of(b).damage == 0.0)
	tally.hurt(b, 10.0, c)
	tally.time = 40.0
	tally.wreck(b, b)
	_check("help from long ago and driving into the water give nothing", tally.of(c).assists == 1 and tally.of(b).kills == 0 and tally.of(b).deaths == 2)
	_check("the rival is the one who hurt you the most", tally.rival_of(b) == a and tally.rival_of(d) == null)
	tally.wreck(a, d)
	_check("equal kills: the one with fewer deaths wins", tally.winner() == d and tally.place_of(a) == 2, "place of A %d" % tally.place_of(a))
	tally.of(a).deaths = 0
	_check("equal kills and deaths are a draw", tally.winner() == null)
	var single := Tally.new()
	single.respawns = false
	for car in list:
		single.add(car)
	single.time = 10.0
	single.wreck(c, a)
	single.time = 30.0
	single.wreck(d, b)
	a.health.hp = a.health.max_hp * 0.5
	var order := single.ranking().map(func(line: Tally.Line) -> String: return line.car.title)
	_check("one life: most HP first, then who lasted longest", "".join(order) == "BADC" and single.winner() == b and single.alive().size() == 2, "".join(order))
	for car in list:
		car.free()


const FLOOR_AT := Transform3D(Basis.IDENTITY, Vector3(3000.0, 0.5, 0.0))


## Feeds the automatic resolution with a made-up frame rate. Returns the scales it went through.
func _scale_after(scaler: AutoScale, seconds: float, rate_of: Callable, start := 0) -> int:
	var now := start
	while now < start + int(seconds * 1e6):
		scaler.watch(now, 60)
		now += int(1e6 / float(rate_of.call(scaler.scale)))
	scaler.pause()
	return now


func _test_auto_scale() -> void:
	var scaler := AutoScale.new()
	scaler.rules = Graphics.levels["auto_scale"]
	scaler.start(0.85, 0.6)
	_scale_after(scaler, 20.0, func(_scale: float) -> float: return 60.0)
	_check("a smooth game keeps its full resolution", scaler.scale == 0.85)
	# The graphics card is too slow: a smaller picture helps.
	var now := _scale_after(scaler, 30.0, func(scale: float) -> float: return 30.0 / (scale * scale))
	_check("a slow graphics card gets a smaller picture", scaler.scale < 0.78 and scaler.scale >= 0.6, "%.2f" % scaler.scale)
	_scale_after(scaler, 120.0, func(_scale: float) -> float: return 60.0, now)
	_check("the picture gets sharp again when there is room", is_equal_approx(scaler.scale, 0.85), "%.2f" % scaler.scale)
	# The first look comes soon, goes to the right size at once, and the next match starts with it.
	scaler.start(0.85, 0.6)
	var changes := [0]
	var slow := func(scale: float) -> float: return 30.0 / (scale * scale)
	now = 0
	while now < 2_000_000:
		changes[0] += int(scaler.watch(now, 60))
		now += int(1e6 / float(slow.call(scaler.scale)))
	var found := scaler.scale
	scaler.start(0.85, 0.6)
	_check("the right size is found before the countdown ends, in one change, and remembered", changes[0] == 1 and found < 0.75 and scaler.scale == found, "%.2f after %d changes" % [found, changes[0]])
	scaler.show_full()
	_check("the FPS test always uses the full resolution", scaler.scale == 0.85)
	scaler.known = 1.0
	scaler.start(0.85, 0.6)
	_scale_after(scaler, 12.0, func(_scale: float) -> float: return 40.0)
	_check("when a smaller picture does not help it stays sharp", scaler.scale == 0.85, "%.2f" % scaler.scale)
	scaler.start(1.0, 1.0)
	_scale_after(scaler, 12.0, func(_scale: float) -> float: return 20.0)
	_check("Low and High never change their resolution", scaler.scale == 1.0 and not Graphics.levels["high"].has("lowest_scale") and not Graphics.levels["low"].has("lowest_scale"))


func _press(action: StringName) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


func _open_screens() -> Array:
	return [_game.menus._lobby, _game.menus._modes, _game.menus._garage, _game.menus._settings, _game.menus._news, _game.menus._name, _game.menus._setup, _game.menus._pause, _game.menus._result].filter(func(screen: CanvasLayer) -> bool: return screen.visible)


func _test_screens() -> void:
	_check("the game waits in the menu without bots", get_tree().paused and _open_screens() == [_game.menus._lobby] and _fight.rivals.is_empty())
	_game.menus._lobby.play_pressed.emit()
	_check("PLAY opens the modes, and two of them wait for later", _open_screens() == [_game.menus._modes] and _game.menus._modes.buttons["campaign"].disabled and _game.menus._modes.buttons["tournament"].disabled)
	_game.menus._modes.buttons["casual"].pressed.emit()
	_check("CASUAL opens the match setup", _open_screens() == [_game.menus._setup] and get_tree().paused)
	_game.menus._setup._swap(0)
	_check("the first card changes your own car", _game.player.data.id == "ironhorn" and _game.menus._lobby._car_name.text == "IRONHORN")
	_check("the driver of your own car is no rival", not MatchSetup.opponents().has("raze") and MatchSetup.opponents().size() == 3)
	for i in 3:
		_game.menus._setup._swap(0)
	_check("a mode that is not ready cannot be chosen", _game.menus._setup._modes.button_of("team_deathmatch").disabled)
	var p_key := InputEventKey.new()
	p_key.physical_keycode = KEY_P
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	_game.menus.show_lobby()
	_game.menus._lobby.garage_pressed.emit()
	_game.menus._garage.car_picked.emit(_game.CARS[3])
	var shown: bool = _game.menus._garage._driver.text == "WARDEN" and _game.player.data.id == "talon" and _game.showroom.car == _game.player
	_game.menus._garage.back_pressed.emit()
	var kept: bool = _game.player.data.id == "ember" and _open_screens() == [_game.menus._lobby]
	_game.menus._lobby.garage_pressed.emit()
	_game.menus._garage.car_picked.emit(_game.CARS[3])
	_game.menus._garage.select_pressed.emit()
	_check("the garage shows the driver, SELECT takes the car and BACK keeps the old one", shown and kept and _game.player.data.id == "talon")
	_game.change_car(_game.CARS[0])
	_game.menus._lobby.name_pressed.emit()
	_game.menus._name._field.text = "sari w"
	_game.menus._name._finish()
	_game.menus._show_modes()
	_check("a new name is on the car at once", _game.player.title == "SARI W" and _game.menus._lobby._name_button.text == "SARI W")
	_check("only Esc pauses", InputMap.event_is_action(escape, &"pause") and not InputMap.event_is_action(p_key, &"pause"))


func _start(mode: String, is_ai := false, count := 4) -> void:
	MatchSetup.mode = mode
	MatchSetup.car_count = count
	MatchSetup.is_ai = is_ai
	_game.start_fight()


func _run_countdown() -> void:
	while not _fight.is_running():
		await get_tree().physics_frame


func _wreck(victim: Car, attacker: Car) -> void:
	victim.health.protection = 0.0
	victim.health.take(5000.0, attacker)


func _test_start() -> void:
	var counted := []
	_fight.counted.connect(func(number: int) -> void: counted.append(number))
	_start("last_car_standing")
	var places := {}
	for car in _fight.cars():
		places[car] = car.global_position
	var driver := Script_.new()
	driver.throttle = 1.0
	driver.fire = true
	_game.player.driver = driver
	await _wait(2.5)
	var moved := 0.0
	for car in _fight.cars():
		moved = maxf(moved, Vector2(car.global_position.x - places[car].x, car.global_position.z - places[car].z).length())
	_check("nobody moves during the countdown", moved < 0.3 and is_equal_approx(_fight.time_left, _fight.duration), "%.2f m" % moved)
	await _wait(1.6)
	_check("3, 2, 1, and then everyone drives", counted == [3, 2, 1, 0] and _fight.is_running() and _game.player.linear_velocity.length() > 2.0, str(counted))
	var gap := INF
	for car in _fight.cars():
		for other in _fight.cars():
			if other != car:
				gap = minf(gap, (places[car] as Vector3).distance_to(places[other]))
	var more: bool = _fight.cars().all(func(car: Car) -> bool: return is_equal_approx(car.health.max_hp, car.data.max_hp * 1.5) and car.health.hp == car.health.max_hp)
	_check("one life comes with half as much HP again", more)
	_check("everyone starts far apart", gap >= 55.0, "%.0f m" % gap)
	var hud: MatchHud = _game.hud.shared
	Input.action_press(&"scoreboard")
	await _wait(0.1)
	var opened := hud._table.visible and hud._table._rows.size() == 4
	Input.action_release(&"scoreboard")
	await _wait(0.1)
	_check("the table shows while Tab is held", opened and not hud._table.visible)
	var map := hud._map
	var at: Vector3 = _game.player.get_global_transform_interpolated().origin
	var spot := map.spot_of(at)
	var east := map.spot_of(at + Vector3.RIGHT * 10.0)
	_check("the minimap shows your car, with east on the right", Rect2(Vector2.ZERO, Minimap.SIZE).has_point(spot) and east.x > spot.x and is_equal_approx(east.y, spot.y), str(spot.round()))
	var near := _fight.rivals[0]
	near.global_position = at + Vector3(0.0, 0.0, 49.0)
	var is_shown := map.shows(near)
	near.global_position = at + Vector3(0.0, 0.0, 52.0)
	_check("the minimap only shows cars within 50 metres", is_shown and not map.shows(near) and not map.shows_all)
	_check("the FPS text stands alone in the corner", hud._fps.text.ends_with("FPS") and not hud._fps.text.contains("v0"), hud._fps.text)
	await _press(&"pause")
	_check("Esc pauses the match", get_tree().paused and _open_screens() == [_game.menus._pause] and not hud.visible)
	var left := _fight.time_left
	await _wait(0.5)
	await _press(&"pause")
	_check("Esc goes on where it stopped", not get_tree().paused and _open_screens().is_empty() and hud.visible and absf(_fight.time_left - left) < 0.2)


func _test_last_car() -> void:
	_start("last_car_standing")
	await _run_countdown()
	var player: Car = _game.player
	for car in _fight.cars():
		car.driver = Driver.new() if car != player else car.driver
	_wreck(_fight.rivals[0], player)
	await _wait(3.6)
	_check("a wrecked car stays out", not _fight.rivals[0].health.alive and _fight.tally.of(_fight.rivals[0]).is_out and _fight.is_running())
	_wreck(_fight.rivals[1], player)
	_wreck(_fight.rivals[2], player)
	await _wait(0.1)
	_check("the last car wins", _fight.is_over() and _fight.tally.winner() == player and _fight.tally.of(player).kills == 3 and _game.hud.shared._big.text == "YOU WIN")
	player.health.take(500.0, null)
	_check("nothing hurts after the end", player.health.alive)
	await _wait(3.0)
	_check("the result opens by itself", _open_screens() == [_game.menus._result] and _game.menus._result._title.text == "VICTORY" and get_tree().paused)


func _test_time_out() -> void:
	MatchSetup.duration = 180
	_start("last_car_standing", false, 3)
	await _run_countdown()
	_check("three cars play when three are chosen", _fight.cars().size() == 3 and get_tree().get_nodes_in_group(&"cars").size() == 3)
	for car in _fight.rivals:
		car.driver = Driver.new()
	_fight.rivals[0].health.hp *= 0.6
	_game.player.health.hp *= 0.3
	_fight.time_left = 0.05
	await _wait(0.2)
	_check("when the time is up the most HP wins", _fight.is_over() and _fight.tally.winner() == _fight.rivals[1] and _fight.tally.place_of(_game.player) == 3)
	await _wait(3.0)
	_check("the loser reads DEFEAT", _game.menus._result._title.text == "DEFEAT")


func _test_deathmatch() -> void:
	_start("deathmatch")
	await _run_countdown()
	var player: Car = _game.player
	for car in _fight.rivals:
		car.driver = Driver.new()
	var victim := _fight.rivals[0]
	_wreck(victim, player)
	await _wait(2.5)
	var gone := not victim.health.alive
	await _wait(0.8)
	_check("a destroyed bot comes back after 3 seconds with full HP", gone and victim.health.alive and victim.health.hp == victim.health.max_hp and not _fight.tally.of(victim).is_out)
	victim.health.take(500.0, player)
	_check("Deathmatch keeps the normal HP", victim.health.max_hp == float(victim.data.max_hp))
	_check("it is protected for a moment", victim.health.alive)
	var shooter := Script_.new()
	victim.driver = shooter
	shooter.fire = true
	await _wait(0.3)
	_check("whoever fires gives up the protection", victim.health.protection == 0.0)
	shooter.fire = false
	_wreck(player, victim)
	await _wait(0.2)
	_check("the player comes back too", _fight.player_respawn > 2.0 and _fight.tally.of(player).deaths == 1 and _game.hud.spectator == null, "%.1f s" % _fight.player_respawn)
	await _wait(3.2)
	_wreck(_fight.rivals[1], player)
	_fight.time_left = 0.05
	await _wait(0.2)
	_check("the most kills win", _fight.tally.winner() == player and _fight.tally.of(player).kills == 2)
	await _wait(3.0)


## Nothing of the last match may stay.
func _test_restart() -> void:
	var drums: Array = _game.arena.props.loose.filter(func(group: LooseProps) -> bool: return group._bodies[0].explodes)
	var lamps: Array = _game.arena.props.loose.filter(func(group: LooseProps) -> bool: return group._bodies[0].topple_speed > 0.0)
	var drum: LooseBody = drums[0]._bodies[0]
	var lamp: LooseBody = lamps[0]._bodies[0]
	var drum_home := drum.global_position
	var lamp_home := lamp.global_transform
	_game.menus._result.again_pressed.emit()
	await _run_countdown()
	drum.explode(null)
	lamp.topple(Vector3.RIGHT * 20.0)
	var driver := Script_.new()
	_game.player.driver = driver
	_game.player.slot.take("mine")
	await _wait(0.1)
	driver.fire_slot = true
	await _wait(1.0)
	driver.fire_slot = false
	_check("a mine lies on the ground", get_tree().get_nodes_in_group(&"mines").size() >= 1)
	var broken := drum.gone and not lamp.standing
	var bots := _fight.rivals.duplicate()
	_game.menus._pause.restart_pressed.emit()
	await _wait(0.5)
	_check("a new match repairs the map", broken and not drum.gone and lamp.standing and drum.global_position.distance_to(drum_home) < 0.3 and lamp.global_transform.is_equal_approx(lamp_home) and lamp.collision_layer == LooseBody.WALL_LAYER, "%s %s" % [drum.gone, drum.global_position.distance_to(drum_home)])
	_check("no mines and no old cars stay", get_tree().get_nodes_in_group(&"mines").is_empty() and get_tree().get_nodes_in_group(&"cars").size() == 4 and bots.all(func(car: Variant) -> bool: return not is_instance_valid(car)))
	_check("the count starts from zero", _fight.tally.lines().all(func(line: Tally.Line) -> bool: return line.kills == 0 and line.deaths == 0) and _fight.stage == Match.Stage.COUNTDOWN and _game.player.slot.kind.is_empty())
	drum.explode(null)
	_check("a repaired drum explodes again", drum.gone)
	_game.menus._pause.quit_pressed.emit()
	await _wait(0.1)
	_check("quitting goes back to the menu", _open_screens() == [_game.menus._lobby] and get_tree().get_nodes_in_group(&"cars").size() == 1 and _game.hud.shared == null)


## Bots drive everything, and the person only looks.
func _test_watching() -> void:
	_start("last_car_standing", true)
	var player: Car = _game.player
	_check("a bot can drive your car", player.title == Drivers.player_name() and player.driver is BotDriver and Bots.info((player.driver as BotDriver).id)["car"] == player.data.id and _game.hud.own == null and _game.hud.spectator != null)
	await _run_countdown()
	var from := player.global_position
	await _wait(4.0)
	_check("it drives by itself", player.global_position.distance_to(from) > 8.0, "%.0f m" % player.global_position.distance_to(from))
	var intents := _fight.cars().map(func(car: Car) -> String: return (car.driver as BotDriver).intent())
	_check("every bot tells what it is up to", intents.all(func(text: String) -> bool: return text.length() > 5 and not text.ends_with(" ")), ", ".join(intents))
	var spectator: Spectator = _game.hud.spectator
	_check("time always runs at normal speed while watching", not InputMap.has_action(&"watch_speed") and Engine.time_scale == 1.0)
	await _press(&"watch_3")
	_check("the keys 1 to 4 choose a car", spectator.watched == _fight.rivals[1] and _game.camera.target == _fight.rivals[1] and _game._view.player == _fight.rivals[1])
	await _press(&"free_camera")
	var at: Vector3 = _game.camera.global_position
	Input.action_press(&"accelerate")
	await _wait(0.5)
	Input.action_release(&"accelerate")
	var flown: float = _game.camera.global_position.distance_to(at)
	await _press(&"free_camera")
	_check("V lets the camera fly and come back", flown > 5.0 and not spectator.is_flying(), "%.1f m" % flown)
	_wreck(spectator.watched, player)
	await _wait(2.6)
	_check("the camera leaves a car that is out", spectator.watched == player)
	_game.menus.show_lobby()
	_start("last_car_standing")
	await _run_countdown()
	_wreck(_game.player, _fight.rivals[0])
	await _wait(5.0)
	_check("after the only life you watch the one that wrecked you", _game.hud.spectator != null and (_game.hud.spectator.watched == _fight.rivals[0] or _fight.is_over()) and _game.hud.own == null)
	_game.menus.show_lobby()
