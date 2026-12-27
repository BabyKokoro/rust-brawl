class_name MatchSetup
extends RefCounted
## Everything chosen before a match. It survives loading another map.

const PLAYER := ""  ## The driver when nobody but you drives your car.
const FEWEST := 2

static var mode: String = "last_car_standing"
static var duration: int = 300
static var car_count: int = 4
static var driver: String = PLAYER
static var rivals: Array = []  ## Bot ids, one for every place. The match uses the first car_count - 1.


static func modes() -> Dictionary:
	return Rules.read("modes")["modes"]


static func info() -> Dictionary:
	return modes()[mode]


static func rule(name: String) -> float:
	return Rules.read("modes")[name]


## The bots of the next match. Nobody is there twice.
static func opponents() -> Array:
	_repair()
	return rivals.slice(0, car_count - 1)


static func shuffle() -> void:
	rivals = Bots.ids().filter(func(id: String) -> bool: return id != driver)
	rivals.shuffle()


## Puts the next free bot on one place. A bot that already plays changes places with it.
static func swap_rival(index: int) -> void:
	_repair()
	var next := (index + 1) % rivals.size()
	# Prefer someone who would not play otherwise.
	if rivals.size() > car_count - 1:
		next = car_count - 1
	var old: String = rivals[index]
	rivals[index] = rivals[next]
	rivals.remove_at(next)
	rivals.insert(rivals.size() if next == car_count - 1 else next, old)


static func set_driver(id: String) -> void:
	driver = id
	_repair()


static func next_driver() -> void:
	var ids := Bots.ids()
	set_driver(ids[(ids.find(driver) + 1) % ids.size()])


## Keeps the list complete, without the bot that drives your own car.
static func _repair() -> void:
	rivals = rivals.filter(func(id: String) -> bool: return id != driver and Bots.ids().has(id))
	for id: String in Bots.ids():
		if id != driver and not rivals.has(id):
			rivals.append(id)
