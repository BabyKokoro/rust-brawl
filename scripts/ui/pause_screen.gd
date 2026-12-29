class_name PauseScreen
extends Screen
## The game stands still. On the right is how every car is doing, or the settings.

signal resume_pressed
signal restart_pressed
signal quit_pressed

const WIDTH := 480.0

var _panel: PanelContainer
var _status := Screen.column(8)
var _settings := SettingsPanel.new()
var _restart: Button


func _ready() -> void:
	add_shade(Color(0.04, 0.03, 0.13, 0.68))
	var line := Screen.row(120)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	add_page(40).add_child(line)
	var left := Screen.column(10)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.custom_minimum_size.x = 416
	line.add_child(left)
	left.add_child(UiStyle.label("PAUSED", 76))
	_first = _add_button(left, "RESUME", resume_pressed.emit, true)
	_add_button(left, "SETTINGS", _toggle_settings)
	FullscreenSwitch.new(_make_button("FULLSCREEN", left))
	_restart = _add_button(left, "RESTART MATCH", restart_pressed.emit)
	_add_button(left, "QUIT TO LOBBY", quit_pressed.emit)
	_panel = UiStyle.panel(24)
	_panel.custom_minimum_size.x = WIDTH
	_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(_panel)
	var stack := VBoxContainer.new()
	_panel.add_child(stack)
	stack.add_child(_status)
	stack.add_child(_settings)


func _on_escape() -> void:
	resume_pressed.emit()


func _add_button(parent: Control, text: String, action: Callable, main := false) -> Button:
	var button := _make_button(text, parent, main)
	button.pressed.connect(action)
	return button


func _make_button(text: String, parent: Control, main := false) -> Button:
	var button := UiStyle.button(text, 32, main)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus"]:
		button.get_theme_stylebox(state).content_margin_left = 26
	parent.add_child(button)
	return button


func _toggle_settings() -> void:
	_settings.visible = not _settings.visible
	_status.visible = not _settings.visible


func fill(session: Session, player: Car) -> void:
	_settings.visible = false
	_status.visible = true
	for child in _status.get_children():
		child.queue_free()
	var fight := session as Match
	_restart.text = "RESTART MATCH" if fight else "RESTART TRAINING"
	var head := Screen.row(8)
	head.add_child(UiStyle.label(fight.mode["title"] if fight else "TRAINING", 25))
	head.add_child(Screen.spacer())
	if fight:
		head.add_child(UiStyle.label("%s left" % clock_text(fight.time_left), 25, UiStyle.CYAN))
	_status.add_child(head)
	_status.add_child(UiStyle.label(place_text() if fight else "The targets do not fight back.", 18, UiStyle.MUTED, false))
	for car: Car in fight.cars() if fight else [player]:
		_status.add_child(_make_row(car, fight != null and fight.tally.of(car).is_out))


func _make_row(car: Car, is_out: bool) -> CarRow:
	var row := CarRow.new(58.0, false)
	var bar := Meter.new(UiStyle.GREEN if car.is_mine else UiStyle.PINK, Vector2(130, 11))
	bar.value = car.health.ratio()
	row.add_to_tail(bar)
	row.add_cells([68.0])
	row.show_car(car, 0, ["OUT" if is_out else str(ceili(car.health.hp))], is_out)
	return row


static func place_text() -> String:
	return "%s, %s" % [Maps.title(Maps.chosen).capitalize(), String(Bots.levels()[Bots.difficulty]["title"]).capitalize()]
