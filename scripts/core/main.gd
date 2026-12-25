extends Node3D
## v0.1.x: drive EMBER in a test arena and measure FPS.

const MAP := "res://data/maps/test_arena.json"
const PLAYER_CAR := preload("res://data/cars/ember.tres")

var arena: Arena
var player: Car
var camera: ChaseCamera
var cars: Array[Car] = []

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
	player = add_car(0, null)
	camera.follow(player)
	add_child(CarAudio.new(player))

	_hud = Hud.new(player)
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


func add_car(spawn: int, driver: Driver) -> Car:
	var car := Car.new()
	car.data = PLAYER_CAR
	car.driver = driver
	add_child(car)
	car.place(arena.spawns[spawn % arena.spawns.size()])
	add_child(CarVisual.new(car))
	cars.append(car)
	return car


## Changes how many cars exist. The first car is always the player's.
func set_car_count(count: int) -> void:
	while cars.size() > count:
		var car: Car = cars.pop_back()
		for child in get_children():
			if child is CarVisual and child.car == car:
				child.queue_free()
		car.queue_free()
	while cars.size() < count:
		add_car(cars.size(), null)


func _start_driving() -> void:
	player.driver = PlayerDriver.new()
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
	_fps_test.start()


func _on_test_finished(report: String) -> void:
	set_car_count(1)
	player.driver = null
	player.place(arena.spawns[0])
	camera.follow(player)
	_show_menu()
	_menu.show_report(report)
