class_name Maps
extends RefCounted
## The maps a player can choose. The choice survives loading the scene again.

const IDS: Array[String] = ["sunset_docks", "test_arena"]
const FILE := "res://data/maps/%s.json"

static var chosen: String = IDS[0]
static var _titles: Dictionary = {}


static func file(id: String) -> String:
	return FILE % id


static func title(id: String) -> String:
	if not _titles.has(id):
		_titles[id] = JSON.parse_string(FileAccess.get_file_as_string(file(id)))["display_name"]
	return _titles[id]
