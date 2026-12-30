class_name SimLog
extends RefCounted
## Watches the bots in the simulation: mines, decisions, where the damage comes from, and special moves that hit.
## It only listens, so the game itself stays the same.

const SHORT := 2.0  ## Seconds. A decision that ends sooner looks undecided.
const SEEN := 0.5  ## Seconds a driver had the mine in sight before it hit.
const SIGHT := 45.0
const STANDING_KMH := 6.0
const CROWDED := 28.0  ## Metres. A sniper does not want anyone this close.

var _cars: Array[Car] = []
var _time: float = 0.0
var _step: int = 0
var _alive_time: Dictionary = {}  ## Driver to seconds, and so on for all others.
var _standing: Dictionary = {}
var _decisions: Dictionary = {}
var _short: Dictionary = {}
var _now: Dictionary = {}  ## Car to [action, since when].
var _damage: Dictionary = {}  ## Driver to {source: amount}.
var _last_hurt: Array = [null, 0.0, -1]  ## Attacker, amount and frame.
var _uses: Dictionary = {}
var _hits: Dictionary = {}
var _struck: Dictionary = {}  ## Cars whose running Stampede has hit somebody.
var _lonely: Dictionary = {}  ## Driver to the seconds without anyone it knows of.
var _searches: Dictionary = {}
var _nobody: Dictionary = {}  ## Car to true while it knows of nobody.
var _drifting: Dictionary = {}
var _drifts: Dictionary = {}
var _was_drifting: Dictionary = {}
var _crowded: Dictionary = {}
var _visits: Dictionary = {}  ## How often somebody came close.
var _was_crowded: Dictionary = {}
var _mines := {"laid": 0, "hit": 0, "own": 0, "seen": 0}
var _mine_hits: Dictionary = {}
var _sight: Dictionary = {}  ## Mine to {car: seconds in sight}.


func start_match(cars: Array[Car]) -> void:
	_cars = cars.duplicate()
	_now.clear()
	_sight.clear()
	for car in _cars:
		car.health.damaged.connect(_on_damaged)
		car.gun.fired.connect(_on_fired.bind(car))
		car.ability.started.connect(_on_started.bind(car))
		if car.ability is SkyStrike:
			(car.ability as SkyStrike).marked.connect(func(eagle: DivingEagle) -> void: eagle.landed.connect(_on_landed.bind(_id(car), car.get_instance_id(), eagle.radius)))
		elif car.ability is VenomSting:
			(car.ability as VenomSting).struck.connect(func(_from: Vector3, _to: Vector3, victim: Car) -> void: _add(_hits, car, int(victim != null)))
		elif car.ability is Stampede:
			(car.ability as Stampede).struck.connect(func(_victim: Car) -> void:
				_add(_hits, car, int(not _struck.get(car, false)))
				_struck[car] = true)


func watch(delta: float) -> void:
	_time += delta
	_step += 1
	for car in _cars:
		if not car.health.alive:
			_now.erase(car)
			continue
		_add(_alive_time, car, delta)
		if absf(car.speed_kmh()) < STANDING_KMH:
			_add(_standing, car, delta)
		_watch_decision(car)
		_add(_drifting, car, delta * int(car.drifting))
		_add(_drifts, car, int(car.drifting and not _was_drifting.get(car, false)))
		_was_drifting[car] = car.drifting
		var is_crowded := _cars.any(func(other: Car) -> bool: return other != car and other.health.alive and other.global_position.distance_to(car.global_position) < CROWDED)
		_add(_crowded, car, delta * int(is_crowded))
		_add(_visits, car, int(is_crowded and not _was_crowded.get(car, false)))
		_was_crowded[car] = is_crowded
		var is_lonely := (car.driver as BotDriver).brain.target == null
		_add(_lonely, car, delta * int(is_lonely))
		_add(_searches, car, int(is_lonely and not _nobody.get(car, false)))
		_nobody[car] = is_lonely
	if _step % 6 == 0:
		_watch_mines(delta * 6.0)


func _watch_decision(car: Car) -> void:
	var action: int = (car.driver as BotDriver).brain.action
	if not _now.has(car):
		_now[car] = [action, _time]
	elif _now[car][0] != action:
		_add(_decisions, car)
		_add(_short, car, int(_time - float(_now[car][1]) < SHORT))
		_now[car] = [action, _time]


func _watch_mines(delta: float) -> void:
	for mine: Mine in _cars[0].get_tree().get_nodes_in_group(&"mines"):
		if not _sight.has(mine):
			_sight[mine] = {}
			_mines["laid"] += 1
			mine.burst.connect(func(_at: Vector3) -> void: _on_mine_hit(mine))
		for car in _cars:
			var at := mine.global_position + Vector3.UP * 0.4
			if car.health.alive and car.global_position.distance_to(at) < SIGHT and absf(BotMoves.angle_to(car, at)) < 0.9 and (car.driver as BotDriver).senses.can_see(at):
				_sight[mine][car] = _sight[mine].get(car, 0.0) + delta


func _on_mine_hit(mine: Mine) -> void:
	var victim := _cars[0]
	for car in _cars:
		if mine._distance_to(car) < mine._distance_to(victim):
			victim = car
	_mines["hit"] += 1
	_mines["own"] += int(mine.shooter == victim)
	_mines["seen"] += int(_sight[mine].get(victim, 0.0) > SEEN)
	_add(_mine_hits, victim)


func _on_damaged(amount: float, attacker: Car) -> void:
	_last_hurt = [attacker, amount, Engine.get_physics_frames()]
	if attacker and attacker in _cars:
		_add_damage(attacker, "all", amount)


## The damage of a bullet comes right before this signal.
func _on_fired(_from: Vector3, _to: Vector3, hit: Dictionary, car: Car) -> void:
	var is_storm := car.ability is BulletStorm and car.ability.is_active()
	if hit.is_empty() or not hit.collider is Car:
		return
	if is_storm:
		_add(_hits, car, 1.0 / (float(car.ability.rules["fire_rate"]) * float(car.ability.rules["duration"])))
	if _last_hurt[0] == car and _last_hurt[2] == Engine.get_physics_frames():
		_add_damage(car, "storm" if is_storm else "gun", _last_hurt[1])
		_last_hurt = [null, 0.0, -1]


func _on_started(car: Car) -> void:
	_struck[car] = false
	_add(_uses, car)


func _on_landed(at: Vector3, id: String, owner_id: int, radius: float) -> void:
	var reached := _cars.any(func(other: Variant) -> bool:
		return is_instance_valid(other) and other.get_instance_id() != owner_id and other.health.alive \
			and Vector2(other.global_position.x - at.x, other.global_position.z - at.z).length() - other.data.hit_size.x * 0.5 <= radius)
	_hits[id] = _hits.get(id, 0.0) + int(reached)


func _add_damage(car: Car, source: String, amount: float) -> void:
	var list: Dictionary = _damage.get_or_add(_id(car), {})
	list[source] = list.get(source, 0.0) + amount


func _add(list: Dictionary, car: Car, amount: float = 1.0) -> void:
	list[_id(car)] = list.get(_id(car), 0.0) + amount


func _id(car: Car) -> String:
	return (car.driver as BotDriver).id


func report() -> void:
	print("mines: %d laid, %d hit somebody, %d of them the owner, %d had been in sight" % [_mines["laid"], _mines["hit"], _mines["own"], _mines["seen"]])
	for id: String in Bots.ids():
		print("%-7s knows of nobody %2.0f%% of the time, %.1f s each" % [id, 100.0 * _lonely.get(id, 0.0) / maxf(_alive_time.get(id, 0.0), 1.0), _lonely.get(id, 0.0) / maxf(_searches.get(id, 0.0), 1.0)])
		var alive: float = maxf(_alive_time.get(id, 0.0), 1.0)
		print("%-7s drifts %.1f times per minute, %.1f%% of the time. Somebody within %d m %.0f%% of the time, %.1f s each" % [id, _drifts.get(id, 0.0) / alive * 60.0, 100.0 * _drifting.get(id, 0.0) / alive, CROWDED, 100.0 * _crowded.get(id, 0.0) / alive, _crowded.get(id, 0.0) / maxf(_visits.get(id, 0.0), 1.0)])
		var minutes: float = maxf(_alive_time.get(id, 0.0), 1.0) / 60.0
		var all: float = maxf(_damage.get(id, {}).get("all", 0.0), 1.0)
		print("%-7s %.1f decisions per minute, %2.0f%% of them short. Stands still %2.0f%%. Gun %2.0f%% of the damage. Move hits %2.0f%% of %d. Mines %d" % [
			id, _decisions.get(id, 0.0) / minutes, 100.0 * _short.get(id, 0.0) / maxf(_decisions.get(id, 0.0), 1.0),
			100.0 * _standing.get(id, 0.0) / (minutes * 60.0), 100.0 * _damage.get(id, {}).get("gun", 0.0) / all,
			100.0 * _hits.get(id, 0.0) / maxf(_uses.get(id, 0.0), 1.0), _uses.get(id, 0.0), _mine_hits.get(id, 0.0)])
