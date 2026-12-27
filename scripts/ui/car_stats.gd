class_name CarStats
extends VBoxContainer
## The numbers of a car as bars, so the cars can be compared.

const WIDTH := 196.0
## The longest bar of each row.
const MOST_HP := 140.0
const MOST_ARMOR := 0.25
const MOST_SPEED := 175.0
const MOST_HANDLING := 5.0

var _rows: Dictionary = {}


func _init() -> void:
	add_theme_constant_override(&"separation", 3)
	for row: Array in [["HP", UiStyle.GREEN], ["ARMOR", UiStyle.MUTED], ["TOP SPEED", UiStyle.CYAN], ["HANDLING", UiStyle.PINK]]:
		var line := HBoxContainer.new()
		add_child(line)
		var title := UiStyle.label(row[0], 17, Color.WHITE, false)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(title)
		var number := UiStyle.label("", 18)
		line.add_child(number)
		var bar := Meter.new(row[1], Vector2(WIDTH, 8))
		add_child(bar)
		_rows[row[0]] = [bar, number]


func show_car(data: CarData) -> void:
	_fill("HP", data.max_hp / MOST_HP, str(data.max_hp))
	_fill("ARMOR", data.armor / MOST_ARMOR, "%d%%" % roundi(data.armor * 100.0))
	_fill("TOP SPEED", data.turbo_speed / MOST_SPEED, "%d" % roundi(data.turbo_speed))
	_fill("HANDLING", data.handling / MOST_HANDLING, "%d/5" % data.handling)


func _fill(title: String, part: float, text: String) -> void:
	(_rows[title][0] as Meter).value = part
	(_rows[title][1] as Label).text = text
