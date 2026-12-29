class_name WeaponPlate
extends SteelPlate
## The right plate: the car's own gun with its heat, the chosen item, and the other one beside it.

const SIZE := Vector2(478.0, 152.0)
const ZOOM := 0.83  ## As wide as the plate on the left.
const HOT := 0.6
const HEAT_BLOCKS := 10.0

var car: Car
var _gun_icon: Texture2D
var _gun_name: PackedStringArray
var _flash: float = 0.0  ## Of the slot that has just changed.
var _flash_at: int = 0


func _init(owner_car: Car) -> void:
	super(SIZE, ZOOM)
	car = owner_car
	_gun_icon = UiStyle.icon("weapon_%s" % car.data.weapon.id)
	_gun_name = car.data.weapon.display_name.to_upper().split(" ")
	car.slot.picked.connect(func(kind: String) -> void: _light_up(maxi(car.slot.held.size() - 1, 0) if Items.is_weapon(kind) else 0, kind))
	car.slot.switched.connect(func() -> void: _light_up(0, car.slot.kind))


func _light_up(index: int, kind: String) -> void:
	if Items.is_weapon(kind):
		_flash = 1.0
		_flash_at = index


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_flash = maxf(_flash - delta * 2.5, 0.0)
	show_values([car.slot.kind, car.slot.ammo, snappedf(car.gun.heat, 0.01), car.gun.cooling, _flash, car.slot.kind_at(1)])


func _paint_back() -> void:
	draw_plate(PackedVector2Array([Vector2(476, 150), Vector2(476, 34), Vector2(448, 2), Vector2(36, 2), Vector2(2, 150)]))
	draw_hazard(Vector2(38, 5), 408.0, 10.0)
	shapes.polygon(PackedVector2Array([Vector2(26, 118), Vector2(48, 23), Vector2(126, 23), Vector2(104, 118)]), LIGHTER)


func _paint() -> void:
	_draw_gun(_shown[2], _shown[3])
	_draw_chosen(_shown[0], _shown[1], _shown[4] if _flash_at == 0 else 0.0)
	_draw_other(_shown[5], _shown[4] if _flash_at == 1 else 0.0)


func _draw_gun(heat: float, cooling: bool) -> void:
	var color := UiStyle.PINK if cooling else (UiStyle.YELLOW if heat > HOT else UiStyle.CYAN)
	draw_icon(_gun_icon, Vector2(30, 27), 84.0, Color(1.0, 0.45, 0.5) if cooling else Color.WHITE)
	draw_text(Vector2(228, 44), "LMB", 17, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in _gun_name.size():
		draw_text(Vector2(228, 68 + i * 21), _gun_name[i], 17 if _gun_name[i].length() > 9 else 20, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_text(Vector2(18, 140), "OVERHEATED" if cooling else "HEAT", 17, color)
	var left := 140.0 if cooling else 70.0
	draw_blocks(Rect2(left, 126, 222.0 - left, 15), HEAT_BLOCKS, heat, color)


func _draw_chosen(kind: String, ammo: int, flash: float) -> void:
	var color := EDGE if kind.is_empty() else Items.color(kind)
	var frame := PackedVector2Array([Vector2(238, 138), Vector2(256, 23), Vector2(382, 23), Vector2(382, 138)])
	draw_plate(frame, UiStyle.INK.lerp(color, 0.22).lerp(Color.WHITE, flash * 0.6), color, 4.0)
	draw_text(Vector2(260, 45), "F", 22, UiStyle.MUTED if kind.is_empty() else color.lightened(0.3))
	if kind.is_empty():
		draw_text(Vector2(314, 92), "EMPTY", 20, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		return
	draw_icon(Items.icon(kind), Vector2(263, 30), 104.0)
	draw_text(Vector2(376, 132), "x%d" % ammo, 32, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)


## The item the mouse wheel changes to.
func _draw_other(kind: String, flash: float) -> void:
	var is_empty := kind.is_empty()
	var color := EDGE if is_empty else Items.color(kind)
	draw_plate(PackedVector2Array([Vector2(390, 138), Vector2(390, 58), Vector2(464, 58), Vector2(464, 138)]), UiStyle.INK.lerp(color, 0.14).lerp(Color.WHITE, flash * 0.6), color.darkened(0.25), 3.0)
	_draw_wheel(Vector2(427, 38), UiStyle.MUTED if is_empty else Color.WHITE)
	if not is_empty:
		draw_icon(Items.icon(kind), Vector2(393, 64), 68.0)


## A small mouse with its wheel.
func _draw_wheel(middle: Vector2, color: Color) -> void:
	var body := PackedVector2Array()
	for i in 20:
		var turn := Vector2.from_angle(TAU * i / 20.0)
		body.append(middle + turn * 8.0 + Vector2(0.0, 4.0 * signf(turn.y)))
	shapes.outline(body, color, 2.5)
	shapes.line(middle + Vector2(0.0, -7.0), middle + Vector2(0.0, -1.0), color, 3.0)
	for side: float in [-1.0, 1.0]:
		var tip := middle + Vector2(18.0, side * 7.0)
		shapes.polygon(PackedVector2Array([tip, tip + Vector2(-5.0, -side * 6.0), tip + Vector2(5.0, -side * 6.0)]), color)
