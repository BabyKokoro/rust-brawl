class_name Hud
extends CanvasLayer
## Driving HUD: speed, turbo and FPS.

const MARGIN := 32.0

var car: Car
var _speed: Label
var _turbo: Meter
var _fps: Label
var _hint: Label


func _init(owner_car: Car) -> void:
	car = owner_car
	layer = 2


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var panel := UiStyle.panel(16)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, int(MARGIN))
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	column.add_child(row)
	_speed = UiStyle.label("0", 52)
	_speed.custom_minimum_size.x = 104
	_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_speed)
	var unit := UiStyle.label("KM/H", 20, UiStyle.MUTED, false)
	unit.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(unit)
	var turbo_row := HBoxContainer.new()
	turbo_row.add_theme_constant_override(&"separation", 10)
	column.add_child(turbo_row)
	turbo_row.add_child(UiStyle.label("TURBO", 20, UiStyle.CYAN))
	_turbo = Meter.new(UiStyle.CYAN, Vector2(220, 16))
	_turbo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	turbo_row.add_child(_turbo)

	_fps = UiStyle.label("", 22)
	_fps.position = Vector2(MARGIN, 24)
	root.add_child(_fps)
	_hint = UiStyle.label("P: menu    R: reset car    C: look back", 20, Color.WHITE, false)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, int(MARGIN))
	_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	root.add_child(_hint)


func _process(_delta: float) -> void:
	if not visible:
		return
	_speed.text = str(roundi(absf(car.speed_kmh())))
	_turbo.value = car.turbo.charge
	_turbo.fill_color = UiStyle.YELLOW if car.turbo.active else UiStyle.CYAN
	_fps.text = "%d FPS   %s" % [Engine.get_frames_per_second(), Graphics.level.to_upper()]
