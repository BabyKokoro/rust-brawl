class_name Glyph
extends Control
## Small signs that no font of the game has.

enum Kind { SWAP, LOCK, LEFT, RIGHT, PEN, PAPER, CORNERS }

var kind: Kind
var color: Color


func _init(sign: Kind, width: float, tint := Color.WHITE) -> void:
	kind = sign
	color = tint
	custom_minimum_size = Vector2.ONE * width
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Puts the sign at the left end of a button and moves the text aside.
static func lead(button: Button, sign: Kind, width: float, tint := Color.WHITE) -> void:
	var node := Glyph.new(sign, width, tint)
	button.add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 12)
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		button.get_theme_stylebox(state).content_margin_left = width + 20.0


func _draw() -> void:
	var s := minf(size.x, size.y)
	var line := s * 0.13
	match kind:
		Kind.SWAP:
			for side: float in [1.0, -1.0]:
				var y := s * (0.5 - side * 0.2)
				var tip := Vector2(s * (0.5 + side * 0.48), y)
				draw_line(Vector2(s * (0.5 - side * 0.45), y), tip, color, line, true)
				draw_line(tip, tip + Vector2(-side * s * 0.24, -side * s * 0.22), color, line, true)
		Kind.LOCK:
			draw_rect(Rect2(s * 0.18, s * 0.45, s * 0.64, s * 0.45), color)
			draw_arc(Vector2(s * 0.5, s * 0.45), s * 0.22, PI, TAU, 16, color, line, true)
		Kind.LEFT, Kind.RIGHT:
			var side := 1.0 if kind == Kind.RIGHT else -1.0
			var tip := Vector2(s * (0.5 + side * 0.22), s * 0.5)
			for y: float in [-0.36, 0.36]:
				draw_line(tip, tip + Vector2(-side * s * 0.4, y * s), color, line, true)
		Kind.PEN:
			var low := Vector2(s * 0.10, s * 0.90)
			draw_line(Vector2(s * 0.30, s * 0.70), Vector2(s * 0.84, s * 0.16), color, line * 1.7, true)
			draw_colored_polygon(PackedVector2Array([low, Vector2(s * 0.18, s * 0.62), Vector2(s * 0.38, s * 0.82)]), color)
		Kind.PAPER:
			draw_rect(Rect2(s * 0.16, s * 0.06, s * 0.68, s * 0.88), color, false, line)
			for y: float in [0.32, 0.50, 0.68]:
				draw_line(Vector2(s * 0.32, s * y), Vector2(s * 0.68, s * y), color, line * 0.9)
		Kind.CORNERS:
			for side: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
				var corner := (Vector2.ONE * 0.5 + side * 0.40) * s
				draw_line(corner + Vector2(side.x * line * 0.5, 0.0), corner - Vector2(side.x * s * 0.27, 0.0), color, line)
				draw_line(corner + Vector2(0.0, side.y * line * 0.5), corner - Vector2(0.0, side.y * s * 0.27), color, line)
