class_name Meter
extends Control
## A flat bar that fills from left to right.

var fill_color := UiStyle.CYAN
var value: float = 1.0:
	set(new_value):
		value = clampf(new_value, 0.0, 1.0)
		queue_redraw()


func _init(color: Color, size_wanted: Vector2) -> void:
	fill_color = color
	custom_minimum_size = size_wanted
	size = size_wanted


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.12, 0.88))
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * value, size.y)), fill_color)
