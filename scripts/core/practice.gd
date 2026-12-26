class_name Practice
extends Node
## Target practice: cars to shoot at, and the return of every destroyed car.

signal target_destroyed(car: Car)

const RULES := "practice"

var destroyed: int = 0
var player_respawn: float = 0.0

var _main: Node3D
var _targets: Array[Car] = []
var _places: Dictionary = {}
var _waiting: Dictionary = {}


func _init(main: Node3D) -> void:
	_main = main


func start() -> void:
	if not _targets.is_empty():
		return
	var rules := Rules.read(RULES)
	var index := 0
	for info: Dictionary in rules["targets"][_main.arena.map["id"]]:
		index += 1
		var at := Transform3D(Basis(Vector3.UP, deg_to_rad(info["at"][2])), Vector3(info["at"][0], 0.4, info["at"][1]))
		var driver := Driver.new()
		if info["drive"] == "patrol":
			var path: PackedVector3Array = _main.arena.loop_path
			driver = LoopDriver.new(path, _nearest(path, at.origin), _main.arena.routes)
			(driver as LoopDriver).pilot.speed_limit = rules["patrol_speed_kmh"]
		var car: Car = _main.make_car(at, driver, info["name"], 0.55 + 0.12 * index, true, load("res://data/cars/%s.tres" % info["car"]))
		car.collects_items = false
		_places[car] = at
		_targets.append(car)
		car.health.destroyed.connect(_on_destroyed.bind(car))


func stop() -> void:
	for car in _targets:
		_main.remove_car(car)
	_targets.clear()
	_places.clear()
	_waiting.clear()


## The player is not a target, but comes back the same way.
func watch_player(car: Car) -> void:
	car.health.destroyed.connect(_on_destroyed.bind(car))


## The player took another car.
func forget(car: Car) -> void:
	_waiting.erase(car)


func _on_destroyed(_attacker: Car, car: Car) -> void:
	_waiting[car] = Rules.combat("respawn_delay")
	if car != _main.player:
		destroyed += 1
		target_destroyed.emit(car)


func _physics_process(delta: float) -> void:
	player_respawn = _waiting.get(_main.player, 0.0)
	for car: Car in _waiting.keys():
		_waiting[car] -= delta
		if _waiting[car] <= 0.0 and (not _places.has(car) or _is_free(car)):
			_waiting.erase(car)
			car.revive(_places[car] if _places.has(car) else _safest_spawn(car))


func _is_free(car: Car) -> bool:
	for other: Car in get_tree().get_nodes_in_group(&"cars"):
		if other != car and other.global_position.distance_to((_places[car] as Transform3D).origin) < 6.0:
			return false
	return true


## The spawn that is farthest from every other car.
func _safest_spawn(car: Car) -> Transform3D:
	var best: Transform3D = _main.arena.spawns[0]
	var best_distance := -1.0
	for spawn: Transform3D in _main.arena.spawns:
		var nearest := INF
		for other: Car in get_tree().get_nodes_in_group(&"cars"):
			if other != car:
				nearest = minf(nearest, other.global_position.distance_to(spawn.origin))
		if nearest > best_distance:
			best_distance = nearest
			best = spawn
	return best


func _nearest(path: PackedVector3Array, at: Vector3) -> int:
	var best := 0
	for i in path.size():
		if path[i].distance_to(at) < path[best].distance_to(at):
			best = i
	return best
