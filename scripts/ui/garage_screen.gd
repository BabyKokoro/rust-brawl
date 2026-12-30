class_name GarageScreen
extends Screen
## A closer look at every car on drawing paper, with its driver and the story behind them.

signal back_pressed
signal select_pressed
signal car_picked(data: CarData)
signal dragged(pixels: float)

const STORY_WIDTH := 404.0
const FACE_HEIGHT := 262.0
const CHAPTER_HEIGHT := 128.0  ## Room for the longest one, so nothing jumps.
const NOTE_WIDTH := 212.0

var _cars: Array[CarData]
var _buttons: Array[Button] = []
var _story: PanelContainer
var _face := TextureRect.new()
var _driver: Label
var _person: Label
var _text: Label
var _chapter: Label
var _pages: Label
var _chapters: Array = []
var _page: int = 0
var _car_name: Label
var _class: Label
var _notes: Dictionary = {}
var _stats: Label


func _init(cars: Array[CarData]) -> void:
	super()
	_cars = cars


func _ready() -> void:
	var area := Control.new()
	area.set_anchors_preset(Control.PRESET_FULL_RECT)
	area.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT:
			dragged.emit((event as InputEventMouseMotion).relative.x))
	add_child(area)
	var page := Screen.column(12)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := add_page(24)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(page)
	page.add_child(make_head("GARAGE", back_pressed.emit))
	var body := Screen.row(22)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(body)
	body.add_child(_make_story())
	body.add_child(_make_sheet())
	page.add_child(_make_cars())


func _on_escape() -> void:
	back_pressed.emit()


func _make_story() -> Control:
	_story = PanelContainer.new()
	var stack := Screen.column(0)
	stack.custom_minimum_size.x = STORY_WIDTH
	_story.add_child(stack)
	_face.custom_minimum_size.y = FACE_HEIGHT
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_face.clip_contents = true
	stack.add_child(_face)
	var margin := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right"]:
		margin.add_theme_constant_override(side, 18)
	margin.add_theme_constant_override(&"margin_bottom", 8)
	stack.add_child(margin)
	var words := Screen.column(2)
	margin.add_child(words)
	_driver = UiStyle.label("", 36)
	words.add_child(_driver)
	_person = UiStyle.label("", 17, UiStyle.MUTED)
	words.add_child(_person)
	words.add_child(_make_chapter_line())
	_text = UiStyle.paragraph("", 17, STORY_WIDTH - 40.0)
	_text.custom_minimum_size.y = CHAPTER_HEIGHT
	words.add_child(_text)
	return _story


## The title of the chapter, with a way to the next one and the one before.
func _make_chapter_line() -> Control:
	var line := Screen.row(8)
	_chapter = UiStyle.label("", 21)
	_chapter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(_chapter)
	line.add_child(_make_turn(-1))
	_pages = UiStyle.label("", 18, UiStyle.MUTED)
	line.add_child(_pages)
	line.add_child(_make_turn(1))
	return line


func _make_turn(step: int) -> Button:
	var button := UiStyle.button("", 18)
	button.custom_minimum_size = Vector2(40, 36)
	var sign := Glyph.new(Glyph.Kind.LEFT if step < 0 else Glyph.Kind.RIGHT, 20.0, UiStyle.CYAN)
	button.add_child(sign)
	sign.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	button.pressed.connect(func() -> void: _show_chapter(_page + step))
	return button


func _show_chapter(page: int) -> void:
	_page = posmod(page, _chapters.size())
	_chapter.text = _chapters[_page]["title"]
	_text.text = _chapters[_page]["text"]
	_pages.text = "%d/%d" % [_page + 1, _chapters.size()]


## The car stands in the middle, with a note in every corner.
func _make_sheet() -> Control:
	var sheet := Screen.column(0)
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var titles := Screen.column(-8)
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(titles)
	_car_name = UiStyle.label("", 48)
	_class = UiStyle.label("", 20, UiStyle.PINK)
	for label: Label in [_car_name, _class]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		titles.add_child(label)
	sheet.add_child(_make_notes("weapon", "ability"))
	sheet.add_child(Screen.spacer())
	sheet.add_child(_make_notes("perk", "body"))
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override(&"panel", UiStyle.box(Color(UiStyle.INK, 0.72), Color.TRANSPARENT, 0, 6))
	_stats = UiStyle.label("", 19)
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	strip.add_child(_stats)
	var room := MarginContainer.new()
	room.add_theme_constant_override(&"margin_top", 10)
	room.add_child(strip)
	sheet.add_child(room)
	return sheet


func _make_notes(left: String, right: String) -> Control:
	var line := Screen.row(0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(_make_note(left))
	line.add_child(Screen.spacer())
	line.add_child(_make_note(right))
	return line


func _make_note(id: String) -> Control:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override(&"panel", UiStyle.box(Color(UiStyle.INK, 0.86), UiStyle.CYAN, 2, 10))
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var words := Screen.column(-2)
	frame.add_child(words)
	var head := Screen.row(8)
	words.add_child(head)
	var picture := TextureRect.new()
	picture.custom_minimum_size = Vector2(40, 40)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(picture)
	var names := Screen.column(-6)
	head.add_child(names)
	var kind := UiStyle.label("", 14, UiStyle.MUTED, false)
	names.add_child(kind)
	var title := UiStyle.label("", 21)
	names.add_child(title)
	var text := UiStyle.paragraph("", 15, NOTE_WIDTH)
	words.add_child(text)
	_notes[id] = [picture, kind, title, text]
	return frame


func _set_note(id: String, picture: String, kind: String, title: String, text: String) -> void:
	var parts: Array = _notes[id]
	(parts[0] as TextureRect).visible = picture != ""
	if picture != "":
		(parts[0] as TextureRect).texture = UiStyle.icon(picture)
	for i in 3:
		(parts[i + 1] as Label).text = [kind, title, text][i]


func _make_cars() -> Control:
	var line := Screen.row(10)
	for data in _cars:
		var button := UiStyle.button(data.display_name, 20)
		button.custom_minimum_size.y = 82
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.icon = UiStyle.icon("car_%s" % data.id)
		button.expand_icon = true
		button.pressed.connect(car_picked.emit.bind(data))
		line.add_child(button)
		_buttons.append(button)
	_first = UiStyle.button("SELECT", 32, true)
	_first.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_first.pressed.connect(select_pressed.emit)
	line.add_child(_first)
	return line


func show_car(data: CarData) -> void:
	for i in _cars.size():
		var fill := CarRow.MINE if _cars[i] == data else Color(UiStyle.INK, 0.86)
		var edge := UiStyle.CYAN if _cars[i] == data else UiStyle.LINE.darkened(0.3)
		_buttons[i].add_theme_stylebox_override(&"normal", UiStyle.box(fill, edge, 3, 6))
		_buttons[i].add_theme_stylebox_override(&"hover", UiStyle.box(fill.lightened(0.1), UiStyle.CYAN, 3, 6))
		_buttons[i].add_theme_stylebox_override(&"pressed", UiStyle.box(fill, UiStyle.CYAN, 3, 6))
	var id := Drivers.of_car(data)
	var person := Drivers.info(id)
	var color := Bots.color(id)
	_story.add_theme_stylebox_override(&"panel", UiStyle.box(UiStyle.PANEL, color, 3))
	_face.texture = Drivers.portrait(id)
	_driver.text = Bots.info(id)["name"]
	_driver.add_theme_color_override(&"font_color", color)
	_person.text = "%s, %d, %s" % [person["real_name"], person["age"], person["country"]]
	_chapters = person["chapters"]
	_show_chapter(0)
	_car_name.text = data.display_name
	_class.text = data.class_id.to_upper()
	var gun := data.weapon
	var hits := "%d damage per second, up to %d m." % [roundi(gun.damage * gun.pellets * gun.fire_rate), roundi(gun.max_range)]
	if gun.near_range > 0.0:
		hits += " Weaker below %d m." % roundi(gun.near_range)
	_set_note("weapon", "weapon_%s" % gun.id, "WEAPON", gun.display_name, hits)
	var move: Dictionary = Rules.read("abilities")[data.ability_id]
	_set_note("ability", "ability_%s" % data.ability_id, "SPECIAL MOVE (RIGHT CLICK)", move["title"], move["effect"])
	_set_note("perk", "", "CLASS PERK", data.perk_title, data.perk_text)
	_set_note("body", "", "RAM", "%d%% Damage" % roundi(data.ram_multiplier * 100.0), "Weighs %d kg. Heavy cars push light ones aside." % roundi(data.mass))
	_stats.text = "HP %d      ARMOR %d%%      SPEED %d      TURBO %d      HANDLING %d/5" % [data.max_hp, roundi(data.armor * 100.0), roundi(data.top_speed), roundi(data.turbo_speed), data.handling]
