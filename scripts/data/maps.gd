class_name Maps
extends RefCounted
## The maps a player can choose. The choice survives loading the scene again.

const IDS: Array[String] = ["sunset_docks", "test_arena"]
const FILE := "res://data/maps/%s.json"

static var chosen: String = IDS[0]
static var _facts: Dictionary = {}  ## Name, size and most cars of every map.


static func file(id: String) -> String:
	return FILE % id


static func title(id: String) -> String:
	if not _facts.has(id):
		var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file(id)))
		_facts[id] = {"title": map["display_name"], "size": map.get("size", ""), "max_cars": int(map.get("max_cars", 0)), "half_size": map["half_size"]}
	return _facts[id]["title"]


## The first map with targets, or the first one for matches.
static func first(with_targets: bool) -> String:
	for id in IDS:
		if Practice.has_targets(id) == with_targets:
			return id
	return IDS[0]


## The maps for matches.
static func arenas() -> Array:
	return IDS.filter(func(id: String) -> bool: return not Practice.has_targets(id))


static func info(id: String) -> Dictionary:
	title(id)
	return _facts[id]
