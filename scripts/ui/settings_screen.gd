class_name SettingsScreen
extends Screen
## Graphics, keys, and the FPS test with its last result.

signal back_pressed
signal test_pressed

var _report := Screen.column(6)


func _ready() -> void:
	add_shade(Color(0.035, 0.03, 0.11, 0.90))
	var page := Screen.column(14)
	add_page(30).add_child(page)
	page.add_child(make_head("SETTINGS", back_pressed.emit))
	var body := Screen.row(20)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)
	var left := UiStyle.panel(20)
	left.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	left.add_child(SettingsPanel.new())
	body.add_child(left)
	var right := UiStyle.panel(20)
	right.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	body.add_child(right)
	var tools := Screen.column(10)
	tools.custom_minimum_size.x = 430
	right.add_child(tools)
	tools.add_child(UiStyle.label("FPS TEST", 26))
	tools.add_child(UiStyle.paragraph("Drives 4 and 8 cars around for 80 seconds and shows how smooth the game runs here.", 18, 430.0, UiStyle.MUTED))
	_first = UiStyle.button("START THE TEST", 22, true)
	_first.pressed.connect(test_pressed.emit)
	tools.add_child(_first)
	tools.add_child(_report)


func _on_escape() -> void:
	back_pressed.emit()


func show_report(report: String, pauses: String) -> void:
	for child in _report.get_children():
		child.queue_free()
	_report.add_child(_report_row(["GRAPHICS", "CARS", "AVERAGE", "SLOWEST"], UiStyle.MUTED))
	for line in report.split("\n"):
		_report.add_child(_report_row(line.split("|"), Color.WHITE))
	var size := DisplayServer.window_get_size()
	var details := "Pauses: %s\nv%s, %d x %d\n%s" % [
		pauses,
		ProjectSettings.get_setting("application/config/version"), size.x, size.y, RenderingServer.get_video_adapter_name()]
	_report.add_child(UiStyle.paragraph(details, 17, 420.0, UiStyle.MUTED))
	_report.add_child(UiStyle.label("Take a screenshot of this result.", 22, UiStyle.YELLOW))


func _report_row(cells: PackedStringArray, color: Color) -> Control:
	var row := HBoxContainer.new()
	for cell in cells:
		var text := UiStyle.label(cell, 20, color, color == Color.WHITE)
		text.custom_minimum_size.x = 104
		row.add_child(text)
	return row
