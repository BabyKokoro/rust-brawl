class_name Hud
extends CanvasLayer
## Driving and fighting HUD. Three steel plates below, messages at the top.

const MARGIN := 12
const MESSAGE_TIME := 2200

var car: Car
var session: Session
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
var _wrecked_by: String = ""
var _introduced: bool = false
var _danger: TextureRect
var _hurt: float = 0.0
var _root: Control
var _overlay: CombatOverlay
var _feed: KillFeed
var _version: String = ProjectSettings.get_setting("application/config/version")


func _init(owner_car: Car, current: Session) -> void:
	car = owner_car
	session = current
	layer = 2


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_make_danger()
	_overlay = CombatOverlay.new(car)
	_root.add_child(_overlay)
	_add_plate(CarPlate.new(car), Control.PRESET_BOTTOM_LEFT, Control.GROW_DIRECTION_END)
	_add_plate(WeaponPlate.new(car), Control.PRESET_BOTTOM_RIGHT, Control.GROW_DIRECTION_BEGIN)
	_make_move_plate()
	_make_messages()
	car.recovery.freed.connect(func() -> void: _freed_until = Time.get_ticks_msec() + 1500)
	car.health.damaged.connect(func(amount: float, _attacker: Car) -> void: _hurt = minf(_hurt + amount * 0.05, 1.0))
	car.slot.picked.connect(func(kind: String) -> void: _say(Items.info(kind)["title"], Items.color(kind).lightened(0.25)))
	session.car_destroyed.connect(_on_car_destroyed)
	if session is Brawl:
		(session as Brawl).spoke.connect(_overlay.say)


func _add_plate(plate: SteelPlate, corner: Control.LayoutPreset, direction: Control.GrowDirection) -> void:
	plate.set_anchors_and_offsets_preset(corner, Control.PRESET_MODE_MINSIZE, MARGIN)
	plate.grow_vertical = Control.GROW_DIRECTION_BEGIN
	plate.grow_horizontal = direction
	_root.add_child(plate)


## The special move in the middle, below the crosshair. Bad news about the car stands above it.
func _make_move_plate() -> void:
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
	var plate := MovePlate.new(car)
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(plate)


func _make_messages() -> void:
	_fps = UiStyle.label("", 20)
	_fps.position = Vector2(22, 22)
	_root.add_child(_fps)
	var side := VBoxContainer.new()
	side.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 22)
	side.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_root.add_child(side)
	_score = UiStyle.label("", 24)
	_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	side.add_child(_score)
	_feed = KillFeed.new(car)
	_feed.size_flags_horizontal = Control.SIZE_SHRINK_END
	var hint := UiStyle.label("P: menu    Hold R: get unstuck    C: look back", 18, Color.WHITE, false)
	side.add_child(hint)
	side.add_child(_feed)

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


func _on_car_destroyed(victim: Car, attacker: Car) -> void:
	_feed.add(victim, attacker)
	if victim == car:
		_wrecked_by = attacker.title if attacker and attacker != car else ""
	elif attacker == car or session is Practice:
		_say("%s DESTROYED" % victim.title, UiStyle.YELLOW)


## Tells who the opponents are when the fight starts.
func introduce() -> void:
	if session is Brawl and not _introduced:
		_introduced = true
		_say("VS  " + "   ".join(session.rivals.map(func(rival: Car) -> String: return rival.title)), UiStyle.CYAN)


func forget_rivals() -> void:
	_introduced = false


func _process(delta: float) -> void:
	if not visible:
		return
	var ratio := car.health.ratio()
	_update_alarm()
	_update_status()
	_fps.text = "%d FPS   %s   v%s" % [Engine.get_frames_per_second(), Graphics.level.to_upper(), _version]
	_score.text = session.score()
	_hurt = move_toward(_hurt, 0.0, delta * 1.6)
	var danger := maxf(_hurt, 0.55 + 0.2 * sin(Time.get_ticks_msec() * 0.006) if ratio < CarPlate.LOW_HP and car.health.alive else 0.0)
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


func _update_status() -> void:
	var news := PackedStringArray()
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
		_say("WRECKED BY %s" % _wrecked_by if _wrecked_by else "WRECKED", Color.WHITE)
	_message.visible = Time.get_ticks_msec() < _message_until
	var show := holding or recovery.needs_help()
	_help_meter.value = recovery.progress
	_help_meter.visible = show
	if not car.health.alive:
		_help_text.text = "BACK IN %d" % ceili(session.player_respawn)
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
