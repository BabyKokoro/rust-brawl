extends Node3D
## The running game: loads the map, and switches between the menu, the fight and the FPS test.

signal loaded

const CARS: Array[CarData] = [
	preload("res://data/cars/ember.tres"),
	preload("res://data/cars/ironhorn.tres"),
	preload("res://data/cars/stinger.tres"),
	preload("res://data/cars/talon.tres"),
]

static var _car_index: int = 0

var arena: Arena
var items: ItemField
var player: Car
var camera: ChaseCamera
var cars: Array[Car] = []
var session: Session
var is_loaded: bool = false

var _view: CombatView
var _menu: MainMenu
var _hud: Hud
var _car_audio: CarAudio
var _fps_test: FpsTest


func _ready() -> void:
	# Each step gives the browser a moment to draw the loading screen.
	Controls.register()
	Music.play()
	await _step(0.1, "Building the arena")
	arena = Arena.new()
	add_child(arena)
	arena.load_map(Maps.file(Maps.chosen))
	items = ItemField.new(arena.map.get("items", []))
	add_child(items)
	camera = ChaseCamera.new()
	add_child(camera)
	_view = CombatView.new(arena, items, camera)
	add_child(_view)
	await _step(0.45, "Rolling out the cars")
	session = Session.create(self)
	add_child(session)
	player = make_car(arena.spawns[0], null, "PLAYER", 0.0, true, CARS[_car_index])
	cars.append(player)
	_attach_player()
	session.start()
	items.start()
	get_tree().paused = true
	await _step(0.7, "Loading the guns")
	var warm_up := WarmUp.new(_view.effects)
	add_child(warm_up)
	await warm_up.finished
	await _step(0.95, "Almost there")
	_menu = MainMenu.new(CARS, player.data)
	_menu.drive_pressed.connect(_start_driving)
	_menu.test_pressed.connect(_start_test)
	_menu.car_picked.connect(_change_car)
	_menu.map_picked.connect(_change_map)
	_menu.difficulty_picked.connect(_change_difficulty)
	add_child(_menu)
	_fps_test = FpsTest.new(self)
	_fps_test.finished.connect(_on_test_finished)
	add_child(_fps_test)
	_show_menu()
	is_loaded = true
	WebPage.finish()
	loaded.emit()


func _step(part: float, text: String) -> void:
	WebPage.show_step(part, text)
	for i in 2:
		await get_tree().process_frame


## Everything that belongs to the player's own car. It is made again for every new car.
func _attach_player() -> void:
	camera.follow(player)
	_view.player = player
	session.watch_player(player)
	if _hud:
		_hud.queue_free()
		_car_audio.queue_free()
	_car_audio = CarAudio.new(player)
	add_child(_car_audio)
	_hud = Hud.new(player, session)
	_hud.visible = false
	add_child(_hud)


func _change_car(data: CarData) -> void:
	if data == player.data:
		return
	_car_index = CARS.find(data)
	var old := player
	player = make_car(arena.spawns[0], null, "PLAYER", 0.0, true, data)
	cars[0] = player
	_attach_player()
	session.forget(old)
	remove_car(old)


func _change_difficulty(id: String) -> void:
	if id == Bots.difficulty:
		return
	Bots.difficulty = id
	if session is Brawl:
		(session as Brawl).restart()
		_hud.forget_rivals()


## Another map means building the whole scene again, behind the loading screen.
func _change_map(id: String) -> void:
	if id == Maps.chosen:
		return
	Maps.chosen = id
	is_loaded = false
	WebPage.open_map(id)
	for i in 2:
		await get_tree().process_frame
	get_tree().paused = false
	get_tree().reload_current_scene()


func _unhandled_input(event: InputEvent) -> void:
	if is_loaded and event.is_action_pressed(&"pause") and not _fps_test.running:
		if get_tree().paused:
			_start_driving()
		else:
			_show_menu()


func _notification(what: int) -> void:
	# Losing the window or leaving fullscreen must not leave the car running.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_loaded and not _fps_test.running and not get_tree().paused:
		_show_menu()


func make_car(at: Transform3D, driver: Driver, title: String, hue: float, watched := true, data: CarData = CARS[0]) -> Car:
	var car := Car.new()
	car.data = data
	car.driver = driver
	car.title = title
	car.paint_hue = hue
	add_child(car)
	car.place(at)
	add_child(CarVisual.new(car))
	if watched:
		_view.watch(car)
	return car


func remove_car(car: Car) -> void:
	for child in get_children():
		if child is CarVisual and child.car == car:
			child.queue_free()
	car.remove_from_group(&"cars")
	car.queue_free()


## Changes how many cars the FPS test drives. The first car is always the player's.
func set_car_count(count: int) -> void:
	while cars.size() > count:
		remove_car(cars.pop_back())
	while cars.size() < count:
		cars.append(make_car(arena.spawns[cars.size() % arena.spawns.size()], null, "CAR %d" % (cars.size() + 1), fmod(cars.size() * 0.17, 1.0), true, CARS[cars.size() % CARS.size()]))


## A bot that recognizes an enemy uses its horn.
func honk(car: Car) -> void:
	_view.audio.play("horn", car.global_position)


func show_blast(car: Car) -> void:
	_view.explode(car)


func _start_driving() -> void:
	if not player.driver is PlayerDriver:
		player.driver = PlayerDriver.new()
	(player.driver as PlayerDriver).wake()
	_menu.hide_menu()
	Music.fade_out()
	_hud.visible = true
	_hud.introduce()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	get_tree().paused = false


func _show_menu() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_hud.visible = false
	Music.play()
	_menu.show_menu()


func _start_test() -> void:
	_menu.hide_menu()
	Music.fade_out()
	_hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	get_tree().paused = false
	session.stop()
	_fps_test.start()


func _on_test_finished(report: String) -> void:
	set_car_count(1)
	player.driver = null
	player.health.immortal = false
	player.revive(arena.spawns[0])
	camera.follow(player)
	session.start()
	_show_menu()
	_menu.show_report(report, _fps_test.pauses())
