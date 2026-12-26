class_name Items
extends RefCounted
## The kinds of items and their numbers, from data/items.json.

const MODEL := "res://assets/models/item_%s.glb"
const TEXTURE := "res://assets/textures/item_%s.png"

static var _icons: Dictionary = {}


static func rule(key: String) -> float:
	return Rules.read("items")[key]


static func kinds() -> Dictionary:
	return Rules.read("items")["kinds"]


static func info(kind: String) -> Dictionary:
	return kinds()[kind]


static func color(kind: String) -> Color:
	return Color(info(kind)["color"] as String)


## Weapons go into a slot. Everything else works at once.
static func is_weapon(kind: String) -> bool:
	return info(kind).has("gives")


## Two missiles lie on a pad, side by side around its middle.
static func model_offsets(kind: String) -> Array[Vector3]:
	if kind == "homing_missile":
		return [Vector3(-0.24, 0.0, 0.0), Vector3(0.24, 0.0, 0.0)]
	return [Vector3.ZERO]


## The pictures are kept, because a canvas does not hold on to what it draws.
static func icon(kind: String) -> Texture2D:
	if not _icons.has(kind):
		_icons[kind] = load("res://assets/ui/item_%s.png" % kind)
	return _icons[kind]


static func build_model(kind: String) -> Node3D:
	return ModelTools.build(load(MODEL % kind), load(TEXTURE % kind), null, true)
