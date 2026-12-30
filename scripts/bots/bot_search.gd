class_name BotSearch
extends RefCounted
## Remembers which parts of the map were empty a moment ago. The minimap shows every car within its ring, so a part
## inside the ring without a dot is not worth another look. The search goes on where it has not looked for longest.

const CELL := 20.0
const OLDEST := 60.0  ## Seconds. After that a place counts as never seen.

var _car: Car
var _senses: BotSenses
var _half: float = 0.0
var _count: int = 0
var _ages := PackedFloat32Array()
var _reach := float(Rules.combat("minimap_range"))
var _wait: float = 0.0


func _init(car: Car, senses: BotSenses, routes: RouteMap) -> void:
	_car = car
	_senses = senses
	if routes:
		_half = routes.half_size()
		_count = ceili(_half * 2.0 / CELL)
		_ages.resize(_count * _count)
		reset()


func reset() -> void:
	_ages.fill(OLDEST)


func update(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	var step := Bots.rule("see_interval")
	_wait += step
	var here := BotMoves.flat(_car.global_position)
	for i in _ages.size():
		_ages[i] = 0.0 if _middle(i).distance_to(here) < _reach else minf(_ages[i] + step, OLDEST)


## How long ago the area around a place was on its minimap: 0 is right now, and 1 is very long ago.
func staleness(at: Vector3) -> float:
	var sum := 0.0
	var cells := 0
	for i in _ages.size():
		if _middle(i).distance_to(at) < _reach * 0.8:
			sum += _ages[i]
			cells += 1
	return sum / (cells * OLDEST) if cells > 0 else 1.0


## Somebody was seen here not long ago, 0 to 1. After a while that car is somewhere else.
func clue_at(at: Vector3) -> float:
	var best := 0.0
	for one: BotSenses.Sighting in _senses.known.values():
		var fresh := 1.0 - one.age / Bots.rule("clue_time")
		best = maxf(best, fresh * clampf(1.5 - at.distance_to(BotMoves.flat(one.place)) / _reach, 0.0, 1.0))
	return best


func _middle(index: int) -> Vector3:
	return Vector3((index % _count + 0.5) * CELL - _half, 0.0, (index / _count + 0.5) * CELL - _half)
