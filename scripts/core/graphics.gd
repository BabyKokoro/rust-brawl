extends Node
## Graphics quality and frame rate. The numbers live in data/graphics.json.

signal changed

const LEVELS_FILE := "res://data/graphics.json"
const SCALE := "medium_scale"  ## The name in the saved data.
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
		if value:
			auto_scale.show_full()
		else:
			auto_scale.reset()

var is_still: bool = false:  ## The menus draw one car, so even a slow computer can show it at its sharpest.
	set(value):
		is_still = value
		_set_sharpness()

var is_driving: bool = false  ## Loading a map is always slow, and in a menu nothing moves. Neither says anything about the graphics card.
var auto_scale := AutoScale.new()


func _ready() -> void:
	levels = JSON.parse_string(FileAccess.get_file_as_string(LEVELS_FILE))
	auto_scale.rules = levels["auto_scale"]
	Engine.max_fps = frame_rate
	apply("medium")


## Starts with the sharpness that ran smoothly on this computer the last time.
func recall() -> void:
	auto_scale.known = Save.read(SCALE, 1.0)


func apply(new_level: String) -> void:
	level = new_level
	var values: Dictionary = levels[level]
	shadows = values["shadows"]
	outlines = values["outlines"]
	effects = values["effects"]
	props_detail = values["props_detail"]
	auto_scale.start(values["resolution_scale"], values.get("lowest_scale", values["resolution_scale"]))
	if is_measuring:
		auto_scale.show_full()
	_set_sharpness()
	ModelTools.refresh_outlines()
	changed.emit()


func _set_sharpness() -> void:
	var view := get_viewport()
	view.scaling_3d_scale = 1.0 if is_still else auto_scale.scale
	view.msaa_3d = Viewport.MSAA_4X if is_still else (Viewport.MSAA_2X if levels[level]["antialiasing"] else Viewport.MSAA_DISABLED)


func _process(_delta: float) -> void:
	if not is_driving or get_tree().paused or is_measuring:
		auto_scale.pause()
		return
	if auto_scale.watch(Time.get_ticks_usec(), frame_rate if frame_rate > 0 else 60):
		get_viewport().scaling_3d_scale = auto_scale.scale
		Save.write(SCALE, auto_scale.known)
