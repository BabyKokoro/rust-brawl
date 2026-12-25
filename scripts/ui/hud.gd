class_name Hud
extends CanvasLayer
## Driving HUD: speed, turbo and FPS.

const MARGIN := 32.0

var car: Car
var _speed: Label
var _turbo: Meter
var _fps: Label
var _hint: Label
var _version: String = ProjectSettings.get_setting("application/config/version")
var _freed_until: int = 0
var _help: VBoxContainer
var _help_text: Label
var _help_meter: Meter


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
	_hint = UiStyle.label("P: menu    Hold R: get unstuck    C: look back", 20, Color.WHITE, false)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, int(MARGIN))
	_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	root.add_child(_hint)

	_help = VBoxContainer.new()
	_help.add_theme_constant_override(&"separation", 8)
	_help.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 96)
	_help.grow_horizontal = Control.GROW_DIRECTION_BOTH
	root.add_child(_help)
	_help_text = UiStyle.label("", 28, UiStyle.YELLOW)
	_help_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_help.add_child(_help_text)
	_help_meter = Meter.new(UiStyle.YELLOW, Vector2(260, 12))
	_help_meter.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_help.add_child(_help_meter)
	car.recovery.freed.connect(func() -> void: _freed_until = Time.get_ticks_msec() + 1500)


func _process(_delta: float) -> void:
	if not visible:
		return
	_speed.text = str(roundi(absf(car.speed_kmh())))
	_turbo.value = car.turbo.charge
	_turbo.fill_color = UiStyle.YELLOW if car.turbo.active else UiStyle.CYAN
	_fps.text = "%d FPS   %s   v%s" % [Engine.get_frames_per_second(), Graphics.level.to_upper(), _version]
	_update_help()


func _update_help() -> void:
	var recovery := car.recovery
	var holding := car.input.unstick
	_help.visible = holding or recovery.needs_help()
	_help_meter.value = recovery.progress
	if Time.get_ticks_msec() < _freed_until:
		_help_text.text = "CAR IS FREE"
		_help.visible = true
	elif recovery.cooldown > 0.0:
		_help_text.text = "READY IN %d" % ceili(recovery.cooldown)
		_help.visible = holding
	elif holding and not recovery.is_slow():
		_help_text.text = "STOP FIRST TO GET UNSTUCK"
	else:
		_help_text.text = "HOLD R TO GET UNSTUCK"
