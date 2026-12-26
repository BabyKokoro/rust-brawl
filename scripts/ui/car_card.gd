class_name CarCard
extends VBoxContainer
## Car choice in the menu: one button for each, the numbers of the chosen car, its weapon and special move.

signal picked(data: CarData)

const WIDTH := 420.0
const ICON := 76.0
## The longest bar of each row, so the cars can be compared.
const MOST_HP := 140.0
const MOST_ARMOR := 0.25
const MOST_SPEED := 175.0
const MOST_HANDLING := 5.0

var _cars: Array[CarData]
var _first: CarData
var _buttons: Array[Button] = []
var _name: Label
var _class: Label
var _bars: Dictionary = {}
var _weapon_icon: TextureRect
var _weapon: Label
var _weapon_text: Label
var _move_icon: TextureRect
var _move: Label
var _move_text: Label


func _init(cars: Array[CarData], first: CarData) -> void:
	_cars = cars
	_first = first
	add_theme_constant_override(&"separation", 10)


func _ready() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	add_child(row)
	for data in _cars:
		var button := UiStyle.button(data.display_name, 20)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_pick.bind(data))
		row.add_child(button)
		_buttons.append(button)
	var title := HBoxContainer.new()
	title.add_theme_constant_override(&"separation", 14)
	add_child(title)
	_name = UiStyle.label("", 38)
	title.add_child(_name)
	_class = UiStyle.label("", 20, UiStyle.MUTED, false)
	_class.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title.add_child(_class)
	_add_bar("HP", UiStyle.GREEN)
	_add_bar("ARMOR", UiStyle.MUTED)
	_add_bar("SPEED", UiStyle.CYAN)
	_add_bar("HANDLING", UiStyle.PINK)
	var gun := _add_pictured()
	_weapon_icon = gun[0]
	_weapon = _add_heading(gun[1], UiStyle.YELLOW)
	_weapon_text = _add_text(gun[1])
	var move := _add_pictured()
	_move_icon = move[0]
	_move = _add_heading(move[1], UiStyle.CYAN)
	_move_text = _add_text(move[1])
	show_car(_first)


func _pick(data: CarData) -> void:
	show_car(data)
	picked.emit(data)


func show_car(data: CarData) -> void:
	for i in _cars.size():
		UiStyle.paint_button(_buttons[i], _cars[i] == data)
	_name.text = data.display_name
	_class.text = data.class_id.to_upper()
	_set_bar("HP", data.max_hp / MOST_HP, str(data.max_hp))
	_set_bar("ARMOR", data.armor / MOST_ARMOR, "%d%%" % roundi(data.armor * 100.0))
	_set_bar("SPEED", data.turbo_speed / MOST_SPEED, "%d" % roundi(data.turbo_speed))
	_set_bar("HANDLING", data.handling / MOST_HANDLING, "%d/5" % data.handling)
	var gun := data.weapon
	_weapon_icon.texture = UiStyle.icon("weapon_%s" % gun.id)
	_weapon.text = gun.display_name
	_weapon_text.text = "%d damage per second, up to %d m." % [roundi(gun.damage * gun.pellets * gun.fire_rate), roundi(gun.max_range)]
	if data.rear_bonus > 0.0:
		_weapon_text.text += " %d%% more from behind." % roundi(data.rear_bonus * 100.0)
	if gun.near_range > 0.0:
		_weapon_text.text += " Weaker below %d m." % roundi(gun.near_range)
	var move: Dictionary = Rules.read("abilities")[data.ability_id]
	_move_icon.texture = UiStyle.icon("ability_%s" % data.ability_id)
	_move.text = move["title"]
	_move_text.text = move["effect"]


func _add_bar(title: String, color: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	add_child(row)
	var tag := UiStyle.label(title, 18, UiStyle.MUTED)
	tag.custom_minimum_size.x = 98
	row.add_child(tag)
	var bar := Meter.new(color, Vector2(240, 14))
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	var number := UiStyle.label("", 18)
	number.custom_minimum_size.x = 52
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(number)
	_bars[title] = [bar, number]


func _set_bar(title: String, part: float, text: String) -> void:
	(_bars[title][0] as Meter).value = part
	(_bars[title][1] as Label).text = text


## A picture on the left and room for text beside it. Gives back both.
func _add_pictured() -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	add_child(row)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override(&"panel", UiStyle.box(UiStyle.BUTTON.lightened(0.06), UiStyle.LINE.darkened(0.3), 2, 5))
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(frame)
	var picture := TextureRect.new()
	picture.custom_minimum_size = Vector2.ONE * (ICON - 10.0)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(picture)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 0)
	row.add_child(column)
	return [picture, column]


func _add_heading(parent: Control, color: Color) -> Label:
	var label := UiStyle.label("", 23, color)
	parent.add_child(label)
	return label


func _add_text(parent: Control) -> Label:
	var label := UiStyle.label("", 18, Color.WHITE, false)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = WIDTH - ICON - 14.0
	parent.add_child(label)
	return label
