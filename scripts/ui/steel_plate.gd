class_name SteelPlate
extends Control
## A dark metal plate with slanted edges, and the shapes drawn on it. The plates of the HUD build on this one.
## A plate says what belongs on it in _paint(). Shapes, pictures and text then go out in as few draw calls as possible.

const FILL := Color(0.05, 0.04, 0.15, 0.92)
const LIGHTER := Color("2e2870")  ## Behind pictures, so their dark outlines stay visible.
const EDGE := Color("5a66b4")
const EMPTY := Color("1d1850")
const HAZARD_STEP := 22.0
const OUTLINE := 5

var shapes := Shapes.new()
var _zoom: float
var _shown: Array = []
var _texts: Array[Array] = []
var _back := Control.new()  ## Everything that never changes. It is drawn only once.


## Everything is painted for the given size and then drawn smaller or larger by the zoom.
func _init(size_painted: Vector2, zoom := 1.0) -> void:
	_zoom = zoom
	custom_minimum_size = size_painted * zoom
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.show_behind_parent = true
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.draw.connect(func() -> void:
		_back.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _zoom)
		_paint_back()
		shapes.draw_on(_back))
	add_child(_back)


## Draws again only when one of the values on the plate has changed.
func show_values(values: Array) -> void:
	if values != _shown:
		_shown = values
		queue_redraw()


## The plate itself, below everything else.
func _paint_back() -> void:
	pass


func _paint() -> void:
	pass


func _draw() -> void:
	if _shown.is_empty():
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _zoom)
	_paint()
	shapes.draw_on(self)
	# All outlines first: they share one picture of letters, and the letters another one.
	for text in _texts:
		draw_string_outline(UiStyle.BOLD, text[0], text[1], HORIZONTAL_ALIGNMENT_LEFT, -1, text[2], OUTLINE, UiStyle.INK)
	for text in _texts:
		draw_string(UiStyle.BOLD, text[0], text[1], HORIZONTAL_ALIGNMENT_LEFT, -1, text[2], text[3])
	_texts.clear()


func draw_plate(points: PackedVector2Array, fill := FILL, edge := EDGE, width := 4.0) -> void:
	shapes.polygon(points, fill)
	shapes.outline(points, edge, width)


## Yellow and black warning stripes along the top of a plate.
func draw_hazard(from: Vector2, width: float, height: float) -> void:
	shapes.rect(Rect2(from, Vector2(width, height)), UiStyle.INK)
	var lean := height * 0.7
	var x := lean
	while x + HAZARD_STEP * 0.5 <= width:
		shapes.polygon(PackedVector2Array([from + Vector2(x - lean, height), from + Vector2(x, 0.0),
			from + Vector2(x + HAZARD_STEP * 0.5, 0.0), from + Vector2(x + HAZARD_STEP * 0.5 - lean, height)]), UiStyle.YELLOW)
		x += HAZARD_STEP


## A bar cut into slanted blocks. The number of blocks may be broken, then the last one is shorter.
func draw_blocks(area: Rect2, count: float, part: float, color: Color, ghost := 0.0) -> void:
	const GAP := 3.0
	var lean := area.size.y * 0.4
	var step := (area.size.x + GAP) / count
	for i in ceili(count):
		var left := area.position.x + i * step
		var width := (step - GAP) * minf(count - i, 1.0)
		_draw_slant(left, width, area, lean, EMPTY)
		var lost := clampf(ghost * count - i, 0.0, 1.0)
		if lost > 0.0:
			_draw_slant(left, minf((step - GAP) * lost, width), area, lean, Color.WHITE)
		var full := clampf(part * count - i, 0.0, 1.0)
		if full > 0.0:
			_draw_slant(left, minf((step - GAP) * full, width), area, lean, color)


func _draw_slant(left: float, width: float, area: Rect2, lean: float, color: Color) -> void:
	if width < 0.5:
		return
	shapes.polygon(PackedVector2Array([Vector2(left, area.end.y), Vector2(left + lean, area.position.y),
		Vector2(left + lean + width, area.position.y), Vector2(left + width, area.end.y)]), color)


## Text always lies on top of the shapes and pictures of its plate.
func draw_text(at: Vector2, text: String, font_size: int, color := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	if align != HORIZONTAL_ALIGNMENT_LEFT:
		var width := UiStyle.BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		at.x -= width if align == HORIZONTAL_ALIGNMENT_RIGHT else width * 0.5
	_texts.append([at, text, font_size, color])


## Lies on everything that was drawn before it.
func draw_icon(texture: Texture2D, at: Vector2, width: float, tint := Color.WHITE) -> void:
	shapes.draw_on(self)
	draw_texture_rect(texture, Rect2(at, Vector2.ONE * width), false, tint)
