class_name Spectator
extends Node
## Watching a match: which car the camera follows, and the free camera.

signal turned_to(car: Car)

const KEYS: Array[StringName] = [&"watch_1", &"watch_2", &"watch_3", &"watch_4"]

var fight: Match
var watched: Car

var _camera: ChaseCamera
var _half_size: float
var _wreck_time: float = 0.0


func _init(current: Match, camera: ChaseCamera, half_size: float) -> void:
	fight = current
	_camera = camera
	_half_size = half_size


func _exit_tree() -> void:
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


func _process(delta: float) -> void:
	if fight.is_over():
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


func _find_next() -> void:
	var killer := watched.health.wrecked_by
	if is_instance_valid(killer) and fight.tally.has(killer) and not fight.tally.of(killer).is_out:
		watch(killer)
		return
	for line: Tally.Line in fight.tally.alive():
		watch(line.car)
		return
