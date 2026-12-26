class_name SteelPlate
extends Control
## A dark metal plate with slanted edges, and the shapes drawn on it. The plates of the HUD build on this one.

const FILL := Color(0.05, 0.04, 0.15, 0.92)
const LIGHTER := Color("2e2870")  ## Behind pictures, so their dark outlines stay visible.
const EDGE := Color("5a66b4")
const EMPTY := Color("1d1850")
const HAZARD_STEP := 22.0

var _shown: Array = []


func _init(size_wanted: Vector2) -> void:
	custom_minimum_size = size_wanted
	size = size_wanted
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Draws again only when one of the values on the plate has changed.
func show_values(values: Array) -> void:
	if values != _shown:
		_shown = values
		queue_redraw()


func draw_plate(points: PackedVector2Array, fill := FILL, edge := EDGE, width := 4.0) -> void:
	draw_colored_polygon(points, fill)
	draw_edge(points, edge, width)


func draw_edge(points: PackedVector2Array, edge: Color, width: float) -> void:
	var closed := points.duplicate()
	closed.append(points[0])
	closed.append(points[0].lerp(points[1], 0.1))
	draw_polyline(closed, edge, width, true)


## Yellow and black warning stripes along the top of a plate.
func draw_hazard(from: Vector2, width: float, height: float) -> void:
	draw_rect(Rect2(from, Vector2(width, height)), UiStyle.INK)
	var lean := height * 0.7
	var x := lean
	while x + HAZARD_STEP * 0.5 <= width:
		draw_colored_polygon(PackedVector2Array([from + Vector2(x - lean, height), from + Vector2(x, 0.0),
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
	draw_colored_polygon(PackedVector2Array([Vector2(left, area.end.y), Vector2(left + lean, area.position.y),
		Vector2(left + lean + width, area.position.y), Vector2(left + width, area.end.y)]), color)


func draw_text(at: Vector2, text: String, font_size: int, color := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var width := UiStyle.BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if align == HORIZONTAL_ALIGNMENT_RIGHT:
		at.x -= width
	elif align == HORIZONTAL_ALIGNMENT_CENTER:
		at.x -= width * 0.5
	draw_string_outline(UiStyle.BOLD, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, UiStyle.INK)
	draw_string(UiStyle.BOLD, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func draw_icon(texture: Texture2D, at: Vector2, width: float, tint := Color.WHITE) -> void:
	draw_texture_rect(texture, Rect2(at, Vector2.ONE * width), false, tint)
