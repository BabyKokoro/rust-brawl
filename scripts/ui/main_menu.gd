class_name MainMenu
extends Screen
## The first screen. The chosen car turns in the middle.

signal play_pressed
signal training_pressed
signal test_pressed
signal car_picked(data: CarData)

enum Page { CAR, SETTINGS, REPORT }

const MARGIN := 44.0

var _report_box: VBoxContainer
var _cars: Array[CarData]
var _car_card: CarCard
var _settings := SettingsPanel.new()
var _settings_button: Button
var _first_car: CarData


func _init(cars: Array[CarData], first_car: CarData) -> void:
	super()
	_cars = cars
	_first_car = first_car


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
	column.add_child(UiStyle.label("Version %s: Sharper bots" % version, 22, UiStyle.MUTED, false))
	_first = _add_button(column, "PLAY", 46, play_pressed.emit, true)
	_add_button(column, "TRAINING", 28, training_pressed.emit)
	_settings_button = _add_button(column, "SETTINGS", 28, func() -> void: _show_page(Page.SETTINGS if _car_card.visible else Page.CAR))
	_add_button(column, "FPS TEST (80 seconds)", 22, test_pressed.emit)
	return column


func _add_button(parent: Control, text: String, size: int, action: Callable, main := false) -> Button:
	var button := UiStyle.button(text, size, main)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _make_right() -> Control:
	var panel := UiStyle.panel(22)
	var stack := VBoxContainer.new()
	panel.add_child(stack)
	_car_card = CarCard.new(_cars, _first_car)
	_car_card.picked.connect(car_picked.emit)
	stack.add_child(_car_card)
	_settings.custom_minimum_size.x = CarCard.WIDTH
	stack.add_child(_settings)
	_report_box = VBoxContainer.new()
	_report_box.add_theme_constant_override(&"separation", 6)
	stack.add_child(_report_box)
	return panel


func _show_page(page: Page) -> void:
	_car_card.visible = page == Page.CAR
	_settings.visible = page == Page.SETTINGS
	_report_box.visible = page == Page.REPORT
	_settings_button.text = "SETTINGS" if page == Page.CAR else "CARS"


## The car was changed on another screen.
func show_car(data: CarData) -> void:
	_car_card.show_car(data)


func open() -> void:
	_show_page(Page.CAR)
	super()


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
