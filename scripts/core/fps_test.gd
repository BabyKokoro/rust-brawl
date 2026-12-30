class_name FpsTest
extends CanvasLayer
## Drives cars around the arena by itself and records the frame rate.

signal finished(report: String)

const WARM_UP := 2.0
const DURATION := 8.0
## A frame this long means the tab was hidden or the computer froze, so the run repeats.
const BREAK_TIME := 0.7
const MAX_RETRIES := 4
## Graphics, number of cars, and what they do.
const RUNS := [["low", 4, "firing"], ["low", 8, "firing"], ["medium", 4, ""], ["medium", 4, "firing"], ["medium", 8, "firing"], ["medium", 4, "bots"], ["high", 4, ""], ["high", 4, "firing"]]
## While the cars fire, one of them explodes this often.
const BLAST_EVERY := 2.0

var running: bool = false

var _main: Main
var _cars: Array[Car] = []  ## The first one is always the player's.
var _run: int = 0
var _time: float = 0.0
var _last_tick: int = 0
var _frames := PackedFloat32Array()
var _rows := PackedStringArray()
var _retries: int = 0
var _blast_wait: float = 0.0
var _pauses := PackedStringArray()
var _level_before: String = ""
var _label: Label


func _init(main: Main) -> void:
	_main = main
	layer = 5


func _ready() -> void:
	_label = UiStyle.label("", 26)
	_label.position = Vector2(32, 24)
	add_child(_label)
	visible = false


func start() -> void:
	_level_before = Graphics.level
	_cars = [_main.player]
	Graphics.is_measuring = true
	_rows.clear()
	_pauses.clear()
	_run = 0
	running = true
	visible = true
	_begin_run()


func _process(_delta: float) -> void:
	if not running:
		return
	# Godot shortens delta when the game runs very slowly, so use the real clock.
	var now := Time.get_ticks_usec()
	var delta := (now - _last_tick) / 1_000_000.0
	_last_tick = now
	if delta > BREAK_TIME and _retries < MAX_RETRIES:
		# Switching the graphics can stop the game for a moment. Note it and measure again.
		_retries += 1
		_pauses.append("%s %.1f s" % [String(RUNS[_run][0]).to_upper(), delta])
		_begin_run()
		return
	_time += delta
	_blast_wait -= delta
	if RUNS[_run][2] == "firing" and _blast_wait <= 0.0:
		_blast_wait = BLAST_EVERY
		_main.show_blast(_cars[randi() % _cars.size()])
		_use_ability(_cars[randi() % _cars.size()])
	if _time > WARM_UP:
		_frames.append(delta)
	var info: Array = RUNS[_run]
	_label.text = "FPS TEST %d/%d   %s, %d cars%s   %d FPS" % [
		_run + 1, RUNS.size(), String(info[0]).to_upper(), info[1], ", " + info[2] if info[2] else "", Engine.get_frames_per_second()]
	if _time < WARM_UP + DURATION:
		return
	_rows.append(_make_row(info))
	_run += 1
	_retries = 0
	if _run < RUNS.size():
		_begin_run()
		return
	running = false
	visible = false
	_set_car_count(1)
	Graphics.is_measuring = false
	Graphics.apply(_level_before)
	finished.emit("\n".join(_rows))


## The special moves are the heaviest effects, so the test includes them.
func _use_ability(chosen: Car) -> void:
	for car in _cars:
		(car.driver as LoopDriver).use_ability = car == chosen
	chosen.ability.charge = 1.0


func _begin_run() -> void:
	var info: Array = RUNS[_run]
	Graphics.apply(info[0])
	_set_car_count(info[1])
	var path := _main.arena.loop_path
	for i in _cars.size():
		var car := _cars[i]
		car.place(_start_on_path(path, i, _cars.size()))
		var driver := LoopDriver.new(path, int(float(i) / _cars.size() * path.size()), _main.arena.routes)
		driver.fire = info[2] == "firing"
		car.driver = driver
		if info[2] == "bots":
			car.driver = BotDriver.new(Bots.ids()[i % Bots.ids().size()], "normal", _main.items, _main.arena.routes)
		car.health.immortal = true
	_time = 0.0
	_last_tick = Time.get_ticks_usec()
	_frames.clear()


func _set_car_count(count: int) -> void:
	while _cars.size() > count:
		_main.remove_car(_cars.pop_back())
	while _cars.size() < count:
		var index := _cars.size()
		var spawns := _main.arena.spawns
		_cars.append(_main.make_car(spawns[index % spawns.size()], null, "CAR %d" % (index + 1), fmod(index * 0.17, 1.0), true, Main.CARS[index % Main.CARS.size()]))


func _start_on_path(path: PackedVector3Array, index: int, total: int) -> Transform3D:
	var at := int(float(index) / total * path.size())
	var ahead := path[(at + 1) % path.size()] - path[at]
	return Transform3D(Basis.looking_at(ahead.normalized()), path[at] + Vector3.UP * 0.4)


func _make_row(info: Array) -> String:
	var stats := measure(_frames)
	return "%s|%s|%d|%d" % [String(info[0]).to_upper(), ("%d %s" % [info[1], info[2]]).strip_edges(), roundi(stats.x), roundi(stats.y)]


## Every moment the game stood still, for the report.
func pauses() -> String:
	return "none" if _pauses.is_empty() else ", ".join(_pauses)


## Returns the average FPS and the FPS of the slowest 1 percent of frames.
static func measure(frames: PackedFloat32Array) -> Vector2:
	if frames.is_empty():
		return Vector2.ZERO
	var sorted := frames.duplicate()
	sorted.sort()
	var total := 0.0
	for value in sorted:
		total += value
	var slow_count := maxi(1, int(sorted.size() * 0.01))
	var slow := 0.0
	for i in slow_count:
		slow += sorted[sorted.size() - 1 - i]
	return Vector2(sorted.size() / total, slow_count / slow)
