class_name Main
extends Node3D
## The running game: loads the map, makes the cars, and switches between the menus, the fight and the FPS test.
## The screens themselves are in Menus.

signal loaded

enum State { LOADING, MENU, FIGHT, PAUSED, RESULT, TEST }

const CARS: Array[CarData] = [
	preload("res://data/cars/ember.tres"),
	preload("res://data/cars/ironhorn.tres"),
	preload("res://data/cars/stinger.tres"),
	preload("res://data/cars/talon.tres"),
]

static var _car_index: int = 0
static var _after_loading: String = ""  ## What to open when another map is ready: "setup" or "fight".

var arena: Arena
var items: ItemField
var player: Car
var camera: ChaseCamera
var session: Session
var state := State.LOADING
var menus: Menus
var hud: FightHud
var showroom := Showroom.new()

var _view: CombatView
var _mouse := MouseLock.new()
var _crosshair := Crosshair.new(_mouse)
var _car_audio: CarAudio
var _fps_test: FpsTest
var _wreck_time: float = 0.0


func _ready() -> void:
	# Each step gives the browser a moment to draw the loading screen.
	Controls.register()
	Graphics.recall()
	Music.play()
	await _step(0.1, "Building the arena")
	_build_world()
	await _step(0.45, "Rolling out the cars")
	_begin_session()
	get_tree().paused = true
	await _step(0.7, "Loading the guns")
	var warm_up := WarmUp.new(_view.effects)
	add_child(warm_up)
	await warm_up.finished
	await _step(0.95, "Almost there")
	UiStyle.load_match_pictures(CARS)
	_fps_test = FpsTest.new(self)
	_fps_test.finished.connect(_on_test_finished)
	add_child(_fps_test)
	menus = Menus.new(self)
	add_child(menus)
	var next := _after_loading
	_after_loading = ""
	menus.open_first(next)
	WebPage.finish()
	loaded.emit()


func _step(part: float, text: String) -> void:
	WebPage.show_step(part, text)
	for i in 2:
		await get_tree().process_frame


func _build_world() -> void:
	arena = Arena.new()
	add_child(arena)
	arena.load_map(Maps.file(Maps.chosen))
	items = ItemField.new(arena.map.get("items", []))
	add_child(items)
	camera = ChaseCamera.new()
	add_child(camera)
	add_child(_mouse)
	add_child(_crosshair)
	_mouse.lost.connect(_on_mouse_lost)
	_view = CombatView.new(arena, items, camera)
	add_child(_view)
	add_child(showroom)


func _begin_session() -> void:
	session = Session.create(self)
	add_child(session)
	if session is Match:
		(session as Match).finished.connect(func() -> void: menus.show_result())
		(session as Match).counted.connect(func(number: int) -> void: _view.audio.play("lock_tick" if number > 0 else "lock_on"))
	_renew_player(CARS[_car_index])
	items.start()
	hud = FightHud.new(session, camera, arena)
	hud.turned_to.connect(follow)
	add_child(hud)


## A fresh car for the player, so nothing of the last match is left in it.
func _renew_player(data: CarData, driver: Driver = null) -> void:
	var old := player
	player = make_car(arena.spawns[0], driver, Drivers.player_name(), 0.0, true, data)
	player.is_mine = true
	session.watch_player(player)
	follow(player)
	if old:
		session.forget(old)
		remove_car(old)


## The camera, the sounds and the effects belong to the car that is on the screen.
func follow(car: Car) -> void:
	camera.follow(car)
	_view.player = car
	if _car_audio:
		_car_audio.queue_free()
	_car_audio = CarAudio.new(car)
	add_child(_car_audio)


func change_car(data: CarData) -> void:
	if data == player.data:
		return
	_car_index = CARS.find(data)
	MatchSetup.car_id = data.id
	_renew_player(data)
	menus.show_car(data)
	if showroom.is_open:
		showroom.car = player


## Another map means building the whole scene again, behind the loading screen.
func change_map(id: String, next: String) -> void:
	if id == Maps.chosen:
		return
	Maps.chosen = id
	_after_loading = next
	state = State.LOADING
	WebPage.open_map(id)
	for i in 2:
		await get_tree().process_frame
	get_tree().paused = false
	get_tree().reload_current_scene()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and state == State.FIGHT:
		menus.show_pause()


func _notification(what: int) -> void:
	# Losing the window or leaving fullscreen must not leave the car running.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == State.FIGHT:
		menus.show_pause()


## In the browser one press of Esc frees the mouse without telling the game.
func _on_mouse_lost() -> void:
	if state == State.FIGHT:
		menus.show_pause()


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


## A bot that recognizes an enemy uses its horn.
func honk(car: Car) -> void:
	_view.audio.play("horn", car.global_position)


func show_blast(car: Car) -> void:
	_view.explode(car)


## Everything starts from the beginning: the map, the items, the cars and the count.
func start_fight() -> void:
	hud.clear()
	_view.clear()
	arena.props.restore()
	var data := CARS[_car_index]
	if session is Match and MatchSetup.is_ai:
		_renew_player(data, (session as Match).make_driver(MatchSetup.bot_for(data)))
	else:
		_renew_player(data, PlayerDriver.new(_crosshair))
	session.start()
	items.start()
	hud.begin()
	if player.driver is PlayerDriver:
		_crosshair.start(player)
		hud.drive(player, _crosshair)
	else:
		_start_watching()
	resume()


func resume() -> void:
	menus.hide_all()
	_leave_showroom()
	Music.fade_out()
	state = State.FIGHT
	Graphics.is_driving = true
	get_tree().paused = false
	hud.show_all(true)
	if player.driver is PlayerDriver:
		(player.driver as PlayerDriver).wake()
	if hud.is_watching():
		_mouse.release()
	else:
		_mouse.hold()


func _start_watching() -> void:
	hud.watch(player)
	_mouse.release()


func _process(delta: float) -> void:
	if state != State.FIGHT or hud.is_watching() or not session is Match:
		return
	var fight := session as Match
	_wreck_time = _wreck_time + delta if fight.is_running() and fight.tally.of(player).is_out else 0.0
	if _wreck_time > MatchSetup.rule("watch_after"):
		_start_watching()


## The game stands still behind a menu.
func halt(new_state: State) -> void:
	state = new_state
	Graphics.is_driving = false
	camera.holds_still = state == State.PAUSED
	get_tree().paused = true
	_mouse.release()
	hud.show_all(false)


## Back to the car on its stage. All the menus before a match stand in front of it.
func enter_showroom(look: Showroom.Look) -> void:
	hud.clear()
	session.stop()
	if player.driver != null or player.title != Drivers.player_name():
		_renew_player(CARS[_car_index])
	arena.visible = false
	items.visible = false
	_view.visible = false
	showroom.open(player, look)
	Music.play()


func _leave_showroom() -> void:
	if not showroom.is_open:
		return
	showroom.close()
	arena.visible = true
	items.visible = true
	_view.visible = true
	camera.make_current()


func start_test() -> void:
	hud.clear()
	menus.hide_all()
	Music.fade_out()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	state = State.TEST
	get_tree().paused = false
	session.stop()
	_leave_showroom()
	_fps_test.start()


func _on_test_finished(report: String) -> void:
	_renew_player(CARS[_car_index])
	menus.show_report(report, _fps_test.pauses())
