class_name MainMenu
extends CanvasLayer
## Start and pause menu for the test build.

signal drive_pressed
signal test_pressed

const CONTROLS := [
	["W A S D or arrows", "Drive"],
	["Mouse", "Aim, up to 30 degrees to each side"],
	["Left click", "Fire"],
	["J", "Fire straight ahead without a mouse"],
	["Shift", "Turbo"],
	["Space", "Drift (refills turbo twice as fast)"],
	["C", "Look back"],
	["Hold R", "Get unstuck (when almost stopped)"],
	["P", "Menu"],
]

var _level_buttons: Dictionary = {}
var _drive: Button
var _report_box: VBoxContainer
var _info_box: VBoxContainer


func _init() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.024, 0.11, 0.42)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 36)
	center.add_child(row)
	row.add_child(_make_left())
	row.add_child(_make_right())


func _make_left() -> Control:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 440
	column.add_theme_constant_override(&"separation", 14)
	var title := HBoxContainer.new()
	title.add_theme_constant_override(&"separation", 16)
	title.add_child(UiStyle.label("RUST", 70))
	title.add_child(UiStyle.label("BRAWL", 70, UiStyle.CYAN))
	column.add_child(title)
	var version: String = ProjectSettings.get_setting("application/config/version")
	column.add_child(UiStyle.label("Version %s: target practice" % version, 22, UiStyle.MUTED, false))
	_drive = UiStyle.button("DRIVE", 44, true)
	_drive.pressed.connect(drive_pressed.emit)
	column.add_child(_drive)
	var test := UiStyle.button("FPS TEST (70 seconds)", 26)
	test.pressed.connect(test_pressed.emit)
	column.add_child(test)
	column.add_child(UiStyle.label("Graphics", 22, UiStyle.MUTED, false))
	var levels := HBoxContainer.new()
	levels.add_theme_constant_override(&"separation", 8)
	column.add_child(levels)
	for level: String in ["low", "medium", "high"]:
		var button := UiStyle.button(level.to_upper(), 24)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_pick_level.bind(level))
		levels.add_child(button)
		_level_buttons[level] = button
	_refresh_levels()
	return column


func _make_right() -> Control:
	var panel := UiStyle.panel(28)
	panel.custom_minimum_size = Vector2(540, 0)
	var stack := VBoxContainer.new()
	panel.add_child(stack)
	_info_box = VBoxContainer.new()
	_info_box.add_theme_constant_override(&"separation", 12)
	stack.add_child(_info_box)
	_info_box.add_child(UiStyle.label("CONTROLS", 30))
	for line: Array in CONTROLS:
		var row := HBoxContainer.new()
		var key := UiStyle.label(line[0], 22, UiStyle.YELLOW)
		key.custom_minimum_size.x = 205
		row.add_child(key)
		row.add_child(UiStyle.label(line[1], 22, Color.WHITE, false))
		_info_box.add_child(row)
	_report_box = VBoxContainer.new()
	_report_box.add_theme_constant_override(&"separation", 6)
	_report_box.visible = false
	stack.add_child(_report_box)
	return panel


func show_menu() -> void:
	visible = true
	_drive.grab_focus()


func hide_menu() -> void:
	visible = false
	_report_box.visible = false
	_info_box.visible = true


func show_report(report: String, pauses: String) -> void:
	for child in _report_box.get_children():
		child.queue_free()
	_report_box.add_child(UiStyle.label("FPS TEST RESULT", 30))
	_report_box.add_child(_report_row(["GRAPHICS", "CARS", "AVERAGE", "SLOWEST"], UiStyle.MUTED))
	for line in report.split("\n"):
		_report_box.add_child(_report_row(line.split("|"), Color.WHITE))
	var size := DisplayServer.window_get_size()
	var details := "Pauses: %s\nv%s, %d x %d\n%s" % [
		pauses,
		ProjectSettings.get_setting("application/config/version"), size.x, size.y, RenderingServer.get_video_adapter_name()]
	var note := UiStyle.label(details, 17, UiStyle.MUTED, false)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 480
	_report_box.add_child(note)
	_report_box.add_child(UiStyle.label("Take a screenshot of this result.", 22, UiStyle.YELLOW))
	_info_box.visible = false
	_report_box.visible = true


func _report_row(cells: PackedStringArray, color: Color) -> Control:
	var row := HBoxContainer.new()
	for cell in cells:
		var text := UiStyle.label(cell, 22, color, color == Color.WHITE)
		text.custom_minimum_size.x = 120
		row.add_child(text)
	return row


func _pick_level(level: String) -> void:
	Graphics.apply(level)
	_refresh_levels()


func _refresh_levels() -> void:
	for level: String in _level_buttons:
		UiStyle.paint_button(_level_buttons[level], level == Graphics.level)
