class_name DriverFigure
extends Control
## A driver from head to boots, who walks in from the left. The picture stands on the lower edge of this control.

const SLIDE := 60.0
const TIME := 0.35

var _texture: Texture2D
var _id: String = ""
var _here: float = 1.0:  ## 0 is out of sight, 1 is in place.
	set(value):
		_here = value
		queue_redraw()


func _init(height: float) -> void:
	custom_minimum_size = Vector2(height * 0.5, height)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_driver(id: String) -> void:
	if id == _id:
		return
	_id = id
	_texture = Drivers.stand(id) if id != "" else null
	_here = 0.0
	if is_inside_tree():
		create_tween().tween_property(self, "_here", 1.0, TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	else:
		_here = 1.0


func _draw() -> void:
	if _texture == null:
		return
	var width := size.y * _texture.get_width() / _texture.get_height()
	var left := (size.x - width) * 0.5 - SLIDE * (1.0 - _here)
	draw_texture_rect(_texture, Rect2(left, 0.0, width, size.y), false, Color(1.0, 1.0, 1.0, _here))
