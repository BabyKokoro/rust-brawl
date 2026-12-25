class_name Rules
extends RefCounted
## Reads the number files in data/ once and keeps them.

static var _files: Dictionary = {}


static func read(name: String) -> Dictionary:
	if not _files.has(name):
		_files[name] = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % name))
	return _files[name]


static func combat(key: String) -> float:
	return read("combat")[key]
