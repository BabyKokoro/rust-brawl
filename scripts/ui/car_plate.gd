class_name CarPlate
extends SteelPlate
## The left plate: a picture of the car, HP, turbo and speed.

const SIZE := Vector2(396.0, 152.0)
const LOW_HP := 0.3
## How much HP one block stands for. The first value that needs few enough blocks is used.
const BLOCK_STEPS: Array[float] = [10.0, 25.0, 50.0, 100.0]
const MOST_BLOCKS := 14.0
const GHOST_SPEED := 0.5  ## Part of the bar per second.

var car: Car
var _blocks: float
var _ghost: float = 1.0
var _portrait: Texture2D


func _init(owner_car: Car) -> void:
	super(SIZE)
	car = owner_car
	_portrait = UiStyle.icon("car_%s" % car.data.id)
	_blocks = car.health.max_hp / block_size(car.health.max_hp)


static func block_size(max_hp: float) -> float:
	for step in BLOCK_STEPS:
		if max_hp / step <= MOST_BLOCKS:
			return step
	return BLOCK_STEPS[-1]


static func hp_color(ratio: float) -> Color:
	return UiStyle.PINK if ratio < LOW_HP else (UiStyle.YELLOW if ratio < 0.6 else UiStyle.GREEN)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var ratio := car.health.ratio()
	_ghost = maxf(move_toward(_ghost, ratio, delta * GHOST_SPEED), ratio)
	show_values([ratio, _ghost, snappedf(car.turbo.charge, 0.005), car.turbo.active, roundi(absf(car.speed_kmh()))])


func _paint_back() -> void:
	draw_plate(PackedVector2Array([Vector2(2, 150), Vector2(2, 34), Vector2(30, 2), Vector2(360, 2), Vector2(394, 150)]))
	draw_hazard(Vector2(32, 5), 326.0, 10.0)


func _paint() -> void:
	var ratio: float = _shown[0]
	var color := hp_color(ratio)
	_draw_portrait(color)
	draw_text(Vector2(144, 50), "HP", 20, color)
	draw_text(Vector2(360, 52), str(ceili(car.health.hp)), 38, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_blocks(Rect2(138, 60, 222, 24), _blocks, ratio, color, _shown[1])
	var turbo_color := UiStyle.YELLOW if _shown[3] else UiStyle.CYAN
	draw_text(Vector2(134, 109), "TURBO", 17, turbo_color)
	draw_blocks(Rect2(200, 95, 166, 14), 1.0, _shown[2], turbo_color)
	draw_text(Vector2(182, 141), str(_shown[4]), 28, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_text(Vector2(190, 141), "KM/H", 17, UiStyle.MUTED)


func _draw_portrait(color: Color) -> void:
	var frame := PackedVector2Array([Vector2(15, 138), Vector2(15, 44), Vector2(34, 23), Vector2(124, 23), Vector2(110, 138)])
	shapes.polygon(frame, Color("6b3a9a"))
	shapes.draw_on(self)
	var uvs := PackedVector2Array()
	for point in frame:
		uvs.append((point - Vector2(18, 31)) / 100.0)
	draw_polygon(frame, PackedColorArray([Color.WHITE]), uvs, _portrait)
	shapes.outline(frame, color, 3.0)
