extends Node
## Graphics quality and frame rate. The numbers live in data/graphics.json.

signal changed

const LEVELS_FILE := "res://data/graphics.json"
const LEVELS: Array[String] = ["low", "medium", "high"]

var level: String = "low"
var levels: Dictionary = {}
var shadows: bool = false
var outlines: bool = false
var effects: bool = true
var props_detail: bool = true
var frame_rate: int = 60:  ## The most frames per second. 0 means no limit.
	set(value):
		frame_rate = value
		Engine.max_fps = value
		changed.emit()
var is_measuring: bool = false:  ## The FPS test needs a fixed picture and no limit.
	set(value):
		is_measuring = value
		Engine.max_fps = 0 if value else frame_rate
		auto_scale.reset()

var auto_scale := AutoScale.new()


func _ready() -> void:
	levels = JSON.parse_string(FileAccess.get_file_as_string(LEVELS_FILE))
	auto_scale.rules = levels["auto_scale"]
	Engine.max_fps = frame_rate
	apply("medium")


func apply(new_level: String) -> void:
	level = new_level
	var values: Dictionary = levels[level]
	shadows = values["shadows"]
	outlines = values["outlines"]
	effects = values["effects"]
	props_detail = values["props_detail"]
	var view := get_viewport()
	auto_scale.start(values["resolution_scale"], values.get("lowest_scale", values["resolution_scale"]))
	view.scaling_3d_scale = auto_scale.scale
	view.msaa_3d = Viewport.MSAA_2X if values["antialiasing"] else Viewport.MSAA_DISABLED
	ModelTools.refresh_outlines()
	changed.emit()


## Only during a fight. In a menu nothing moves, and the picture should be sharp there.
func _process(_delta: float) -> void:
	if get_tree().paused or is_measuring:
		auto_scale.pause()
		return
	if auto_scale.watch(Time.get_ticks_usec(), frame_rate if frame_rate > 0 else 60):
		get_viewport().scaling_3d_scale = auto_scale.scale
