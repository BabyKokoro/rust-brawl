class_name WatchCard
extends Button
## One car at the bottom of the screen while watching: what it is up to, its HP, how far its special
## move is charged, and its items. A press moves the camera to it.

const HEIGHT := 104.0
const ITEM_SIZE := 28.0

var car: Car
var _fight: Match
var _intent: Label
var _bar: Meter
var _move: Meter
var _items: Array[TextureRect] = []
var _frames: Array[StyleBoxFlat] = []
var _kinds: Array[String] = ["-", "-"]  ## What the slots show now.


func _init(current: Match, shown: Car, number: int) -> void:
	_fight = current
	car = shown
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(0.0, HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var line := Screen.row(8)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(line)
	var picture := TextureRect.new()
	picture.texture = UiStyle.car_icon(car)
	picture.custom_minimum_size.x = 84
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(picture)
	var words := Screen.column(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(words)
	words.add_child(_make_head())
	_intent = UiStyle.label("", 16, Color.WHITE, false)
	_intent.clip_text = true
	words.add_child(_intent)
	_bar = Meter.new(UiStyle.GREEN, Vector2(0, 9))
	words.add_child(_bar)
	words.add_child(_make_move())
	var key := UiStyle.label(str(number), 17, UiStyle.INK)
	key.add_theme_constant_override(&"outline_size", 0)
	key.add_theme_stylebox_override(&"normal", UiStyle.box(Color.WHITE, Color.TRANSPARENT, 0, 2))
	key.custom_minimum_size.x = 20
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(key)
	key.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 8)
	mark(false)


## The name, and the slots for the items beside it. The chosen item comes first.
func _make_head() -> Control:
	var line := Screen.row(4)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := UiStyle.label(car.title, 21, KillFeed.color_of(car))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	line.add_child(title)
	for i in WeaponSlot.room():
		var frame := PanelContainer.new()
		var style := UiStyle.box(Color(UiStyle.INK, 0.8), UiStyle.LINE, 2, 2)
		frame.add_theme_stylebox_override(&"panel", style)
		frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var picture := TextureRect.new()
		picture.custom_minimum_size = Vector2.ONE * ITEM_SIZE
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(picture)
		line.add_child(frame)
		_items.append(picture)
		_frames.append(style)
	var room := Control.new()  # The number of the card stands there.
	room.custom_minimum_size.x = 22
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(room)
	return line


func _make_move() -> Control:
	var line := Screen.row(5)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var picture := TextureRect.new()
	picture.texture = UiStyle.icon("ability_%s" % car.data.ability_id)
	picture.custom_minimum_size = Vector2.ONE * 20.0
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(picture)
	_move = Meter.new(UiStyle.CYAN, Vector2(0, 7))
	_move.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_move.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(_move)
	return line


func mark(is_watched: bool) -> void:
	var fill := CarRow.MINE if is_watched else Color("1a1547")
	for state: StringName in [&"normal", &"hover", &"pressed"]:
		add_theme_stylebox_override(state, UiStyle.box(Color(fill.lightened(0.12) if state == &"hover" else fill, 0.92), UiStyle.CYAN if is_watched else UiStyle.LINE.darkened(0.35), 3))


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var is_out: bool = _fight.tally.of(car).is_out
	modulate.a = 0.5 if is_out else 1.0
	_intent.text = "Out" if is_out else ("Wrecked" if not car.health.alive else ((car.driver as BotDriver).intent() if car.driver is BotDriver else ""))
	_bar.value = car.health.ratio()
	_bar.fill_color = CarPlate.hp_color(car.health.ratio())
	var move := car.ability
	_move.value = move.part()
	_move.fill_color = UiStyle.CYAN if move.state == Ability.State.CHARGING and not move.is_ready() else (UiStyle.YELLOW if move.is_ready() else UiStyle.PINK)
	for i in _items.size():
		var kind := car.slot.kind_at(i)
		if kind == _kinds[i]:
			continue
		_kinds[i] = kind
		_items[i].texture = null if kind.is_empty() else Items.icon(kind)
		_frames[i].border_color = Color(UiStyle.LINE, 0.4) if kind.is_empty() else Items.color(kind)
