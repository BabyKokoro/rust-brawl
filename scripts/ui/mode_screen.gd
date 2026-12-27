class_name ModeScreen
extends Screen
## Behind PLAY: every way to play the game. New modes get a card here, so the lobby stays as it is.

signal back_pressed
signal picked(id: String)

## Every card: id, title, text, color, and whether it can be played.
const CARDS := [
	["casual", "CASUAL", "Last Car Standing or Deathmatch against bots.", UiStyle.CYAN, true],
	["training", "TRAINING", "Try every car on moving targets.", UiStyle.GREEN, true],
	["campaign", "CAMPAIGN", "The story of every driver, and the bosses.", UiStyle.YELLOW, false],
	["tournament", "TOURNAMENT", "One cup, many rounds, one champion.", UiStyle.PINK, false],
]
const PICTURE_HEIGHT := 292.0

var buttons: Dictionary = {}


func _ready() -> void:
	add_shade(Color(0.035, 0.03, 0.11, 0.90))
	var page := Screen.column(0)
	add_page(30).add_child(page)
	page.add_child(make_head("CHOOSE A MODE", back_pressed.emit))
	page.add_child(Screen.spacer())
	var line := Screen.row(16)
	page.add_child(line)
	for card: Array in CARDS:
		line.add_child(_make_card(card))
	page.add_child(Screen.spacer())
	_first = buttons["casual"]


func _on_escape() -> void:
	back_pressed.emit()


func _make_card(card: Array) -> Button:
	var ready: bool = card[4]
	var color: Color = card[3] if ready else UiStyle.LINE
	var button := Button.new()
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = PICTURE_HEIGHT + 146.0
	button.clip_contents = true
	button.disabled = not ready
	button.focus_mode = Control.FOCUS_ALL if ready else Control.FOCUS_NONE
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		var edge := Color.WHITE if state == &"focus" else (color if state != &"disabled" else Color(color, 0.5))
		var fill := Color("1d1850") if state in [&"hover", &"pressed"] else UiStyle.PANEL
		button.add_theme_stylebox_override(state, UiStyle.box(Color.TRANSPARENT if state == &"focus" else fill, edge, 3))
	button.pressed.connect(picked.emit.bind(card[0]))
	var stack := Screen.column(0)
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(stack)
	var picture := TextureRect.new()
	picture.texture = UiStyle.icon("mode_%s" % card[0])
	picture.custom_minimum_size.y = PICTURE_HEIGHT
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.clip_contents = true
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.modulate = Color.WHITE if ready else Color(0.42, 0.40, 0.55)
	stack.add_child(picture)
	var words := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right"]:
		words.add_theme_constant_override(side, 18)
	words.add_theme_constant_override(&"margin_top", 8)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(words)
	var lines := Screen.column(0)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(lines)
	lines.add_child(UiStyle.label(card[1], 30, card[3] if ready else UiStyle.MUTED))
	var text := UiStyle.paragraph(card[2], 19, 0.0, Color.WHITE if ready else UiStyle.MUTED)
	lines.add_child(text)
	if not ready:
		lines.add_child(UiStyle.label("COMING SOON", 17, UiStyle.YELLOW))
	buttons[card[0]] = button
	return button
