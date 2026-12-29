class_name SettingsPanel
extends VBoxContainer
## Graphics quality and the list of keys. It is the same in the menu and in the pause.

const KEYS := [
	["W A S D or arrows", "Drive"],
	["Mouse", "Aim, 30 degrees to each side"],
	["Left click", "Fire"],
	["Right click", "Special move. Hold to aim (TALON, STINGER)"],
	["F or K", "Use your item, or cancel the aiming"],
	["Mouse wheel", "Change to your other item"],
	["J", "Fire straight ahead"],
	["Shift", "Turbo"],
	["Space", "Drift (refills turbo faster)"],
	["C", "Look back"],
	["Hold R", "Get unstuck (almost stopped)"],
	["Hold Tab", "Who has how many kills"],
	["Esc", "Pause"],
]

var _rates := ChoiceRow.new((Graphics.levels["frame_rates"] as Array).map(func(rate: float) -> Array: return [int(rate), "%d" % rate if rate > 0.0 else "OFF"]), 20, 8)
var _levels := ChoiceRow.new([["low", "LOW"], ["medium", "MEDIUM"], ["high", "HIGH"]], 20, 8)


func _ready() -> void:
	add_theme_constant_override(&"separation", 2)
	add_child(UiStyle.label("GRAPHICS", 26))
	_levels.picked.connect(func(level: String) -> void: Graphics.apply(level))
	Graphics.changed.connect(_mark_level)
	_mark_level()
	add_child(_levels)
	add_child(UiStyle.label("FPS LIMIT", 26))
	_rates.picked.connect(func(rate: int) -> void: Graphics.frame_rate = rate)
	add_child(_rates)
	add_child(UiStyle.label("CONTROLS", 26))
	for line: Array in KEYS:
		var row := Screen.row(4)
		var key := UiStyle.label(line[0], 18, UiStyle.YELLOW)
		key.custom_minimum_size.x = 172
		row.add_child(key)
		row.add_child(UiStyle.label(line[1], 18, Color.WHITE, false))
		add_child(row)


func _mark_level() -> void:
	_levels.mark(Graphics.level)
	_rates.mark(Graphics.frame_rate)
