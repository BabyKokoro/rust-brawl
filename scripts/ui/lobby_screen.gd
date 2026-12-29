class_name LobbyScreen
extends Screen
## The first screen: your car on the neon stage, and the way to everything else.

signal play_pressed
signal garage_pressed
signal settings_pressed
signal news_pressed
signal name_pressed
signal car_picked(data: CarData)
signal dragged(pixels: float)

const EDGE := 28

var _cars: Array[CarData]
var _car: CarData
var _name_button: Button
var _driver: Label
var _car_name: Label
var _class: Label
var _about: Label
var _driver_box: PanelContainer
var _stats := CarStats.new()
var _last: Label


func _init(cars: Array[CarData]) -> void:
	super()
	_cars = cars
	_car = cars[0]


func _ready() -> void:
	_add_shades()
	add_child(_make_drag_area())
	var page := add_page(EDGE)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rows := Screen.column(0)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(rows)
	rows.add_child(_make_top())
	rows.add_child(_make_middle())
	rows.add_child(_make_bottom())
	_add_title()
	show_car(_car)


## Dark above and below, so the text can be read on the bright stage.
func _add_shades() -> void:
	for part: Array in [[Control.PRESET_TOP_WIDE, 150.0, 0.80, 0.0], [Control.PRESET_BOTTOM_WIDE, 230.0, 0.0, 0.88]]:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(UiStyle.INK, part[2]))
		gradient.set_color(1, Color(UiStyle.INK, part[3]))
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.width = 1
		texture.height = 64
		texture.fill_to = Vector2(0.0, 1.0)
		var shade := TextureRect.new()
		shade.texture = texture
		shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shade.custom_minimum_size.y = part[1]
		shade.set_anchors_and_offsets_preset(part[0])
		add_child(shade)


func _make_drag_area() -> Control:
	var area := Control.new()
	area.set_anchors_preset(Control.PRESET_FULL_RECT)
	area.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT:
			dragged.emit((event as InputEventMouseMotion).relative.x))
	return area


func _add_title() -> void:
	var title := Screen.row(14)
	title.alignment = BoxContainer.ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_child(UiStyle.label("RUST", 44))
	title.add_child(UiStyle.label("BRAWL", 44, UiStyle.CYAN))
	add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 8)


func _make_top() -> Control:
	var line := Screen.row(12)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var left := Screen.column(4)
	line.add_child(left)
	_name_button = _small_button("", Glyph.Kind.PEN, name_pressed.emit)
	left.add_child(_name_button)
	left.add_child(UiStyle.label("v%s" % ProjectSettings.get_setting("application/config/version"), 16, UiStyle.MUTED, false))
	line.add_child(Screen.spacer())
	var fullscreen := UiStyle.button("FULLSCREEN", 20)
	fullscreen.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	Glyph.lead(fullscreen, Glyph.Kind.CORNERS, 20.0, UiStyle.CYAN)
	FullscreenSwitch.new(fullscreen)
	line.add_child(fullscreen)
	line.add_child(_small_button("NEWS", Glyph.Kind.PAPER, news_pressed.emit))
	var settings := UiStyle.button("SETTINGS", 20)
	settings.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	settings.pressed.connect(settings_pressed.emit)
	line.add_child(settings)
	return line


func _small_button(text: String, sign: Glyph.Kind, action: Callable) -> Button:
	var button := UiStyle.button(text, 20)
	button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.pressed.connect(action)
	Glyph.lead(button, sign, 20.0, UiStyle.CYAN)
	return button


func _make_middle() -> Control:
	var line := Screen.row(0)
	line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var left := Screen.column(18)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(left)
	_driver_box = PanelContainer.new()
	left.add_child(_driver_box)
	var words := Screen.column(-4)
	words.custom_minimum_size.x = 236
	_driver_box.add_child(words)
	_driver = UiStyle.label("", 40)
	words.add_child(_driver)
	var names := Screen.row(8)
	words.add_child(names)
	_car_name = UiStyle.label("", 22)
	names.add_child(_car_name)
	_class = UiStyle.label("", 20, UiStyle.MUTED, false)
	names.add_child(_class)
	_about = UiStyle.label("", 17, Color.WHITE, false)
	words.add_child(_about)
	left.add_child(_make_arrow(-1))
	line.add_child(Screen.spacer())
	var right := Screen.column(18)
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(right)
	var frame := PanelContainer.new()
	var style := UiStyle.box(Color(UiStyle.INK, 0.80), UiStyle.CYAN, 0, 14)
	style.border_width_right = 5
	frame.add_theme_stylebox_override(&"panel", style)
	frame.add_child(_stats)
	right.add_child(frame)
	right.add_child(_make_arrow(1))
	return line


func _make_arrow(step: int) -> Button:
	var button := UiStyle.button("", 24)
	button.custom_minimum_size = Vector2(58, 58)
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if step < 0 else Control.SIZE_SHRINK_END
	button.add_theme_stylebox_override(&"normal", UiStyle.box(Color(UiStyle.INK, 0.8), UiStyle.CYAN, 3, 10))
	var sign := Glyph.new(Glyph.Kind.LEFT if step < 0 else Glyph.Kind.RIGHT, 28.0, UiStyle.CYAN)
	button.add_child(sign)
	sign.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	button.pressed.connect(func() -> void: car_picked.emit(_cars[posmod(_cars.find(_car) + step, _cars.size())]))
	return button


func _make_bottom() -> Control:
	var line := Screen.row(16)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var garage := _big_button("GARAGE", 26, Vector2(260, 82))
	garage.pressed.connect(garage_pressed.emit)
	line.add_child(garage)
	_first = _big_button("", 50, Vector2(440, 116), true)
	_first.pressed.connect(play_pressed.emit)
	line.add_child(_first)
	var words := Screen.column(-8)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.set_anchors_preset(Control.PRESET_FULL_RECT)
	_first.add_child(words)
	var play := UiStyle.label("PLAY", 54, UiStyle.INK)
	_last = UiStyle.label("", 19, UiStyle.INK)
	for label: Label in [play, _last]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_constant_override(&"outline_size", 0)
		words.add_child(label)
	var shop := _big_button("SHOP", 26, Vector2(260, 82))
	shop.disabled = true
	shop.focus_mode = Control.FOCUS_NONE
	shop.tooltip_text = "Coming soon"
	shop.add_theme_stylebox_override(&"disabled", UiStyle.box(Color(UiStyle.INK, 0.8), Color(UiStyle.LINE, 0.5), 3, 10))
	shop.add_theme_color_override(&"font_disabled_color", UiStyle.LINE)
	Glyph.lead(shop, Glyph.Kind.LOCK, 20.0, UiStyle.LINE)
	line.add_child(shop)
	return line


func _big_button(text: String, size: int, room: Vector2, main := false) -> Button:
	var button := UiStyle.button(text, size, main)
	button.custom_minimum_size = room
	button.size_flags_vertical = Control.SIZE_SHRINK_END
	if not main:
		button.add_theme_stylebox_override(&"normal", UiStyle.box(Color(UiStyle.INK, 0.86), UiStyle.LINE, 3, 10))
	return button


func show_car(data: CarData) -> void:
	_car = data
	var id := Drivers.of_car(data)
	var color := Bots.color(id)
	_driver.text = Bots.info(id)["name"]
	_driver.add_theme_color_override(&"font_color", color)
	_car_name.text = data.display_name
	_class.text = data.class_id.capitalize()
	_about.text = "%s. %s." % [Drivers.info(id)["country"], Drivers.info(id)["job"]]
	var style := UiStyle.box(Color(UiStyle.INK, 0.80), color, 0, 14)
	style.border_width_left = 5
	_driver_box.add_theme_stylebox_override(&"panel", style)
	_stats.show_car(data)


func open() -> void:
	refresh()
	super()


func refresh() -> void:
	_name_button.text = Drivers.player_name()
	_last.text = "Casual: %s" % (MatchSetup.info()["title"] as String).capitalize()
