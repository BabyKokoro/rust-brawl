class_name Hud
extends CanvasLayer
## Driving and fighting HUD. Car on the left, weapon on the right, messages at the top.

const MARGIN := 32
const LOW_HP := 0.3
const MESSAGE_TIME := 2200

var car: Car
var practice: Practice
var items: ItemField
var _hp: Meter
var _hp_text: Label
var _speed: Label
var _turbo: Meter
var _move: Meter
var _move_text: Label
var _move_key: Label
var _status: Label
var _alarm: Label
var _fps: Label
var _score: Label
var _message: Label
var _message_until: int = 0
var _help: VBoxContainer
var _help_text: Label
var _help_meter: Meter
var _freed_until: int = 0
var _danger: TextureRect
var _hurt: float = 0.0
var _root: Control
var _version: String = ProjectSettings.get_setting("application/config/version")


func _init(owner_car: Car, target_practice: Practice, field: ItemField) -> void:
	car = owner_car
	items = field
	practice = target_practice
	layer = 2


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_make_danger()
	_root.add_child(CombatOverlay.new(car))
	_make_car_panel()
	_corner_panel(Control.PRESET_BOTTOM_RIGHT, Control.GROW_DIRECTION_BEGIN).add_child(WeaponPanel.new(car))
	_make_move_panel()
	_make_messages()
	car.recovery.freed.connect(func() -> void: _freed_until = Time.get_ticks_msec() + 1500)
	car.health.damaged.connect(func(amount: float, _attacker: Car) -> void: _hurt = minf(_hurt + amount * 0.05, 1.0))
	car.slots.picked.connect(func(kind: String) -> void: _say(Items.info(kind)["title"], Items.color(kind).lightened(0.25)))
	practice.target_destroyed.connect(func(target: Car) -> void: _say("%s DESTROYED" % target.title, UiStyle.YELLOW))


func _corner_panel(preset: Control.LayoutPreset, direction: Control.GrowDirection) -> VBoxContainer:
	var panel := UiStyle.panel(16)
	panel.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, MARGIN)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.grow_horizontal = direction
	_root.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 8)
	panel.add_child(column)
	return column


func _row(parent: Control, separation: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", separation)
	parent.add_child(row)
	return row


func _make_car_panel() -> void:
	var column := _corner_panel(Control.PRESET_BOTTOM_LEFT, Control.GROW_DIRECTION_END)
	var top := _row(column, 10)
	_speed = UiStyle.label("0", 46)
	_speed.custom_minimum_size.x = 92
	_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(_speed)
	var unit := UiStyle.label("KM/H", 20, UiStyle.MUTED, false)
	unit.size_flags_vertical = Control.SIZE_SHRINK_END
	unit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(unit)
	var hp_row := _row(column, 10)
	hp_row.add_child(_tag("HP", UiStyle.GREEN))
	_hp = Meter.new(UiStyle.GREEN, Vector2(200, 20))
	_hp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp_row.add_child(_hp)
	_hp_text = UiStyle.label("100", 22)
	_hp_text.custom_minimum_size.x = 42
	_hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hp_row.add_child(_hp_text)
	var turbo_row := _row(column, 10)
	turbo_row.add_child(_tag("TURBO", UiStyle.CYAN))
	_turbo = Meter.new(UiStyle.CYAN, Vector2(252, 14))
	_turbo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	turbo_row.add_child(_turbo)


func _tag(text: String, color: Color) -> Label:
	var tag := UiStyle.label(text, 20, color)
	tag.custom_minimum_size.x = 66
	return tag


## The special move in the middle, below the crosshair. Bad news about the car stands above it.
func _make_move_panel() -> void:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override(&"separation", 8)
	stack.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, MARGIN)
	stack.grow_horizontal = Control.GROW_DIRECTION_BOTH
	stack.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_root.add_child(stack)
	_status = UiStyle.label("", 24, UiStyle.GREEN)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_constant_override(&"outline_size", 8)
	stack.add_child(_status)
	var panel := UiStyle.panel(12)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	panel.add_child(row)
	_move_key = UiStyle.label("F", 34, UiStyle.MUTED)
	row.add_child(_move_key)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 6)
	row.add_child(column)
	var top := _row(column, 20)
	var title := UiStyle.label(car.ability.rules["title"], 21)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_move_text = UiStyle.label("", 19, UiStyle.MUTED)
	_move_text.custom_minimum_size.x = 76
	_move_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(_move_text)
	_move = Meter.new(UiStyle.CYAN, Vector2(270, 12))
	column.add_child(_move)


func _make_messages() -> void:
	_fps = UiStyle.label("", 20)
	_fps.position = Vector2(MARGIN, 22)
	_root.add_child(_fps)
	var side := VBoxContainer.new()
	side.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 22)
	side.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_root.add_child(side)
	_score = UiStyle.label("", 24)
	_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	side.add_child(_score)
	var hint := UiStyle.label("P: menu    Hold R: get unstuck    C: look back", 18, Color.WHITE, false)
	side.add_child(hint)

	_alarm = UiStyle.label("", 30, UiStyle.PINK)
	_alarm.add_theme_constant_override(&"outline_size", 9)
	_alarm.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 40)
	_alarm.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_root.add_child(_alarm)
	_help = VBoxContainer.new()
	_help.add_theme_constant_override(&"separation", 8)
	_help.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 92)
	_help.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_root.add_child(_help)
	_message = UiStyle.label("", 36, UiStyle.YELLOW)
	_message.add_theme_constant_override(&"outline_size", 10)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_help.add_child(_message)
	_help_text = UiStyle.label("", 26, UiStyle.YELLOW)
	_help_text.add_theme_constant_override(&"outline_size", 8)
	_help_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_help.add_child(_help_text)
	_help_meter = Meter.new(UiStyle.YELLOW, Vector2(260, 12))
	_help_meter.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_help.add_child(_help_meter)


## Red screen edges when the car is hit or almost destroyed.
func _make_danger() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 0.1, 0.12, 0.0))
	gradient.set_color(1, Color(1.0, 0.05, 0.10, 0.62))
	gradient.add_point(0.70, Color(1.0, 0.1, 0.12, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 128
	texture.height = 128
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 1.0)
	_danger = TextureRect.new()
	_danger.texture = texture
	_danger.set_anchors_preset(Control.PRESET_FULL_RECT)
	_danger.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_danger.stretch_mode = TextureRect.STRETCH_SCALE
	_danger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_danger.visible = false
	_root.add_child(_danger)


func _say(text: String, color: Color) -> void:
	_message.text = text
	_message.add_theme_color_override(&"font_color", color)
	_message_until = Time.get_ticks_msec() + MESSAGE_TIME


func _process(delta: float) -> void:
	if not visible:
		return
	var ratio := car.health.ratio()
	_speed.text = str(roundi(absf(car.speed_kmh())))
	_hp.value = ratio
	_hp.fill_color = UiStyle.PINK if ratio < LOW_HP else (UiStyle.YELLOW if ratio < 0.6 else UiStyle.GREEN)
	_hp_text.text = str(ceili(car.health.hp))
	_turbo.value = car.turbo.charge
	_turbo.fill_color = UiStyle.YELLOW if car.turbo.active else UiStyle.CYAN
	_update_alarm()
	_update_move()
	_fps.text = "%d FPS   %s   v%s" % [Engine.get_frames_per_second(), Graphics.level.to_upper(), _version]
	_score.text = "TARGETS DESTROYED  %d" % practice.destroyed
	_hurt = move_toward(_hurt, 0.0, delta * 1.6)
	var danger := maxf(_hurt, 0.55 + 0.2 * sin(Time.get_ticks_msec() * 0.006) if ratio < LOW_HP and car.health.alive else 0.0)
	_danger.visible = danger > 0.01
	_danger.modulate.a = danger
	_update_help()


func _update_alarm() -> void:
	var nearest := INF
	for missile: Missile in get_tree().get_nodes_in_group(&"missiles"):
		if missile.is_after(car):
			nearest = minf(nearest, missile.global_position.distance_to(car.global_position))
	_alarm.visible = nearest < INF and fmod(Time.get_ticks_msec() * 0.001, 0.3) < 0.2
	if nearest < INF:
		_alarm.text = "MISSILE  %d M" % roundi(nearest)


func _update_move() -> void:
	var move := car.ability
	var color := UiStyle.CYAN
	if move.state == Ability.State.CHARGING:
		_move.value = move.charge
		_move_text.text = "PRESS F" if move.is_ready() else "%d%%" % floori(move.charge * 100.0)
		if move.is_ready():
			color = UiStyle.YELLOW.lerp(Color.WHITE, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.009))
	else:
		_move.value = 1.0 - move.time / float(move.rules["duration"]) if move.is_active() else 1.0
		_move_text.text = "ACTIVE"
		color = UiStyle.PINK
	_move.fill_color = color
	var waiting := move.state == Ability.State.CHARGING and not move.is_ready()
	_move_key.add_theme_color_override(&"font_color", UiStyle.MUTED if waiting else color)
	_move_text.add_theme_color_override(&"font_color", UiStyle.MUTED if waiting else color)
	var news := PackedStringArray()
	if items.offers.has(car):
		news.append("E   SWAP FOR %s" % Items.info(items.offers[car])["title"])
	if car.shocked > 0.0:
		news.append("WEAPON AND TURBO OFF  %.1f" % car.shocked)
	if car.poison.time > 0.0:
		news.append("POISONED  %.1f" % car.poison.time)
	_status.text = "   ".join(news)
	_status.visible = not news.is_empty() and car.health.alive
	_status.add_theme_color_override(&"font_color", UiStyle.PINK if car.shocked > 0.0 else (UiStyle.GREEN if car.poison.time > 0.0 else UiStyle.YELLOW))


func _update_help() -> void:
	var recovery := car.recovery
	var holding := car.input.unstick
	if not car.health.alive:
		_say("WRECKED", Color.WHITE)
	_message.visible = Time.get_ticks_msec() < _message_until
	var show := holding or recovery.needs_help()
	_help_meter.value = recovery.progress
	_help_meter.visible = show
	if not car.health.alive:
		_help_text.text = "BACK IN %d" % ceili(practice.player_respawn)
		show = true
		_help_meter.visible = false
	elif Time.get_ticks_msec() < _freed_until:
		_help_text.text = "CAR IS FREE"
		show = true
	elif recovery.is_locked() and holding:
		_help_text.text = "UNDER ATTACK. READY IN %d" % ceili(Rules.combat("recent_attack") - car.health.since_attack)
	elif recovery.cooldown > 0.0:
		_help_text.text = "READY IN %d" % ceili(recovery.cooldown)
		show = holding
		_help_meter.visible = holding
	elif holding and not recovery.is_slow():
		_help_text.text = "STOP FIRST TO GET UNSTUCK"
	else:
		_help_text.text = "HOLD R TO GET UNSTUCK"
	_help_text.visible = show
