class_name UiStyle
extends RefCounted
## The Neon look shared by every screen.

const CYAN := Color("27e6ff")
const PINK := Color("ff3d8b")
const YELLOW := Color("ffcf30")
const GREEN := Color("4dea8f")
const INK := Color("0a0822")
const PANEL := Color(0.05, 0.043, 0.165, 0.94)
const BUTTON := Color("211d5c")
const LINE := Color("7d76c9")
const MUTED := Color("a7a1e0")
const BOLD := preload("res://assets/fonts/chakra_petch_bold.woff2")
const MEDIUM := preload("res://assets/fonts/chakra_petch_medium.woff2")

static var _icons: Dictionary = {}


## A picture from assets/ui. They are kept, because a canvas does not hold on to what it draws.
static func icon(name: String) -> Texture2D:
	if not _icons.has(name):
		_icons[name] = load("res://assets/ui/%s.%s" % [name, "webp" if name.get_slice("_", 0) in ["map", "driver", "stand", "face", "mode"] else "png"])
	return _icons[name]


## Loads what a match shows behind the loading screen, so the first frame of the match does not wait for it.
static func load_match_pictures(cars: Array[CarData]) -> void:
	icon("map_%s" % Maps.chosen)
	for kind: String in Items.kinds():
		Items.icon(kind)
	for car in cars:
		icon("weapon_%s" % car.weapon.id)
		icon("ability_%s" % car.ability_id)
		Drivers.face(Drivers.of_car(car))


## The picture of a car in its own paint.
static func car_icon(car: Car) -> Texture2D:
	if car.driver is BotDriver and not car.is_mine:
		return icon(Bots.picture((car.driver as BotDriver).id))
	return icon("car_%s" % car.data.id)


static func label(text: String, size: int, color := Color.WHITE, bold := true) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_override(&"font", BOLD if bold else MEDIUM)
	node.add_theme_font_size_override(&"font_size", size)
	node.add_theme_color_override(&"font_color", color)
	node.add_theme_color_override(&"font_outline_color", INK)
	node.add_theme_constant_override(&"outline_size", 4)
	return node


static func box(fill: Color, border := Color.TRANSPARENT, width := 0, padding := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_content_margin_all(padding)
	return style


## Text that breaks into lines at a width.
static func paragraph(text: String, size: int, width: float, color := Color.WHITE) -> Label:
	var node := label(text, size, color, false)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.custom_minimum_size.x = width
	return node


static func panel(padding := 24) -> PanelContainer:
	var node := PanelContainer.new()
	node.add_theme_stylebox_override(&"panel", box(PANEL, Color("4a45a0"), 3, padding))
	return node


static func button(text: String, size: int, main := false) -> Button:
	var node := Button.new()
	node.text = text
	node.add_theme_font_override(&"font", BOLD)
	node.add_theme_font_size_override(&"font_size", size)
	paint_button(node, main)
	return node


static func paint_button(node: Button, active: bool) -> void:
	var fill := CYAN if active else BUTTON
	var text_color := INK if active else Color.WHITE
	node.add_theme_stylebox_override(&"normal", box(fill, fill, 3, 10))
	node.add_theme_stylebox_override(&"hover", box(fill.lightened(0.16), CYAN, 3, 10))
	node.add_theme_stylebox_override(&"pressed", box(fill.darkened(0.2), CYAN, 3, 10))
	node.add_theme_stylebox_override(&"focus", box(Color.TRANSPARENT, Color.WHITE, 3, 10))
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
		node.add_theme_color_override(state, text_color)
