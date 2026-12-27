extends TestBase
## The whole game from the menu to the test drive, on Training.


func run() -> void:
	await _test_car_shadow()
	await _test_exhausts()
	await _test_game()


## Real shadows are gone, so every car needs its painted patch at every graphics level.
func _test_car_shadow() -> void:
	var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(5750.0, 0.2, 0.0)), Script_.new())
	var visual := CarVisual.new(car)
	add_child(visual)
	var missing := PackedStringArray()
	for level: String in ["low", "medium", "high"]:
		Graphics.apply(level)
		await _wait(0.1)
		if not visual._blob.visible:
			missing.append(level)
	_check("every car has a shadow at every graphics level", missing.is_empty(), ", ".join(missing))
	Graphics.apply("medium")
	visual.free()
	car.free()


## The turbo flames must come out of the pipes at the back of the car, and only while it is used.
func _test_exhausts() -> void:
	var wrong := PackedStringArray()
	for id: String in ["ember", "ironhorn", "stinger", "talon"]:
		var driver := Script_.new()
		driver.throttle = 1.0
		var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(5780.0, 0.2, 0.0)), driver, id)
		var visual := CarVisual.new(car)
		add_child(visual)
		await _wait(0.5)
		var early := visual._flames.any(func(flame: TurboFlame) -> bool: return flame.visible)
		driver.turbo = true
		await _wait(0.5)
		var lit := visual._flames.all(func(flame: TurboFlame) -> bool: return flame.visible)
		var pipe: AABB = (visual._exhaust.find_child("body*") as MeshInstance3D).get_aabb().grow(0.05)
		for i in car.data.exhaust_tips.size():
			if not pipe.has_point(car.data.exhaust_tips[i]) or car.data.exhaust_aims[i].z < 0.7:
				wrong.append("%s pipe %d" % [id, i])
		if early or not lit:
			wrong.append("%s flames %s %s" % [id, early, lit])
		visual.free()
		car.free()
	_check("turbo flames come out of the exhaust pipes", wrong.is_empty(), ", ".join(wrong))


## Loads the real game, changes the car in the menu and fights with every special move.
func _test_game() -> void:
	_world.free()
	var game: Node = load("res://scenes/main.tscn").instantiate()
	Maps.chosen = "test_arena"
	add_child(game)
	await game.loaded
	_check("the game loads and waits in the menu", get_tree().paused and game._menu.visible and game.session.rivals.is_empty())
	var wrong := PackedStringArray()
	for data: CarData in game.CARS:
		game._menu._car_card._pick(data)
		await get_tree().process_frame
		var driver := Script_.new()
		driver.throttle = 1.0
		driver.fire = true
		game.start_fight()
		game.player.driver = driver
		if game.player.data != data or game._hud.car != game.player or game.camera.target != game.player or game.cars[0] != game.player:
			wrong.append(data.id + " is not connected")
		game.player.ability.charge = 1.0
		await _wait(0.5)
		driver.ability = true
		await _wait(0.8)
		if data.id != "stinger" and not game.player.ability.is_active():
			wrong.append(data.id + " did not use its move")
		game._show_menu()
	_check("every car can be chosen and uses its special move", wrong.is_empty(), ", ".join(wrong))
	get_tree().paused = false
	var car_count := get_tree().get_nodes_in_group(&"cars").size()
	_check("no old cars and no bots stay behind", car_count == 1, "%d cars" % car_count)
	game.queue_free()
