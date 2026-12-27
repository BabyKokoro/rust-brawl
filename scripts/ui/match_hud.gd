class_name MatchHud
extends CanvasLayer
## Everything about the match itself. It is the same for driving and for watching:
## FPS and minimap on the left, clock in the middle, wrecks on the right, and the table behind Tab.

const MARGIN := 12.0

var session: Session
var car: Car:
	set(value):
		car = value
		_map.car = value
		_tags.car = value

var _root := Control.new()
var _tags: NameTags
var _map: Minimap
var _feed := KillFeed.new()
var _fps: Label
var _table: MatchTable
var _big: Label
var _small: Label
var _big_left: float = 0.0
var _spectator: Spectator
var _cards: Array[WatchCard] = []
var _watch_line: Label
var _camera_button: Button
var _speeds: ChoiceRow
var _marked: Array = []


func _init(current: Session, arena: Arena) -> void:
	session = current
	layer = 1
	_tags = NameTags.new(null)
	_map = Minimap.new(arena.map["id"], arena.half_size)


func _ready() -> void:
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.add_child(_tags)
	_fps = UiStyle.label("", 13, Color.WHITE, false)
	_fps.position = Vector2(MARGIN, 6.0)
	_root.add_child(_fps)
	_map.position = Vector2(MARGIN, 28.0)
	_root.add_child(_map)
	_feed.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	_feed.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_root.add_child(_feed)
	session.car_destroyed.connect(_feed.add)
	_make_announcement()
	car = session.player()
	if session is Match:
		_add_match(session as Match)


func _add_match(fight: Match) -> void:
	var clock := MatchClock.new(fight)
	clock.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	_root.add_child(clock)
	_table = MatchTable.new(fight)
	_table.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	_table.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_table.offset_top = 104.0
	_table.visible = false
	_root.add_child(_table)
	fight.spoke.connect(_tags.say)
	fight.counted.connect(_on_counted)
	fight.ended.connect(_on_ended.bind(fight))
	_small.text = fight.mode["title"]


func _make_announcement() -> void:
	var stack := Screen.column(-12)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	stack.offset_top = 128.0
	stack.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_root.add_child(stack)
	_small = UiStyle.label("", 30, UiStyle.CYAN)
	_big = UiStyle.label("", 120)
	for label: Label in [_small, _big]:
		label.add_theme_constant_override(&"outline_size", 12)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stack.add_child(label)


func _on_counted(number: int) -> void:
	_announce(str(number) if number > 0 else "GO!", 1.0, UiStyle.YELLOW if number == 0 else Color.WHITE)
	if number == 0:
		_small.text = ""


func _on_ended(fight: Match) -> void:
	var best := fight.tally.winner()
	_small.text = "TIME IS UP" if fight.time_left <= 0.0 else ""
	if best == null:
		_announce("DRAW", INF, Color.WHITE)
	elif best.driver is PlayerDriver:
		_announce("YOU WIN", INF, UiStyle.YELLOW)
	else:
		_announce("%s WINS" % best.title, INF, KillFeed.color_of(best))


func _announce(text: String, seconds: float, color: Color) -> void:
	_big.text = text
	_big.add_theme_font_size_override(&"font_size", 120 if text.length() < 5 else 76)
	_big.add_theme_color_override(&"font_color", color)
	_big_left = seconds


## From now on nobody drives here. Shows the cards, the free camera and the speed.
func watch_with(spectator: Spectator) -> void:
	_spectator = spectator
	_tags.shows_intent = true
	_feed.offset_top = 66.0
	_feed.offset_bottom = _feed.offset_top + _feed.custom_minimum_size.y
	_make_buttons()
	var stack := Screen.column(8)
	stack.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 16)
	stack.grow_vertical = Control.GROW_DIRECTION_BEGIN
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(stack)
	_watch_line = UiStyle.label("", 20)
	_watch_line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_watch_line.add_theme_stylebox_override(&"normal", UiStyle.box(Color(UiStyle.INK, 0.86), Color.TRANSPARENT, 0, 8))
	stack.add_child(_watch_line)
	var line := Screen.row(10)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(line)
	var cars := spectator.fight.cars()
	for i in cars.size():
		var card := WatchCard.new(spectator.fight, cars[i], i + 1)
		card.pressed.connect(spectator.watch_number.bind(i))
		line.add_child(card)
		_cards.append(card)


func _make_buttons() -> void:
	var line := Screen.row(8)
	line.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	line.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_root.add_child(line)
	_camera_button = UiStyle.button("FREE CAMERA  [V]", 18)
	_camera_button.focus_mode = Control.FOCUS_NONE
	_camera_button.pressed.connect(_spectator.toggle_free_camera)
	line.add_child(_camera_button)
	_speeds = ChoiceRow.new([[1, "1x"], [Spectator.FAST, "2x  [X]"]], 18)
	for speed: int in [1, Spectator.FAST]:
		_speeds.button_of(speed).focus_mode = Control.FOCUS_NONE
	_speeds.picked.connect(_spectator.set_speed)
	line.add_child(_speeds)


func _process(delta: float) -> void:
	if not visible:
		return
	_fps.text = "%d FPS" % Engine.get_frames_per_second()
	_big_left -= delta
	_big.visible = _big_left > 0.0
	var wants_table := Input.is_action_pressed(&"scoreboard") and _table != null
	if _table:
		if wants_table and not _table.visible:
			_table.refresh()
		_table.visible = wants_table
	(_big.get_parent() as Control).visible = not wants_table
	if _spectator:
		_update_watching()


## The buttons are painted again only when something was changed.
func _update_watching() -> void:
	var watched := _spectator.watched
	var flying := _spectator.is_flying()
	_tags.is_flying = flying
	if _marked != [watched, flying, _spectator.speed]:
		_marked = [watched, flying, _spectator.speed]
		for card in _cards:
			card.mark(card.car == watched and not flying)
		UiStyle.paint_button(_camera_button, flying)
		_speeds.mark(_spectator.speed)
	if flying:
		_watch_line.text = "W A S D: fly    Space and C: up and down    Drag the mouse: look    V: back to %s" % watched.title
		return
	var name := "YOUR CAR, DRIVEN BY %s" % watched.title if watched.is_mine and watched.driver is BotDriver else watched.title
	var doing := (watched.driver as BotDriver).intent() if watched.driver is BotDriver else ""
	_watch_line.text = "%s:  %s" % [name, doing] if watched.health.alive and doing else ("%s IS OUT" % name if _spectator.fight.tally.of(watched).is_out else name)
