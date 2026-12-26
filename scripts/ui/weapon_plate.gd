class_name WeaponPlate
extends SteelPlate
## The right plate: the car's own gun with its heat, and the item that was picked up.

const SIZE := Vector2(396.0, 152.0)
const HOT := 0.6
const HEAT_BLOCKS := 10.0

var car: Car
var _gun_icon: Texture2D
var _gun_name: PackedStringArray
var _flash: float = 0.0


func _init(owner_car: Car) -> void:
	super(SIZE)
	car = owner_car
	_gun_icon = UiStyle.icon("weapon_%s" % car.data.weapon.id)
	_gun_name = car.data.weapon.display_name.to_upper().split(" ")
	car.slot.picked.connect(func(_kind: String) -> void: _flash = 1.0)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_flash = maxf(_flash - delta * 2.5, 0.0)
	show_values([car.slot.kind, car.slot.ammo, snappedf(car.gun.heat, 0.01), car.gun.cooling, _flash])


func _draw() -> void:
	if _shown.is_empty():
		return
	draw_plate(PackedVector2Array([Vector2(394, 150), Vector2(394, 34), Vector2(366, 2), Vector2(36, 2), Vector2(2, 150)]))
	draw_hazard(Vector2(38, 5), 326.0, 10.0)
	_draw_gun(_shown[2], _shown[3])
	_draw_slot(_shown[0], _shown[1], _shown[4])


func _draw_gun(heat: float, cooling: bool) -> void:
	var color := UiStyle.PINK if cooling else (UiStyle.YELLOW if heat > HOT else UiStyle.CYAN)
	draw_colored_polygon(PackedVector2Array([Vector2(26, 118), Vector2(48, 23), Vector2(126, 23), Vector2(104, 118)]), LIGHTER)
	draw_icon(_gun_icon, Vector2(30, 27), 84.0, Color(1.0, 0.45, 0.5) if cooling else Color.WHITE)
	draw_text(Vector2(228, 44), "LMB", 17, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in _gun_name.size():
		draw_text(Vector2(228, 68 + i * 21), _gun_name[i], 17 if _gun_name[i].length() > 9 else 20, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_text(Vector2(18, 140), "OVERHEATED" if cooling else "HEAT", 17, color)
	var left := 140.0 if cooling else 70.0
	draw_blocks(Rect2(left, 126, 222.0 - left, 15), HEAT_BLOCKS, heat, color)


func _draw_slot(kind: String, ammo: int, flash: float) -> void:
	var color := EDGE if kind.is_empty() else Items.color(kind)
	var frame := PackedVector2Array([Vector2(238, 138), Vector2(256, 23), Vector2(362, 23), Vector2(382, 44), Vector2(382, 138)])
	draw_plate(frame, UiStyle.INK.lerp(color, 0.22).lerp(Color.WHITE, flash * 0.6), color, 4.0)
	draw_text(Vector2(260, 45), "RMB", 17, UiStyle.MUTED if kind.is_empty() else color.lightened(0.3))
	if kind.is_empty():
		draw_text(Vector2(314, 92), "EMPTY", 20, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		return
	draw_icon(Items.icon(kind), Vector2(263, 30), 104.0)
	draw_text(Vector2(376, 132), "x%d" % ammo, 32, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
