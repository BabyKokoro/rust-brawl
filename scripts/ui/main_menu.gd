class_name MainMenu
extends CanvasLayer
## Start and pause menu for the test build. The chosen car turns in the middle of the screen.

signal drive_pressed
signal test_pressed
signal car_picked(data: CarData)
signal map_picked(id: String)
signal difficulty_picked(id: String)

enum Page { CAR, CONTROLS, REPORT }

const MARGIN := 44.0

const CONTROLS := [
	["W A S D or arrows", "Drive"],
	["Mouse", "Aim, 30 degrees to each side"],
	["Left click", "Fire"],
	["Right click or K", "Fire the weapon you picked up"],
	["F", "Special move, when its meter is full"],
	["J", "Fire straight ahead"],
	["Shift", "Turbo"],
	["Space", "Drift (refills turbo faster)"],
	["C", "Look back"],
	["Hold R", "Get unstuck (almost stopped)"],
	["P", "Menu"],
]

var _level_buttons: Dictionary = {}
var _difficulty_buttons: Dictionary = {}
var _drive: Button
var _report_box: VBoxContainer
var _info_box: VBoxContainer
var _cars: Array[CarData]
var _car_card: CarCard
var _controls: Button
var _first_car: CarData


func _init(cars: Array[CarData], first_car: CarData) -> void:
	_cars = cars
	_first_car = first_car
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	var shade := TextureRect.new()
	shade.texture = _side_shade()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_add_side(_make_left(), Control.PRESET_LEFT_WIDE, Control.GROW_DIRECTION_END)
	_add_side(_make_right(), Control.PRESET_RIGHT_WIDE, Control.GROW_DIRECTION_BEGIN)
	_show_page(Page.CAR)


## A column over the full height that keeps its content in the middle.
func _add_side(content: Control, preset: Control.LayoutPreset, direction: Control.GrowDirection) -> void:
	var side := VBoxContainer.new()
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(side)
	side.add_child(content)
	side.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, int(MARGIN))
	side.grow_horizontal = direction


## Dark on both sides and open in the middle, where the car stands.
func _side_shade() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.03, 0.024, 0.11, 0.86))
	gradient.set_color(1, Color(0.03, 0.024, 0.11, 0.70))
	gradient.add_point(0.38, Color(0.03, 0.024, 0.11, 0.12))
	gradient.add_point(0.62, Color(0.03, 0.024, 0.11, 0.12))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 256
	texture.height = 1
	return texture


func _make_left() -> Control:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 372
	column.add_theme_constant_override(&"separation", 12)
	var title := HBoxContainer.new()
	title.add_theme_constant_override(&"separation", 16)
	title.add_child(UiStyle.label("RUST", 60))
	title.add_child(UiStyle.label("BRAWL", 60, UiStyle.CYAN))
	column.add_child(title)
	var version: String = ProjectSettings.get_setting("application/config/version")
	column.add_child(UiStyle.label("Version %s: Smarter bots" % version, 22, UiStyle.MUTED, false))
	column.add_child(_make_maps())
	_drive = UiStyle.button("DRIVE", 44, true)
	_drive.pressed.connect(drive_pressed.emit)
	column.add_child(_drive)
	var test := UiStyle.button("FPS TEST (80 seconds)", 26)
	test.pressed.connect(test_pressed.emit)
	column.add_child(test)
	_controls = UiStyle.button("CONTROLS", 26)
	_controls.pressed.connect(func() -> void: _show_page(Page.CONTROLS if _car_card.visible else Page.CAR))
	column.add_child(_controls)
	if not Practice.has_targets(Maps.chosen):
		column.add_child(UiStyle.label("Bots", 22, UiStyle.MUTED, false))
		column.add_child(_make_difficulties())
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


func _make_maps() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	for id in Maps.IDS:
		var button := UiStyle.button(Maps.title(id), 22)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiStyle.paint_button(button, id == Maps.chosen)
		button.pressed.connect(map_picked.emit.bind(id))
		row.add_child(button)
	return row


func _make_difficulties() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	for id: String in Bots.levels():
		var button := UiStyle.button(Bots.levels()[id]["title"], 19)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_pick_difficulty.bind(id))
		row.add_child(button)
		_difficulty_buttons[id] = button
	_refresh_difficulties()
	return row


func _pick_difficulty(id: String) -> void:
	difficulty_picked.emit(id)
	_refresh_difficulties()


func _refresh_difficulties() -> void:
	for id: String in _difficulty_buttons:
		UiStyle.paint_button(_difficulty_buttons[id], id == Bots.difficulty)


func _make_right() -> Control:
	var panel := UiStyle.panel(22)
	var stack := VBoxContainer.new()
	panel.add_child(stack)
	_car_card = CarCard.new(_cars, _first_car)
	_car_card.picked.connect(car_picked.emit)
	stack.add_child(_car_card)
	_info_box = VBoxContainer.new()
	_info_box.add_theme_constant_override(&"separation", 12)
	stack.add_child(_info_box)
	_info_box.add_child(UiStyle.label("CONTROLS", 30))
	for line: Array in CONTROLS:
		var row := HBoxContainer.new()
		var key := UiStyle.label(line[0], 19, UiStyle.YELLOW)
		key.custom_minimum_size.x = 176
		row.add_child(key)
		row.add_child(UiStyle.label(line[1], 19, Color.WHITE, false))
		_info_box.add_child(row)
	_report_box = VBoxContainer.new()
	_report_box.add_theme_constant_override(&"separation", 6)
	stack.add_child(_report_box)
	return panel


func _show_page(page: Page) -> void:
	_car_card.visible = page == Page.CAR
	_info_box.visible = page == Page.CONTROLS
	_report_box.visible = page == Page.REPORT
	_controls.text = "CONTROLS" if page == Page.CAR else "CARS"


func show_menu() -> void:
	visible = true
	_drive.grab_focus()


func hide_menu() -> void:
	visible = false
	_show_page(Page.CAR)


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
	note.custom_minimum_size.x = 420
	_report_box.add_child(note)
	_report_box.add_child(UiStyle.label("Take a screenshot of this result.", 22, UiStyle.YELLOW))
	_show_page(Page.REPORT)


func _report_row(cells: PackedStringArray, color: Color) -> Control:
	var row := HBoxContainer.new()
	for cell in cells:
		var text := UiStyle.label(cell, 20, color, color == Color.WHITE)
		text.custom_minimum_size.x = 104
		row.add_child(text)
	return row


func _pick_level(level: String) -> void:
	Graphics.apply(level)
	_refresh_levels()


func _refresh_levels() -> void:
	for level: String in _level_buttons:
		UiStyle.paint_button(_level_buttons[level], level == Graphics.level)
