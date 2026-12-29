class_name Screen
extends CanvasLayer
## A full screen that works while the game stands still, such as the pause and the result.

const DEAF_TIME := 18  ## Physics steps, 0.3 seconds.

var _first: Button  ## Gets the focus, so Enter works at once.
var _opened_at: int = -DEAF_TIME


func _init() -> void:
	layer = 10
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func open() -> void:
	visible = true
	_opened_at = Engine.get_physics_frames()
	if _first:
		_first.grab_focus()


## Esc on this screen. The game itself hears nothing while it stands still.
func _on_escape() -> void:
	pass


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		# The same press of Esc may arrive twice: as the lost mouse, and as a key.
		if Engine.get_physics_frames() - _opened_at > DEAF_TIME:
			_on_escape()


## Darkens the game behind the screen.
func add_shade(color: Color) -> void:
	var shade := ColorRect.new()
	shade.color = color
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)


## A window in the middle, over whatever is behind it.
func add_window(padding := 26) -> VBoxContainer:
	add_shade(Color(0.03, 0.024, 0.09, 0.80))
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var frame := UiStyle.panel(padding)
	middle.add_child(frame)
	var content := column(12)
	frame.add_child(content)
	return content


## BACK, and the name of the screen beside it.
func make_head(title: String, back: Callable) -> HBoxContainer:
	var head := row(20)
	var button := UiStyle.button("BACK", 20)
	button.pressed.connect(back)
	Glyph.lead(button, Glyph.Kind.LEFT, 20.0)
	head.add_child(button)
	head.add_child(UiStyle.label(title, 38))
	head.add_child(spacer())
	return head


## Everything stands inside this margin.
func add_page(margin: int) -> MarginContainer:
	var page := MarginContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: StringName in [&"margin_left", &"margin_top", &"margin_right", &"margin_bottom"]:
		page.add_theme_constant_override(side, margin)
	add_child(page)
	return page


static func column(gap: int) -> VBoxContainer:
	var node := VBoxContainer.new()
	node.add_theme_constant_override(&"separation", gap)
	return node


static func row(gap: int) -> HBoxContainer:
	var node := HBoxContainer.new()
	node.add_theme_constant_override(&"separation", gap)
	return node


static func spacer() -> Control:
	var node := Control.new()
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func clock_text(seconds: float) -> String:
	var whole := maxi(ceili(seconds), 0)
	return "%d:%02d" % [whole / 60, whole % 60]
