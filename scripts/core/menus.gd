class_name Menus
extends Node
## All the screens around a fight, and the ways that lead from one to the next. What happens in the world
## behind them is up to Main.

const RESULT_SIDE := 2.9  ## The car stands on the left of the result.

static var _is_first_visit: bool = true  ## Since the game was opened.

var _main: Main
var _lobby: LobbyScreen
var _modes: ModeScreen
var _garage: GarageScreen
var _settings: SettingsScreen
var _news: NewsScreen
var _name: NameScreen
var _setup: SetupScreen
var _pause: PauseScreen
var _result: ResultScreen
var _screens: Array[Screen] = []
var _car_before: CarData  ## The choice before the garage was opened.


func _init(main: Main) -> void:
	_main = main


func _ready() -> void:
	_lobby = LobbyScreen.new(Main.CARS)
	_lobby.play_pressed.connect(_show_modes)
	_lobby.garage_pressed.connect(_show_garage)
	_lobby.settings_pressed.connect(_show_settings)
	_lobby.news_pressed.connect(func() -> void: _news.show_news(false))
	_lobby.name_pressed.connect(func() -> void: _name.open())
	_lobby.car_picked.connect(_main.change_car)
	_lobby.dragged.connect(_main.showroom.drag)
	_modes = ModeScreen.new()
	_modes.back_pressed.connect(show_lobby)
	_modes.picked.connect(func(id: String) -> void: _open_mode("fight" if id == "training" else "setup"))
	_garage = GarageScreen.new(Main.CARS)
	_garage.car_picked.connect(_main.change_car)
	_garage.select_pressed.connect(show_lobby)
	_garage.back_pressed.connect(_leave_garage)
	_garage.dragged.connect(_main.showroom.drag)
	_settings = SettingsScreen.new()
	_settings.back_pressed.connect(show_lobby)
	_settings.test_pressed.connect(_main.start_test)
	_news = NewsScreen.new()
	_news.closed.connect(_lobby.open)
	_name = NameScreen.new()
	_name.closed.connect(_lobby.open)
	_setup = SetupScreen.new(Main.CARS)
	_setup.back_pressed.connect(_show_modes)
	_setup.start_pressed.connect(_main.start_fight)
	_setup.car_picked.connect(_main.change_car)
	_setup.map_picked.connect(func(id: String) -> void: _main.change_map(id, "setup"))
	_pause = PauseScreen.new()
	_pause.resume_pressed.connect(_main.resume)
	_pause.restart_pressed.connect(_main.start_fight)
	_pause.quit_pressed.connect(show_lobby)
	_result = ResultScreen.new()
	_result.lobby_pressed.connect(show_lobby)
	_result.setup_pressed.connect(_show_setup)
	_result.again_pressed.connect(_main.start_fight)
	_screens = [_lobby, _modes, _garage, _settings, _news, _name, _setup, _pause, _result]
	for screen in _screens:
		add_child(screen)


## The next screen is a wish from before the map was changed, or "" for the lobby.
func open_first(next: String) -> void:
	match next:
		"setup": _show_setup()
		"fight": _main.start_fight()
		_:
			show_lobby()
			_greet()


func hide_all() -> void:
	for screen in _screens:
		screen.visible = false


func show_car(data: CarData) -> void:
	_lobby.show_car(data)
	_garage.show_car(data)


func _open(screen: Screen, state: Main.State) -> void:
	hide_all()
	_main.halt(state)
	screen.open()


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
		_main.change_map(Maps.first(wants_targets), next)
	elif wants_targets:
		_main.start_fight()
	else:
		_show_setup()


func show_lobby() -> void:
	_main.enter_showroom(Showroom.Look.NEON)
	_lobby.show_car(_main.player.data)
	_open(_lobby, Main.State.MENU)


func _show_modes() -> void:
	_main.enter_showroom(Showroom.Look.NEON)
	_open(_modes, Main.State.MENU)


func _show_settings() -> void:
	_main.enter_showroom(Showroom.Look.NEON)
	_open(_settings, Main.State.MENU)


## The result of the FPS test, on the page it was started from.
func show_report(report: String, pauses: String) -> void:
	_show_settings()
	_settings.show_report(report, pauses)


func _show_garage() -> void:
	_car_before = _main.player.data
	_main.enter_showroom(Showroom.Look.BLUEPRINT)
	_garage.show_car(_main.player.data)
	_open(_garage, Main.State.MENU)


## BACK keeps the car that was chosen before.
func _leave_garage() -> void:
	_main.change_car(_car_before)
	show_lobby()


func _show_setup() -> void:
	_main.enter_showroom(Showroom.Look.NEON)
	_setup.use_car(_main.player.data)
	_open(_setup, Main.State.MENU)


func show_pause() -> void:
	Music.play()
	_pause.fill(_main.session, _main.player)
	_open(_pause, Main.State.PAUSED)


func show_result() -> void:
	var fight := _main.session as Match
	var best := fight.tally.winner()
	_result.fill(fight, _main.player)
	_main.camera.flight = null
	var first := best if best else (fight.tally.ranking()[0] as Tally.Line).car
	_main.camera.follow(first if first.health.alive else _main.player)
	_main.camera.orbit_distance = 8.0
	_main.camera.orbit_side = RESULT_SIDE
	Music.play()
	_open(_result, Main.State.RESULT)
