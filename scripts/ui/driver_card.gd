class_name DriverCard
extends Button
## One place in the match before it starts: who drives there and which car. A press brings the next one.

const HEIGHT := 122.0

var _picture := TextureRect.new()
var _name: Label
var _trait: Label
var _car: Label
var _swap := Glyph.new(Glyph.Kind.SWAP, 18.0)
var _empty: Label


func _init() -> void:
	custom_minimum_size = Vector2(0.0, HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var line := Screen.row(6)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(line)
	_picture.custom_minimum_size = Vector2(116.0, 0.0)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(_picture)
	var words := Screen.column(-4)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(words)
	_name = UiStyle.label("", 23)
	_trait = UiStyle.label("", 17, UiStyle.PINK, false)
	_car = UiStyle.label("", 17, UiStyle.MUTED, false)
	for label: Label in [_name, _trait, _car]:
		words.add_child(label)
	add_child(_swap)
	_swap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 9)
	_empty = UiStyle.label("NO CAR", 20, UiStyle.LINE.darkened(0.3))
	_empty.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_empty.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(_empty)


func show_driver(picture: String, name: String, about: String, car_name: String, color: Color, is_mine := false) -> void:
	_set_used(true)
	_picture.texture = UiStyle.icon(picture)
	_name.text = name
	_trait.text = about
	_trait.add_theme_color_override(&"font_color", color)
	_car.text = car_name.to_upper()
	_paint(CarRow.MINE if is_mine else Color("1d1850"), color)


func show_empty() -> void:
	_set_used(false)
	_paint(Color("120f2c"), UiStyle.LINE.darkened(0.6))


func _set_used(used: bool) -> void:
	disabled = not used
	_empty.visible = not used
	for node: Control in [_picture, _name, _trait, _car, _swap]:
		node.visible = used


func _paint(fill: Color, edge: Color) -> void:
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var style := UiStyle.box(fill.lightened(0.10) if state == &"hover" else fill, edge)
		style.border_width_left = 5
		add_theme_stylebox_override(state, style)
	add_theme_stylebox_override(&"focus", UiStyle.box(Color.TRANSPARENT, Color.WHITE, 3))
