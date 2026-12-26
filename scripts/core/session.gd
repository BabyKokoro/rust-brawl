class_name Session
extends Node
## One stay on a map: who else is there, and the return of every destroyed car.

signal car_destroyed(car: Car, attacker: Car)

var player_respawn: float = 0.0
var rivals: Array[Car] = []

var _main: Node3D
var _places: Dictionary = {}  ## Cars that always come back to the same place.
var _waiting: Dictionary = {}


static func create(main: Node3D) -> Session:
	return Practice.new(main) if Practice.has_targets(main.arena.map["id"]) else Brawl.new(main)


func _init(main: Node3D) -> void:
	_main = main


func start() -> void:
	pass


func stop() -> void:
	for car in rivals:
		_main.remove_car(car)
	rivals.clear()
	_places.clear()
	_waiting.clear()


## What the top right corner of the HUD shows.
func score() -> String:
	return ""


## The player comes back like everyone else.
func watch_player(car: Car) -> void:
	car.health.destroyed.connect(_on_destroyed.bind(car))


## The player took another car.
func forget(car: Car) -> void:
	_waiting.erase(car)


func _add_rival(car: Car) -> void:
	rivals.append(car)
	car.health.destroyed.connect(_on_destroyed.bind(car))


func _on_destroyed(attacker: Car, car: Car) -> void:
	# A car can still be hit in the moment it leaves the game.
	if car.is_queued_for_deletion():
		return
	_waiting[car] = Rules.combat("respawn_delay")
	car_destroyed.emit(car, attacker)


func _physics_process(delta: float) -> void:
	player_respawn = _waiting.get(_main.player, 0.0)
	for car: Car in _waiting.keys():
		_waiting[car] -= delta
		if _waiting[car] <= 0.0 and (not _places.has(car) or _is_free(car)):
			_waiting.erase(car)
			car.revive(_places[car] if _places.has(car) else _safest_spawn(car))
			_on_return(car)


func _on_return(_car: Car) -> void:
	pass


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
