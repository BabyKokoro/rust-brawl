extends TestBase
## Matches from the setup to the result, driving and watching, on the real game.

var _game: Node
var _fight: Match


func run() -> void:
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
	_game.menus._garage._show_chapter(-1)
	_check("the story in the garage goes around from the first chapter to the last", _game.menus._garage._pages.text == "3/3" and _game.menus._garage._chapter.text == "THE WATCH")
	_game.menus._garage.back_pressed.emit()
	var kept: bool = _game.player.data.id == "ember" and _open_screens() == [_game.menus._lobby]
	_game.menus._lobby.garage_pressed.emit()
	_game.menus._garage.car_picked.emit(_game.CARS[3])
	_game.menus._garage.select_pressed.emit()
	_check("the garage shows the driver, SELECT takes the car and BACK keeps the old one", shown and kept and _game.player.data.id == "talon")
	_check("the driver of the chosen car stands in the lobby", _game.menus._lobby._figure._id == "warden" and _game.menus._lobby._driver.text == "WARDEN")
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
	hud._tags._seen.clear()
	hud._on_spoke(_fight.rivals[0], "HELLO THERE.", "rival")
	var is_quiet := not hud._radio.is_talking()
	hud._tags._seen[_fight.rivals[1]] = true
	hud._on_spoke(_fight.rivals[1], "BEHIND YOU.", "rival")
	var is_heard := hud._radio.is_talking() and hud._radio._text == "BEHIND YOU."
	hud._on_spoke(_fight.rivals[2], "NEXT!", "kill")
	_check("the radio does not give away who is near, but a kill is heard by everyone", is_quiet and is_heard and hud._radio._text == "NEXT!")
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
	_check("the winner stands beside the result", _game.menus._result._figure._id == Drivers.of_car(player.data))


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
