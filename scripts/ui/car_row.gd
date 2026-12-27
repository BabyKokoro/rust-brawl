class_name CarRow
extends PanelContainer
## One car in a table: place, picture, name, and whatever the table puts behind it.

const MINE := Color("123a6b")

var _place: Label
var _picture := TextureRect.new()
var _name: Label
var _car: Label
var _tail := HBoxContainer.new()
var _cells: Array[Label] = []


func _init(height: float, shows_place := true) -> void:
	custom_minimum_size.y = height
	var line := Screen.row(12)
	add_child(line)
	_place = UiStyle.label("", 26)
	_place.custom_minimum_size.x = 34
	_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place.visible = shows_place
	line.add_child(_place)
	_picture.custom_minimum_size = Vector2(height * 1.15, height - 4.0)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	line.add_child(_picture)
	var names := Screen.column(-4)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(names)
	_name = UiStyle.label("", 22)
	names.add_child(_name)
	_car = UiStyle.label("", 14, UiStyle.MUTED, false)
	names.add_child(_car)
	_tail.add_theme_constant_override(&"separation", 0)
	line.add_child(_tail)


## Numbers at the end of the row, one for every width.
func add_cells(widths: Array) -> void:
	for width: float in widths:
		var cell := UiStyle.label("", 25)
		cell.custom_minimum_size.x = width
		cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_tail.add_child(cell)
		_cells.append(cell)


func add_to_tail(node: Control) -> void:
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tail.add_child(node)


func show_car(car: Car, place := 0, cells: Array = [], is_out := false) -> void:
	var color := KillFeed.color_of(car)
	var style := UiStyle.box(MINE if car.is_mine else Color("1d1850"), color if not is_out else UiStyle.LINE.darkened(0.4))
	style.border_width_left = 6
	style.content_margin_left = 14
	style.content_margin_right = 8
	add_theme_stylebox_override(&"panel", style)
	_place.text = str(place)
	_picture.texture = UiStyle.car_icon(car)
	_name.text = car.title
	_name.add_theme_color_override(&"font_color", color)
	_car.text = car.data.display_name.to_upper()
	modulate.a = 0.5 if is_out else 1.0
	for i in cells.size():
		_cells[i].text = str(cells[i])


## The names of the columns, above the rows.
static func heading(titles: Array, widths: Array) -> Control:
	var line := Screen.row(0)
	line.add_child(Screen.spacer())
	for i in titles.size():
		var title := UiStyle.label(titles[i], 15, UiStyle.MUTED, false)
		title.custom_minimum_size.x = widths[i]
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.add_child(title)
	var edge := Control.new()
	edge.custom_minimum_size.x = 8
	line.add_child(edge)
	return line
