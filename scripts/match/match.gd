class_name Match
extends Session
## A match against bots, from the countdown to the winner. The mode and the drivers come from MatchSetup.

signal spoke(car: Car, text: String, kind: String)
signal counted(number: int)  ## 3, 2, 1 and then 0 for the start.
signal ended
signal finished  ## The end has been shown for a moment, so the result can come.

enum Stage { WAITING, COUNTDOWN, RUNNING, OVER, DONE }

const START_HEIGHT := 0.4

var stage := Stage.WAITING
var tally := Tally.new()
var time_left: float = 0.0
var duration: float = 0.0
var mode: Dictionary = {}

var _wait: float = 0.0
var _count: int = 0
var _has_player: bool = true


## Puts everybody on a random start. The match begins after the countdown.
## The simulation chooses the bots itself and leaves the player out.
func start(chosen: Array = [], with_player := true) -> void:
	stop()
	mode = MatchSetup.info()
	duration = MatchSetup.duration
	time_left = duration
	tally = Tally.new()
	tally.respawns = mode["respawns"]
	_has_player = with_player
	if with_player:
		var player: Car = _main.player
		player.revive(_free_spawn(player).translated(Vector3.UP * START_HEIGHT))
		player.health.protection = 0.0
		tally.add(player)
		listen_to(player)
	for id: String in (chosen if not chosen.is_empty() else MatchSetup.opponents()):
		var info := Bots.info(id)
		var spawn := _free_spawn(null).translated(Vector3.UP * START_HEIGHT)
		var car: Car = _main.make_car(spawn, make_driver(id), info["name"], info["paint_hue"], true, load("res://data/cars/%s.tres" % info["car"]))
		_add_rival(car)
		tally.add(car)
		listen_to(car)
	for car in cars():
		car.health.scale_to(mode["hp_factor"], car.data)
	_freeze(true)
	stage = Stage.COUNTDOWN
	_wait = MatchSetup.rule("countdown")
	_count = ceili(_wait) + 1


func stop() -> void:
	super()
	stage = Stage.WAITING
	if is_instance_valid(_main.player):
		_main.player.frozen = false


func make_driver(id: String) -> BotDriver:
	return BotDriver.new(id, Bots.difficulty, _main.items, _main.arena.routes)


func is_running() -> bool:
	return stage == Stage.RUNNING


func is_over() -> bool:
	return stage == Stage.OVER or stage == Stage.DONE


## The player's car first, then the bots in the order of the setup.
func cars() -> Array[Car]:
	var list: Array[Car] = []
	if _has_player:
		list.append(_main.player)
	list.append_array(rivals)
	return list


func watch_player(car: Car) -> void:
	super(car)
	car.health.damaged.connect(_on_hurt.bind(car))


func _add_rival(car: Car) -> void:
	super(car)
	car.health.damaged.connect(_on_hurt.bind(car))


func _on_hurt(amount: float, attacker: Car, car: Car) -> void:
	if stage == Stage.RUNNING:
		tally.hurt(car, amount, attacker)


## Shows what a bot says, and lets it use its horn.
func listen_to(car: Car) -> void:
	var driver := car.driver as BotDriver
	if driver and not car.is_mine:
		driver.spoke.connect(func(text: String, kind: String) -> void:
			spoke.emit(car, text, kind)
			if kind == "grudge":
				_main.honk(car))


func _physics_process(delta: float) -> void:
	match stage:
		Stage.COUNTDOWN: _count_down(delta)
		Stage.RUNNING:
			tally.time += delta
			time_left = maxf(time_left - delta, 0.0)
			super(delta)
			if time_left <= 0.0 or (not mode["respawns"] and tally.alive().size() <= 1):
				_end()
		Stage.OVER:
			_wait -= delta
			if _wait <= 0.0:
				stage = Stage.DONE
				finished.emit()


func _count_down(delta: float) -> void:
	_wait -= delta
	var number := maxi(ceili(_wait), 0)
	if number != _count:
		_count = number
		counted.emit(number)
	if _wait <= 0.0:
		stage = Stage.RUNNING
		_freeze(false)
		# The special moves fill up from the start, not during the countdown.
		for car in cars():
			car.ability.reset()


func _end() -> void:
	stage = Stage.OVER
	_wait = MatchSetup.rule("end_time")
	_waiting.clear()
	player_respawn = 0.0
	for car in cars():
		car.health.immortal = true
	_freeze(true)
	var best := tally.winner()
	if best and best.driver is BotDriver and not best.is_mine:
		(best.driver as BotDriver).say_now("win")
	ended.emit()


func _freeze(frozen: bool) -> void:
	for car in cars():
		car.frozen = frozen


func _on_destroyed(attacker: Car, car: Car) -> void:
	if car.is_queued_for_deletion() or stage != Stage.RUNNING or not tally.has(car):
		return
	tally.wreck(car, attacker)
	if attacker and attacker != car and attacker.driver is BotDriver:
		(attacker.driver as BotDriver).on_kill(car)
	super(attacker, car)
	if not mode["respawns"]:
		_waiting.erase(car)


func _on_return(car: Car) -> void:
	if car.driver is BotDriver:
		(car.driver as BotDriver).start_over()


## A random start that is far enough from everyone else.
func _free_spawn(mover: Car) -> Transform3D:
	var options: Array = _main.arena.spawns.duplicate()
	options.shuffle()
	var gap: float = _main.arena.map.get("min_spawn_distance", 30.0)
	for spawn: Transform3D in options:
		var nearest := INF
		for car: Car in get_tree().get_nodes_in_group(&"cars"):
			if car != mover:
				nearest = minf(nearest, car.global_position.distance_to(spawn.origin))
		if nearest >= gap:
			return spawn
	return _safest_spawn(mover)
