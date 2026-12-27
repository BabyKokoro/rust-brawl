class_name NameScreen
extends Screen
## Asks for the name that everybody sees in a match.

signal closed

var _field := LineEdit.new()


func _init() -> void:
	super()
	layer = 12


func _ready() -> void:
	var content := add_window()
	content.add_child(UiStyle.label("WHAT IS YOUR NAME?", 34))
	content.add_child(UiStyle.paragraph("Everyone sees it in a match. You can change it in the lobby at any time.", 19, 460.0, UiStyle.MUTED))
	_field.max_length = Drivers.LONGEST_NAME
	_field.placeholder_text = Drivers.PLAYER
	_field.custom_minimum_size.y = 60
	_field.add_theme_font_override(&"font", UiStyle.BOLD)
	_field.add_theme_font_size_override(&"font_size", 30)
	_field.add_theme_stylebox_override(&"normal", UiStyle.box(UiStyle.INK, UiStyle.LINE, 3, 12))
	_field.add_theme_stylebox_override(&"focus", UiStyle.box(Color.TRANSPARENT, UiStyle.CYAN, 3, 12))
	_field.text_submitted.connect(func(_text: String) -> void: _finish())
	content.add_child(_field)
	var done := UiStyle.button("DONE", 26, true)
	done.pressed.connect(_finish)
	content.add_child(done)


func open() -> void:
	super()
	_field.text = Drivers.player_name() if Drivers.has_name() else ""
	_field.grab_focus()
	_field.caret_column = _field.text.length()


func _on_escape() -> void:
	_finish()


func _finish() -> void:
	Drivers.set_player_name(_field.text)
	visible = false
	closed.emit()
