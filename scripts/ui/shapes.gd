class_name Shapes
extends RefCounted
## Collects flat shapes and hands them to the graphics card in one go.
## Drawn one by one, every polygon and every line of the HUD would be a draw call of its own.

const FEATHER := 1.0  ## Pixels over which the edge of a line fades, so it looks smooth.

static var _circles: Dictionary = {}  ## Number of points to a circle of size 1.

var _points := PackedVector2Array()
var _colors := PackedColorArray()
var _order := PackedInt32Array()


## A fan from the first point, so every other point has to be in sight of it.
func polygon(points: PackedVector2Array, color: Color) -> void:
	var first := _points.size()
	_points.append_array(points)
	_colors.append(color)
	for i in range(1, points.size() - 1):
		_colors.append(color)
		_order.append(first)
		_order.append(first + i)
		_order.append(first + i + 1)
	_colors.append(color)


func rect(area: Rect2, color: Color) -> void:
	polygon(PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]), color)


func circle(middle: Vector2, radius: float, color: Color) -> void:
	polygon(_round(middle, radius), color)


func ring(middle: Vector2, radius: float, color: Color, width: float) -> void:
	outline(_round(middle, radius), color, width)


func line(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	_stroke(PackedVector2Array([from, to]), color, width, false)


## A smooth line around a shape.
func outline(points: PackedVector2Array, color: Color, width: float) -> void:
	_stroke(points, color, width, true)


## Part of a circle, starting at the top.
func arc(middle: Vector2, radius: float, part: float, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	var steps := maxi(int(48.0 * part), 1)
	for i in steps + 1:
		points.append(middle + Vector2.from_angle(-PI / 2.0 + TAU * part * i / steps) * radius)
	_stroke(points, color, width, false)


func draw_on(item: CanvasItem) -> void:
	if not _order.is_empty():
		RenderingServer.canvas_item_add_triangle_array(item.get_canvas_item(), _order, _points, _colors)
	_points.clear()
	_colors.clear()
	_order.clear()


func _round(middle: Vector2, radius: float) -> PackedVector2Array:
	var steps := clampi(int(radius * 2.5), 12, 48)
	if not _circles.has(steps):
		var unit := PackedVector2Array()
		for i in steps:
			unit.append(Vector2.from_angle(TAU * i / steps))
		_circles[steps] = unit
	return Transform2D(0.0, Vector2.ONE * radius, 0.0, middle) * (_circles[steps] as PackedVector2Array)


## Four points across for every corner: a clear one, two full ones and a clear one again.
func _stroke(points: PackedVector2Array, color: Color, width: float, closed: bool) -> void:
	var first := _points.size()
	var count := points.size()
	var clear := Color(color, 0.0)
	var half := width * 0.5
	for i in count:
		var before := points[(i - 1 + count) % count] if closed or i > 0 else points[i]
		var after := points[(i + 1) % count] if closed or i < count - 1 else points[i]
		var into := (points[i] - before).normalized()
		var out := (after - points[i]).normalized()
		if before == points[i]:
			into = out
		if after == points[i]:
			out = into
		var side := (into + out).orthogonal().normalized()
		# Longer at a corner, so the line keeps its width there.
		var reach := 1.0 / maxf(side.dot(into.orthogonal()), 0.4)
		for step: float in [half + FEATHER * 0.5, half - FEATHER * 0.5, -half + FEATHER * 0.5, -half - FEATHER * 0.5]:
			_points.append(points[i] + side * step * reach)
		_colors.append_array(PackedColorArray([clear, color, color, clear]))
	for i in count if closed else count - 1:
		var here := first + i * 4
		var next := first + (i + 1) % count * 4
		for k in 3:
			_order.append_array(PackedInt32Array([here + k, next + k, next + k + 1, here + k, next + k + 1, here + k + 1]))
