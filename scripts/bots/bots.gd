class_name Bots
extends RefCounted
## The characters and difficulties of data/bots.json.

const RULES := "bots"

static var difficulty: String = "normal"


static func ids() -> Array:
	return Rules.read(RULES)["bots"].keys()


static func info(id: String) -> Dictionary:
	return Rules.read(RULES)["bots"][id]


static func rule(name: String) -> float:
	return Rules.read(RULES)[name]


static func levels() -> Dictionary:
	return Rules.read(RULES)["difficulties"]


## What the drivers of a difficulty have learned, or the usual value when it is not named there.
static func wit(level: Dictionary, name: String, usual: Variant) -> Variant:
	return level.get("wits", {}).get(name, usual)


static func color(id: String) -> Color:
	return Color(info(id)["color"])


## The name of the picture of a bot in its car. A car in another paint has a picture of its own.
static func picture(id: String) -> String:
	return "bot_%s" % id if info(id)["paint_hue"] > 0.0 else "car_%s" % info(id)["car"]


## Different characters in a random order.
static func draw(count: int) -> Array:
	var all := ids()
	all.shuffle()
	return all.slice(0, count)
