class_name Brawl
extends Session
## A free fight against bots. Every destroyed car comes back, and kills are counted without a winner.
## The rules of a real match follow in v0.6.0.

signal spoke(car: Car, text: String)

const BOTS := 3
const START_HEIGHT := 0.4

var kills: Dictionary = {}  ## Car to a number.
var deaths: Dictionary = {}

var _chosen: Array = []


## Tests can choose the characters. Otherwise they are drawn at random.
func start(chosen: Array = []) -> void:
	if not rivals.is_empty():
		return
	_chosen = chosen if not chosen.is_empty() else Bots.draw(BOTS)
	for id: String in _chosen:
		var info := Bots.info(id)
		var driver := BotDriver.new(id, Bots.difficulty, _main.items, _main.arena.routes)
		var spawn := _free_spawn()
		var car: Car = _main.make_car(spawn.translated(Vector3.UP * START_HEIGHT), driver, info["name"], info["paint_hue"], true, load("res://data/cars/%s.tres" % info["car"]))
		_add_rival(car)
		driver.spoke.connect(func(text: String, kind: String) -> void:
			spoke.emit(car, text)
			if kind == "grudge":
				_main.honk(car))


func stop() -> void:
	super()
	kills.clear()
	deaths.clear()


## Another difficulty means new bots and a new count.
func restart() -> void:
	stop()
	start()


func score() -> String:
	return "KILLS  %d    WRECKED  %d" % [kills.get(_main.player, 0), deaths.get(_main.player, 0)]


func _on_destroyed(attacker: Car, car: Car) -> void:
	if car.is_queued_for_deletion():
		return
	deaths[car] = deaths.get(car, 0) + 1
	if attacker and attacker != car:
		kills[attacker] = kills.get(attacker, 0) + 1
		if attacker.driver is BotDriver:
			(attacker.driver as BotDriver).on_kill(car)
	super(attacker, car)


func _on_return(car: Car) -> void:
	if car.driver is BotDriver:
		(car.driver as BotDriver).start_over()


## A random start that is far enough from everyone else.
func _free_spawn() -> Transform3D:
	var options: Array = _main.arena.spawns.duplicate()
	options.shuffle()
	var gap: float = _main.arena.map.get("min_spawn_distance", 30.0)
	for spawn: Transform3D in options:
		var nearest := INF
		for car: Car in get_tree().get_nodes_in_group(&"cars"):
			nearest = minf(nearest, car.global_position.distance_to(spawn.origin))
		if nearest >= gap:
			return spawn
	return _safest_spawn(null)
