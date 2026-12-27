class_name MatchSetup
extends RefCounted
## Everything chosen before a match. It survives loading another map.

const FEWEST := 2

static var mode: String = "last_car_standing"
static var duration: int = 300
static var car_count: int = 4
static var is_ai: bool = false  ## A bot drives your car, and you watch.
static var rivals: Array = []  ## Bot ids, one for every place. The match uses the first car_count - 1 that may play.
static var car_id: String = "ember"  ## Your own car.


static func modes() -> Dictionary:
	return Rules.read("modes")["modes"]


static func info() -> Dictionary:
	return modes()[mode]


static func rule(name: String) -> float:
	return Rules.read("modes")[name]


## The bots of the next match. Nobody is there twice, and in most modes no car is either.
static func opponents() -> Array:
	return rivals_free().slice(0, car_count - 1)


## The bots that may drive against your car, in their order. The driver of your own car stays away.
static func rivals_free() -> Array:
	_repair()
	return rivals.filter(func(id: String) -> bool: return info()["same_cars"] or Bots.info(id)["car"] != car_id)


## The most cars that find a driver.
static func most_cars() -> int:
	return rivals_free().size() + 1


static func shuffle() -> void:
	rivals = Bots.ids()
	rivals.shuffle()


## Puts the next free bot on one place. A bot that already plays changes places with it.
static func swap_rival(index: int) -> void:
	var free := rivals_free()
	var next := (index + 1) % free.size()
	# Prefer someone who would not play otherwise.
	if free.size() > car_count - 1:
		next = car_count - 1
	var old: String = free[index]
	free[index] = free[next]
	free.remove_at(next)
	free.insert(free.size() if next == car_count - 1 else next, old)
	rivals = free + rivals.filter(func(id: String) -> bool: return not free.has(id))


## The bot that knows a car best. It drives your car when you only want to watch.
static func bot_for(car: CarData) -> String:
	for id: String in Bots.ids():
		if Bots.info(id)["car"] == car.id:
			return id
	return Bots.ids()[0]


## The first match of the day has random bots. After that the list stays as it was chosen.
static func _repair() -> void:
	if rivals.is_empty():
		shuffle()
	rivals = rivals.filter(func(id: String) -> bool: return Bots.ids().has(id))
	for id: String in Bots.ids():
		if not rivals.has(id):
			rivals.append(id)
