class_name ChoiceRow
extends HBoxContainer
## A row of buttons of which one is chosen.

signal picked(id: Variant)

var _buttons: Dictionary = {}


## Every option is [id, title].
func _init(options: Array, font_size: int, gap := 5) -> void:
	add_theme_constant_override(&"separation", gap)
	for option: Array in options:
		var button := UiStyle.button(option[1], font_size)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void: picked.emit(option[0]))
		add_child(button)
		_buttons[option[0]] = button


func mark(id: Variant) -> void:
	for option: Variant in _buttons:
		if not button_of(option).disabled:
			UiStyle.paint_button(_buttons[option], option == id)


func button_of(id: Variant) -> Button:
	return _buttons[id]


## Shown, but not ready yet.
func lock(id: Variant) -> void:
	var button := button_of(id)
	button.disabled = true
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_stylebox_override(&"disabled", UiStyle.box(Color(UiStyle.BUTTON, 0.45), Color.TRANSPARENT, 3, 10))
	button.add_theme_color_override(&"font_disabled_color", UiStyle.LINE)
	Glyph.lead(button, Glyph.Kind.LOCK, 16.0, UiStyle.LINE)
