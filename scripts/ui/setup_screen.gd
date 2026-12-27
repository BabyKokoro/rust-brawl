class_name SetupScreen
extends Screen
## Everything about the next match on one screen: map, mode, drivers, difficulty and time.

signal back_pressed
signal start_pressed
signal car_picked(data: CarData)
signal map_picked(id: String)

const RIGHT_WIDTH := 552.0
const AI := "ai"

var _cars: Array[CarData]
var _car: CarData
var _rule: Label
var _modes: ChoiceRow
var _drivers: ChoiceRow
var _counts: ChoiceRow
var _levels: ChoiceRow
var _times: ChoiceRow
var _cards: Array[DriverCard] = []
var _next_bot := Glyph.new(Glyph.Kind.SWAP, 16.0, UiStyle.INK)


func _init(cars: Array[CarData]) -> void:
	super()
	_cars = cars


func _ready() -> void:
	add_shade(Color("0b0a22"))
	var page := Screen.column(14)
	add_page(30).add_child(page)
	page.add_child(_make_head())
	var body := Screen.row(20)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)
	body.add_child(_make_map())
	body.add_child(_make_right())


func _on_escape() -> void:
	back_pressed.emit()


func open() -> void:
	refresh()
	super()


## The car that waits behind this screen.
func use_car(data: CarData) -> void:
	_car = data


func _make_head() -> Control:
	var head := Screen.row(20)
	var back := UiStyle.button("BACK", 20)
	back.pressed.connect(back_pressed.emit)
	Glyph.lead(back, Glyph.Kind.LEFT, 20.0)
	head.add_child(back)
	head.add_child(UiStyle.label("CASUAL", 38))
	head.add_child(Screen.spacer())
	_rule = UiStyle.label("", 18, UiStyle.MUTED, false)
	head.add_child(_rule)
	return head


func _make_map() -> Control:
	var map := Maps.chosen if Maps.arenas().has(Maps.chosen) else Maps.first(false)
	var column := Screen.column(0)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var picture := TextureRect.new()
	picture.texture = UiStyle.icon("map_%s_view" % map)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	picture.clip_contents = true
	column.add_child(picture)
	var plate := UiStyle.panel(8)
	column.add_child(plate)
	var line := Screen.row(8)
	plate.add_child(line)
	line.add_child(_make_arrow(-1))
	var names := Screen.column(-2)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(names)
	var info := Maps.info(map)
	for label: Label in [UiStyle.label(String(info["title"]).to_upper(), 27), UiStyle.label("Size %s, up to %d cars" % [info["size"], info["max_cars"]], 17, UiStyle.MUTED, false)]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		names.add_child(label)
	line.add_child(_make_arrow(1))
	return column


## The arrows come alive with the second map.
func _make_arrow(step: int) -> Button:
	var maps := Maps.arenas()
	var button := UiStyle.button("", 24)
	button.custom_minimum_size = Vector2(48, 48)
	button.disabled = maps.size() < 2
	button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
	button.add_theme_stylebox_override(&"disabled", UiStyle.box(Color.TRANSPARENT))
	var sign := Glyph.new(Glyph.Kind.LEFT if step < 0 else Glyph.Kind.RIGHT, 26.0, UiStyle.CYAN if not button.disabled else Color(UiStyle.LINE, 0.4))
	button.add_child(sign)
	sign.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	button.pressed.connect(func() -> void: map_picked.emit(maps[posmod(maps.find(Maps.chosen) + step, maps.size())]))
	return button


func _make_right() -> Control:
	var column := Screen.column(6)
	column.custom_minimum_size.x = RIGHT_WIDTH
	var modes := MatchSetup.modes()
	_modes = ChoiceRow.new(modes.keys().map(func(id: String) -> Array: return [id, modes[id]["title"]]), 17)
	for id: String in modes:
		if not modes[id]["ready"]:
			_modes.lock(id)
	_modes.picked.connect(func(id: String) -> void: _change(func() -> void: MatchSetup.mode = id))
	_add_titled(column, "MODE", _modes)
	column.add_child(_make_drivers_head())
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 8)
	grid.add_theme_constant_override(&"v_separation", 8)
	column.add_child(grid)
	for i in 4:
		var card := DriverCard.new()
		card.pressed.connect(_swap.bind(i))
		grid.add_child(card)
		_cards.append(card)
	column.add_child(_make_choices())
	return column


func _make_drivers_head() -> Control:
	var line := Screen.row(8)
	var title := UiStyle.label("DRIVERS", 16, UiStyle.MUTED, false)
	title.size_flags_vertical = Control.SIZE_SHRINK_END
	line.add_child(title)
	line.add_child(Screen.spacer())
	var shuffle := UiStyle.button("SHUFFLE", 17)
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus"]:
		shuffle.get_theme_stylebox(state).set_content_margin_all(5)
	shuffle.pressed.connect(func() -> void: _change(MatchSetup.shuffle))
	Glyph.lead(shuffle, Glyph.Kind.SWAP, 17.0)
	line.add_child(shuffle)
	return line


func _make_choices() -> Control:
	var grid := Screen.column(6)
	var first := Screen.row(10)
	_drivers = ChoiceRow.new([[MatchSetup.PLAYER, "PLAYER"], [AI, "AI"]], 18)
	_drivers.picked.connect(_pick_driver)
	_drivers.button_of(AI).add_child(_next_bot)
	_next_bot.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 10)
	_counts = ChoiceRow.new(range(MatchSetup.FEWEST, _most_cars() + 1).map(func(count: int) -> Array: return [count, str(count)]), 18)
	_counts.picked.connect(func(count: int) -> void: _change(func() -> void: MatchSetup.car_count = count))
	_add_titled(first, "YOUR CAR IS DRIVEN BY", _drivers, 1.35)
	_add_titled(first, "CARS", _counts, 1.0)
	grid.add_child(first)
	var levels := Bots.levels()
	_levels = ChoiceRow.new(levels.keys().map(func(id: String) -> Array: return [id, levels[id]["title"]]), 18)
	_levels.picked.connect(func(id: String) -> void: _change(func() -> void: Bots.difficulty = id))
	_add_titled(grid, "DIFFICULTY", _levels)
	var last := Screen.row(10)
	_times = ChoiceRow.new((Rules.read("modes")["durations"] as Array).map(func(seconds: float) -> Array: return [int(seconds), "%d MIN" % (seconds / 60.0)]), 17)
	_times.picked.connect(func(seconds: int) -> void: _change(func() -> void: MatchSetup.duration = seconds))
	_add_titled(last, "TIME", _times, 1.0)
	_first = UiStyle.button("START", 40, true)
	_first.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_first.size_flags_stretch_ratio = 1.0
	_first.pressed.connect(start_pressed.emit)
	last.add_child(_first)
	grid.add_child(last)
	return grid


func _add_titled(parent: Control, title: String, row: Control, part := 1.0) -> void:
	var column := Screen.column(1)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_stretch_ratio = part
	column.add_child(UiStyle.label(title, 16, UiStyle.MUTED, false))
	column.add_child(row)
	parent.add_child(column)


func _most_cars() -> int:
	return mini(int(Maps.info(Maps.first(false))["max_cars"]), Bots.ids().size())


func _change(action: Callable) -> void:
	action.call()
	refresh()


## AI again means the next bot, because one button is enough for all of them.
func _pick_driver(id: String) -> void:
	if id == AI:
		MatchSetup.next_driver()
	else:
		MatchSetup.set_driver(MatchSetup.PLAYER)
	refresh()


## The first card is your own car, the others are bots.
func _swap(index: int) -> void:
	if index == 0:
		_car = _cars[(_cars.find(_car) + 1) % _cars.size()]
		car_picked.emit(_car)
	else:
		MatchSetup.swap_rival(index - 1)
	refresh()


func refresh() -> void:
	var is_ai := MatchSetup.driver != MatchSetup.PLAYER
	_rule.text = MatchSetup.info()["rule"]
	_modes.mark(MatchSetup.mode)
	_drivers.mark(AI if is_ai else MatchSetup.PLAYER)
	var my_name: String = Bots.info(MatchSetup.driver)["name"] if is_ai else "PLAYER"
	_drivers.button_of(AI).text = "AI: %s" % my_name if is_ai else "AI"
	_next_bot.visible = is_ai
	_counts.mark(MatchSetup.car_count)
	_levels.mark(Bots.difficulty)
	_times.mark(MatchSetup.duration)
	_cards[0].show_driver("car_%s" % _car.id, my_name, "Drives your car" if is_ai else "Your car", _car.display_name, UiStyle.CYAN, true)
	var rivals := MatchSetup.opponents()
	for i in _cards.size() - 1:
		if i < rivals.size():
			var info := Bots.info(rivals[i])
			var data: CarData = load("res://data/cars/%s.tres" % info["car"])
			_cards[i + 1].show_driver(Bots.picture(rivals[i]), info["name"], info["trait"], data.display_name, Bots.color(rivals[i]))
		else:
			_cards[i + 1].show_empty()
