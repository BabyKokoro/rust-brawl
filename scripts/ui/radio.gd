class_name Radio
extends Control
## What a driver says during the match, with the face beside it. A new remark takes the place of the last one.

const TIME := 3.2
const FADE := 0.2
const HEIGHT := 84.0
const FACE := 76.0
const GAP := 14.0
const LEAN := 14.0
const SLIDE := 40.0
const NAME_SIZE := 20
const FONT_SIZE := 25

var _id: String = ""
var _name: String = ""
var _text: String = ""
var _left: float = 0.0
var _home: float = 0.0
var _shapes := Shapes.new()


func _init(at: Vector2) -> void:
	position = at
	_home = at.x
	size = Vector2(360.0, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func say(speaker: Car, text: String) -> void:
	_id = Drivers.in_car(speaker)
	_name = speaker.title
	_text = text
	_left = TIME
	visible = true
	_move()
	queue_redraw()


func is_talking() -> bool:
	return _left > 0.0


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	visible = _left > 0.0
	_move()


## Slides in quickly, and fades at the end. The panel itself is drawn only once for every remark.
func _move() -> void:
	var begun := clampf((TIME - _left) / FADE, 0.0, 1.0)
	position.x = _home - SLIDE * (1.0 - begun) * (1.0 - begun)
	modulate.a = minf(begun, clampf(_left / FADE, 0.0, 1.0))


func _draw() -> void:
	if _id == "":
		return
	var color := Bots.color(_id)
	var words := maxf(_width(_text, FONT_SIZE), _width(_name, NAME_SIZE))
	var right := FACE + GAP * 2.0 + words + LEAN + 8.0
	var plate := PackedVector2Array([Vector2.ONE * 2.0, Vector2(right, 2.0), Vector2(right - LEAN, HEIGHT - 2.0), Vector2(2.0, HEIGHT - 2.0)])
	_shapes.polygon(plate, SteelPlate.FILL)
	_shapes.rect(Rect2(4.0, 4.0, FACE, FACE), color.darkened(0.62))
	_shapes.draw_on(self)
	draw_texture_rect(Drivers.face(_id), Rect2(4.0, 4.0, FACE, FACE), false)
	_shapes.outline(plate, color, 4.0)
	_shapes.draw_on(self)
	_write(Vector2(FACE + GAP + 4.0, 30.0), _name, NAME_SIZE, color)
	_write(Vector2(FACE + GAP + 4.0, 62.0), _text, FONT_SIZE, Color.WHITE)


func _width(text: String, font_size: int) -> float:
	return UiStyle.BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


func _write(at: Vector2, text: String, font_size: int, color: Color) -> void:
	draw_string_outline(UiStyle.BOLD, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, UiStyle.INK)
	draw_string(UiStyle.BOLD, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
