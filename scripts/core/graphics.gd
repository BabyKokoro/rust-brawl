extends Node
## Graphics quality. The numbers for each level live in data/graphics.json.

signal changed

const LEVELS_FILE := "res://data/graphics.json"

var level: String = "low"
var levels: Dictionary = {}
var shadows: bool = false
var outlines: bool = false
var effects: bool = true
var props_detail: bool = true


func _ready() -> void:
	levels = JSON.parse_string(FileAccess.get_file_as_string(LEVELS_FILE))
	apply("medium")


func apply(new_level: String) -> void:
	level = new_level
	var values: Dictionary = levels[level]
	shadows = values["shadows"]
	outlines = values["outlines"]
	effects = values["effects"]
	props_detail = values["props_detail"]
	var view := get_viewport()
	view.scaling_3d_scale = values["resolution_scale"]
	view.msaa_3d = Viewport.MSAA_2X if values["antialiasing"] else Viewport.MSAA_DISABLED
	ModelTools.refresh_outlines()
	changed.emit()
