class_name Spectator
extends Node
## Watching a match: which car the camera follows, the free camera, and the speed of time.

signal turned_to(car: Car)

const FAST := 2
const KEYS: Array[StringName] = [&"watch_1", &"watch_2", &"watch_3", &"watch_4"]

var fight: Match
var watched: Car
var speed: int = 1

var _camera: ChaseCamera
var _half_size: float
var _wreck_time: float = 0.0
var _ticks: int = Engine.physics_ticks_per_second


func _init(current: Match, camera: ChaseCamera, half_size: float) -> void:
	fight = current
	_camera = camera
	_half_size = half_size


func _exit_tree() -> void:
	set_speed(1)
	_camera.flight = null


func watch(car: Car) -> void:
	_camera.flight = null
	_wreck_time = 0.0
	if car != watched:
		watched = car
		turned_to.emit(car)


func watch_number(index: int) -> void:
	var cars := fight.cars()
	if index < cars.size() and not fight.tally.of(cars[index]).is_out:
		watch(cars[index])


func toggle_free_camera() -> void:
	_camera.flight = null if is_flying() else FreeFlight.new(_camera, _half_size)


func is_flying() -> bool:
	return _camera.flight != null


## Twice as many steps, not longer ones, so the cars drive the same as always.
func set_speed(times: int) -> void:
	speed = times
	Engine.time_scale = times
	Engine.physics_ticks_per_second = _ticks * times
	Engine.max_physics_steps_per_frame = 4 * times


func _process(delta: float) -> void:
	if fight.is_over():
		if speed != 1:
			set_speed(1)
		return
	# A car that is out has nothing more to show, so the camera goes to the one that wrecked it.
	if watched and fight.tally.of(watched).is_out and not is_flying():
		_wreck_time += delta
		if _wreck_time > MatchSetup.rule("watch_after"):
			_find_next()


func _unhandled_input(event: InputEvent) -> void:
	for i in KEYS.size():
		if event.is_action_pressed(KEYS[i]):
			watch_number(i)
	if event.is_action_pressed(&"free_camera"):
		toggle_free_camera()
	elif event.is_action_pressed(&"watch_speed") and not fight.is_over():
		set_speed(1 if speed > 1 else FAST)


func _find_next() -> void:
	var killer := watched.health.wrecked_by
	if is_instance_valid(killer) and fight.tally.has(killer) and not fight.tally.of(killer).is_out:
		watch(killer)
		return
	for line: Tally.Line in fight.tally.alive():
		watch(line.car)
		return
