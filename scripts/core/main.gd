extends Node3D
## The running game: loads the map, and switches between the menus, the fight and the FPS test.

signal loaded

enum State { LOADING, MENU, FIGHT, PAUSED, RESULT, TEST }

const CARS: Array[CarData] = [
	preload("res://data/cars/ember.tres"),
	preload("res://data/cars/ironhorn.tres"),
	preload("res://data/cars/stinger.tres"),
	preload("res://data/cars/talon.tres"),
]
const RESULT_SIDE := 2.9  ## The car stands on the left of the result.

static var _car_index: int = 0
static var _after_loading: String = ""  ## What to open when another map is ready: "setup" or "fight".
static var _is_first_visit: bool = true  ## Since the game was opened.

var arena: Arena
var items: ItemField
var player: Car
var camera: ChaseCamera
var cars: Array[Car] = []
var session: Session
var state := State.LOADING

var _view: CombatView
var _mouse := MouseLock.new()
var _crosshair := Crosshair.new(_mouse)
var _showroom := Showroom.new()
var _lobby: LobbyScreen
var _modes: ModeScreen
var _garage: GarageScreen
var _settings: SettingsScreen
var _news: NewsScreen
var _name: NameScreen
var _setup: SetupScreen
var _pause: PauseScreen
var _result: ResultScreen
var _hud: Hud
var _match_hud: MatchHud
var _spectator: Spectator
var _car_audio: CarAudio
var _fps_test: FpsTest
var _wreck_time: float = 0.0
var _car_before: CarData  ## The choice before the garage was opened.


func _ready() -> void:
	# Each step gives the browser a moment to draw the loading screen.
	Controls.register()
	Graphics.recall()
	Music.play()
	await _step(0.1, "Building the arena")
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
	add_child(_showroom)
	await _step(0.45, "Rolling out the cars")
	session = Session.create(self)
	add_child(session)
	if session is Match:
		(session as Match).finished.connect(_show_result)
		(session as Match).counted.connect(func(number: int) -> void: _view.audio.play("lock_tick" if number > 0 else "lock_on"))
	_renew_player(CARS[_car_index])
	items.start()
	get_tree().paused = true
	await _step(0.7, "Loading the guns")
	var warm_up := WarmUp.new(_view.effects)
	add_child(warm_up)
	await warm_up.finished
	await _step(0.95, "Almost there")
	UiStyle.load_match_pictures(CARS)
	_add_screens()
	_open_first_screen()
	WebPage.finish()
	loaded.emit()


func _step(part: float, text: String) -> void:
	WebPage.show_step(part, text)
	for i in 2:
		await get_tree().process_frame


func _add_screens() -> void:
	_lobby = LobbyScreen.new(CARS)
	_lobby.play_pressed.connect(_show_modes)
	_lobby.garage_pressed.connect(_show_garage)
	_lobby.settings_pressed.connect(_show_settings)
	_lobby.news_pressed.connect(func() -> void: _news.show_news(false))
	_lobby.name_pressed.connect(func() -> void: _name.open())
	_lobby.car_picked.connect(_change_car)
	_lobby.dragged.connect(_showroom.drag)
	_modes = ModeScreen.new()
	_modes.back_pressed.connect(_show_lobby)
	_modes.picked.connect(func(id: String) -> void: _open_mode("fight" if id == "training" else "setup"))
	_garage = GarageScreen.new(CARS)
	_garage.car_picked.connect(_change_car)
	_garage.select_pressed.connect(_show_lobby)
	_garage.back_pressed.connect(_leave_garage)
	_garage.dragged.connect(_showroom.drag)
	_settings = SettingsScreen.new()
	_settings.back_pressed.connect(_show_lobby)
	_settings.test_pressed.connect(_start_test)
	_news = NewsScreen.new()
	_news.closed.connect(_lobby.open)
	_name = NameScreen.new()
	_name.closed.connect(_lobby.open)
	_setup = SetupScreen.new(CARS)
	_setup.back_pressed.connect(_show_modes)
	_setup.start_pressed.connect(start_fight)
	_setup.car_picked.connect(_change_car)
	_setup.map_picked.connect(func(id: String) -> void: _change_map(id, "setup"))
	_pause = PauseScreen.new()
	_pause.resume_pressed.connect(_resume)
	_pause.restart_pressed.connect(start_fight)
	_pause.quit_pressed.connect(_show_lobby)
	_result = ResultScreen.new()
	_result.lobby_pressed.connect(_show_lobby)
	_result.setup_pressed.connect(_show_setup)
	_result.again_pressed.connect(start_fight)
	_fps_test = FpsTest.new(self)
	_fps_test.finished.connect(_on_test_finished)
	for screen: Node in [_lobby, _modes, _garage, _settings, _news, _name, _setup, _pause, _result, _fps_test]:
		add_child(screen)


func _open_first_screen() -> void:
	var next := _after_loading
	_after_loading = ""
	match next:
		"setup": _show_setup()
		"fight": start_fight()
		_:
			_show_lobby()
			_greet()


## A new player is asked for a name. Everyone else sees once what an update has changed.
func _greet() -> void:
	if not _is_first_visit:
		return
	_is_first_visit = false
	if not Drivers.has_name():
		NewsScreen.mark_seen()
		_name.open()
	elif NewsScreen.has_news():
		_news.show_news(true)


## CASUAL needs a map for matches and TRAINING needs the map with the targets.
func _open_mode(next: String) -> void:
	var wants_targets := next == "fight"
	if Practice.has_targets(Maps.chosen) != wants_targets:
		_change_map(Maps.first(wants_targets), next)
	elif wants_targets:
		start_fight()
	else:
		_show_setup()


## A fresh car for the player, so nothing of the last match is left in it.
func _renew_player(data: CarData, driver: Driver = null) -> void:
	var old := player
	player = make_car(arena.spawns[0], driver, Drivers.player_name(), 0.0, true, data)
	player.is_mine = true
	session.watch_player(player)
	follow(player)
	if cars.is_empty():
		cars.append(player)
	cars[0] = player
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


func _change_car(data: CarData) -> void:
	if data == player.data:
		return
	_car_index = CARS.find(data)
	MatchSetup.car_id = data.id
	_renew_player(data)
	_lobby.show_car(data)
	_garage.show_car(data)
	if _showroom.is_open:
		_showroom.car = player


## Another map means building the whole scene again, behind the loading screen.
func _change_map(id: String, next: String) -> void:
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
		_show_pause()


func _notification(what: int) -> void:
	# Losing the window or leaving fullscreen must not leave the car running.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == State.FIGHT:
		_show_pause()


## In the browser one press of Esc frees the mouse without telling the game.
func _on_mouse_lost() -> void:
	if state == State.FIGHT:
		_show_pause()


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


## Everything starts from the beginning: the map, the items, the cars and the count.
func start_fight() -> void:
	_leave_fight()
	_view.clear()
	arena.props.restore()
	var data := CARS[_car_index]
	if session is Match and MatchSetup.is_ai:
		_renew_player(data, (session as Match).make_driver(MatchSetup.bot_for(data)))
	else:
		_renew_player(data, PlayerDriver.new(_crosshair))
	session.start()
	items.start()
	_match_hud = MatchHud.new(session, arena)
	add_child(_match_hud)
	if player.driver is PlayerDriver:
		_crosshair.start(player)
		_hud = Hud.new(player, session, _crosshair)
		add_child(_hud)
	else:
		_start_watching(player)
	_resume()


func _resume() -> void:
	_hide_screens()
	_leave_showroom()
	Music.fade_out()
	state = State.FIGHT
	Graphics.is_driving = true
	get_tree().paused = false
	_set_huds_visible(true)
	if player.driver is PlayerDriver:
		(player.driver as PlayerDriver).wake()
	if _spectator:
		_mouse.release()
	else:
		_mouse.hold()


## The bot drives, or the only life is over. From here on the person looks around.
func _start_watching(car: Car) -> void:
	if _hud:
		_hud.queue_free()
		_hud = null
	_spectator = Spectator.new(session, camera, arena.half_size)
	_spectator.turned_to.connect(func(next: Car) -> void:
		follow(next)
		_match_hud.car = next)
	add_child(_spectator)
	_spectator.watch(car)
	_match_hud.watch_with(_spectator)
	_mouse.release()


func _process(delta: float) -> void:
	if state != State.FIGHT or _spectator or not session is Match:
		return
	var fight := session as Match
	_wreck_time = _wreck_time + delta if fight.is_running() and fight.tally.of(player).is_out else 0.0
	if _wreck_time > MatchSetup.rule("watch_after"):
		_start_watching(player)


## Takes away everything that only exists during a fight.
func _leave_fight() -> void:
	for node: Node in [_hud, _match_hud, _spectator]:
		if node:
			node.queue_free()
	if _spectator:
		camera.flight = null
	_hud = null
	_match_hud = null
	_spectator = null


func _set_huds_visible(on: bool) -> void:
	for hud: CanvasLayer in [_hud, _match_hud]:
		if hud:
			hud.visible = on


func _hide_screens() -> void:
	for screen: CanvasLayer in [_lobby, _modes, _garage, _settings, _news, _name, _setup, _pause, _result]:
		screen.visible = false


func _open_screen(screen: Screen, new_state: State) -> void:
	_hide_screens()
	state = new_state
	Graphics.is_driving = false
	camera.holds_still = state == State.PAUSED
	get_tree().paused = true
	_mouse.release()
	_set_huds_visible(false)
	screen.open()


## Back to the car on its stage. All the menus before a match stand in front of it.
func _enter_showroom(look: Showroom.Look) -> void:
	_leave_fight()
	session.stop()
	if player.driver != null or player.title != Drivers.player_name():
		_renew_player(CARS[_car_index])
	arena.visible = false
	items.visible = false
	_view.visible = false
	_showroom.open(player, look)
	Music.play()


func _leave_showroom() -> void:
	if not _showroom.is_open:
		return
	_showroom.close()
	arena.visible = true
	items.visible = true
	_view.visible = true
	camera.make_current()


func _show_lobby() -> void:
	_enter_showroom(Showroom.Look.NEON)
	_lobby.show_car(player.data)
	_open_screen(_lobby, State.MENU)


func _show_modes() -> void:
	_enter_showroom(Showroom.Look.NEON)
	_open_screen(_modes, State.MENU)


func _show_settings() -> void:
	_enter_showroom(Showroom.Look.NEON)
	_open_screen(_settings, State.MENU)


func _show_garage() -> void:
	_car_before = CARS[_car_index]
	_enter_showroom(Showroom.Look.BLUEPRINT)
	_garage.show_car(player.data)
	_open_screen(_garage, State.MENU)


## BACK keeps the car that was chosen before.
func _leave_garage() -> void:
	_change_car(_car_before)
	_show_lobby()


func _show_setup() -> void:
	_enter_showroom(Showroom.Look.NEON)
	_setup.use_car(player.data)
	_open_screen(_setup, State.MENU)


func _show_pause() -> void:
	Music.play()
	_pause.fill(session, player)
	_open_screen(_pause, State.PAUSED)


func _show_result() -> void:
	var fight := session as Match
	var best := fight.tally.winner()
	_result.fill(fight, player)
	camera.flight = null
	var first := best if best else (fight.tally.ranking()[0] as Tally.Line).car
	camera.follow(first if first.health.alive else player)
	camera.orbit_distance = 8.0
	camera.orbit_side = RESULT_SIDE
	Music.play()
	_open_screen(_result, State.RESULT)


func _start_test() -> void:
	_leave_fight()
	_hide_screens()
	Music.fade_out()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	state = State.TEST
	get_tree().paused = false
	session.stop()
	_leave_showroom()
	_fps_test.start()


func _on_test_finished(report: String) -> void:
	set_car_count(1)
	_renew_player(CARS[_car_index])
	_show_settings()
	_settings.show_report(report, _fps_test.pauses())
