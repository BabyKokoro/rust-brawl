class_name MatchTable
extends PanelContainer
## The table behind Tab: place, kills and deaths of everyone. Assists only count in teams.

const WIDTH := 684.0
const REFRESH := 0.2

var fight: Match
var _left: Label
var _played: Label
var _rows: Array[CarRow] = []
var _wait: float = 0.0


func _init(current: Match) -> void:
	fight = current
	custom_minimum_size.x = WIDTH
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override(&"panel", UiStyle.box(Color(SteelPlate.FILL, 0.94), SteelPlate.EDGE, 4, 16))


func _ready() -> void:
	var titles := ["KILLS", "DEATHS"]
	var widths := [112.0, 112.0]
	if fight.mode["teams"]:
		titles.append("ASSISTS")
		widths.append(112.0)
	var column := Screen.column(6)
	add_child(column)
	var stripes := SteelPlate.new(Vector2(0.0, 9.0))
	stripes.draw.connect(func() -> void:
		stripes.draw_hazard(Vector2(-12.0, -12.0), stripes.size.x + 24.0, 9.0)
		stripes.shapes.draw_on(stripes))
	column.add_child(stripes)
	_left = _add_line(column, fight.mode["title"], 27, UiStyle.CYAN, 23)
	_played = _add_line(column, PauseScreen.place_text(), 17, UiStyle.MUTED, 17)
	column.add_child(CarRow.heading(titles, widths))
	for line: Tally.Line in fight.tally.lines():
		var row := CarRow.new(60.0)
		row.add_cells(widths)
		column.add_child(row)
		_rows.append(row)
	refresh()


func _add_line(column: Control, text: String, size_left: int, color: Color, size_right: int) -> Label:
	var line := HBoxContainer.new()
	line.add_child(UiStyle.label(text, size_left, Color.WHITE if size_left > 20 else UiStyle.MUTED, size_left > 20))
	line.add_child(Screen.spacer())
	var right := UiStyle.label("", size_right, color, size_right > 20)
	line.add_child(right)
	column.add_child(line)
	return right


func _process(delta: float) -> void:
	_wait -= delta
	if visible and _wait <= 0.0:
		refresh()


func refresh() -> void:
	_wait = REFRESH
	_left.text = "%s left" % Screen.clock_text(fight.time_left)
	_played.text = "%s played" % Screen.clock_text(floorf(fight.tally.time))
	var order := fight.tally.ranking()
	for i in _rows.size():
		var line: Tally.Line = order[i]
		_rows[i].show_car(line.car, fight.tally.place_of(line.car), [line.kills, line.deaths, line.assists] if fight.mode["teams"] else [line.kills, line.deaths], line.is_out)
