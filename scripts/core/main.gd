extends Node3D
## v0.2.x: drive EMBER, shoot at practice targets and measure FPS.

const MAP := "res://data/maps/test_arena.json"
const PLAYER_CAR := preload("res://data/cars/ember.tres")

var arena: Arena
var player: Car
var camera: ChaseCamera
var cars: Array[Car] = []
var practice: Practice

var _view: CombatView
var _menu: MainMenu
var _hud: Hud
var _fps_test: FpsTest


func _ready() -> void:
	Controls.register()
	arena = Arena.new()
	add_child(arena)
	arena.load_map(MAP)
	camera = ChaseCamera.new()
	add_child(camera)
	player = make_car(arena.spawns[0], null, "PLAYER", 0.0, false)
	camera.follow(player)
	_view = CombatView.new(arena, camera, player)
	add_child(_view)
	_view.watch(player)
	cars.append(player)
	practice = Practice.new(self)
	add_child(practice)
	practice.watch_player(player)
	practice.start()
	add_child(CarAudio.new(player))

	_hud = Hud.new(player, practice)
	add_child(_hud)
	_menu = MainMenu.new()
	_menu.drive_pressed.connect(_start_driving)
	_menu.test_pressed.connect(_start_test)
	add_child(_menu)
	_fps_test = FpsTest.new(self)
	_fps_test.finished.connect(_on_test_finished)
	add_child(_fps_test)
	_show_menu()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and not _fps_test.running:
		if get_tree().paused:
			_start_driving()
		else:
			_show_menu()


func _notification(what: int) -> void:
	# Losing the window or leaving fullscreen must not leave the car running.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _menu and not _fps_test.running and not get_tree().paused:
		_show_menu()


func make_car(at: Transform3D, driver: Driver, title: String, hue: float, watched := true, data: CarData = PLAYER_CAR) -> Car:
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
		cars.append(make_car(arena.spawns[cars.size() % arena.spawns.size()], null, "CAR %d" % (cars.size() + 1), fmod(cars.size() * 0.17, 1.0)))


func show_blast(car: Car) -> void:
	_view.explode(car)


func _start_driving() -> void:
	if not player.driver is PlayerDriver:
		player.driver = PlayerDriver.new()
	(player.driver as PlayerDriver).wake()
	_menu.hide_menu()
	_hud.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	get_tree().paused = false


func _show_menu() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_hud.visible = false
	_menu.show_menu()


func _start_test() -> void:
	_menu.hide_menu()
	_hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	get_tree().paused = false
	practice.stop()
	_fps_test.start()


func _on_test_finished(report: String) -> void:
	set_car_count(1)
	player.driver = null
	player.health.immortal = false
	player.revive(arena.spawns[0])
	camera.follow(player)
	practice.start()
	_show_menu()
	_menu.show_report(report, _fps_test.pauses())
