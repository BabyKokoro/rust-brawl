class_name MovePlate
extends SteelPlate
## The middle plate: the special move and how far it is charged.

const SIZE := Vector2(196.0, 118.0)

var car: Car
var _icon: Texture2D


func _init(owner_car: Car) -> void:
	super(SIZE)
	car = owner_car
	_icon = UiStyle.icon("ability_%s" % car.data.ability_id)


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var move := car.ability
	if move.state == Ability.State.CHARGING:
		var glow := snappedf(0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.009), 0.1) if move.is_ready() else 0.0
		show_values([move.charge, "READY" if move.is_ready() else "%d%%" % floori(move.charge * 100.0), UiStyle.YELLOW.lerp(Color.WHITE, glow) if move.is_ready() else UiStyle.CYAN, move.is_ready()])
	else:
		var left := 1.0 - move.time / float(move.rules["duration"]) if move.is_active() else 1.0
		show_values([left, "ACTIVE", UiStyle.PINK, true])


func _draw() -> void:
	if _shown.is_empty():
		return
	var color: Color = _shown[2]
	var lit: bool = _shown[3]
	draw_plate(PackedVector2Array([Vector2(2, 116), Vector2(20, 22), Vector2(176, 22), Vector2(194, 116)]), Color(LIGHTER, 0.95), color if lit else EDGE)
	draw_blocks(Rect2(12, 4, 168, 11), 10.0, _shown[0], color)
	draw_icon(_icon, Vector2(61, 25), 74.0, Color.WHITE if lit else Color(0.62, 0.62, 0.74))
	draw_text(Vector2(18, 107), "F", 28, color if lit else UiStyle.MUTED)
	draw_text(Vector2(180, 107), _shown[1], 18, color if lit else Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
