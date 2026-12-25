class_name WeaponPanel
extends VBoxContainer
## The two weapon slots, and the heat of the car's own gun below them.

var car: Car
var _slots: Array[SlotBox] = []
var _slot_name: Label
var _heat: Meter
var _heat_text: Label


func _init(owner_car: Car) -> void:
	car = owner_car
	add_theme_constant_override(&"separation", 8)


func _ready() -> void:
	_slot_name = UiStyle.label("", 20, UiStyle.MUTED)
	_slot_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_slot_name)
	var boxes := HBoxContainer.new()
	boxes.add_theme_constant_override(&"separation", 8)
	add_child(boxes)
	for slot in car.slots.slots:
		var box := SlotBox.new()
		boxes.add_child(box)
		_slots.append(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 24)
	add_child(row)
	var title := UiStyle.label(car.data.weapon.display_name, 24)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	_heat_text = UiStyle.label("READY", 20, UiStyle.GREEN)
	_heat_text.custom_minimum_size.x = 118
	_heat_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_heat_text)
	_heat = Meter.new(UiStyle.YELLOW, Vector2(300, 14))
	add_child(_heat)


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	_show_slots()
	_show_heat()


func _show_slots() -> void:
	for i in _slots.size():
		_slots[i].show_slot(car.slots.slots[i], i == car.slots.active)
	var kind := car.slots.current().kind
	_slot_name.text = "NO WEAPON PICKED UP" if kind.is_empty() else "RIGHT CLICK   %s" % Items.info(kind)["title"]
	_slot_name.add_theme_color_override(&"font_color", UiStyle.MUTED if kind.is_empty() else Items.color(kind).lightened(0.25))


func _show_heat() -> void:
	var gun := car.gun
	_heat.value = gun.heat
	_heat.fill_color = UiStyle.PINK if gun.cooling else (UiStyle.YELLOW if gun.heat > 0.6 else UiStyle.CYAN)
	_heat_text.text = "OVERHEATED" if gun.cooling else ("HOT" if gun.heat > 0.6 else "READY")
	_heat_text.add_theme_color_override(&"font_color", _heat.fill_color if gun.heat > 0.6 or gun.cooling else UiStyle.GREEN)
