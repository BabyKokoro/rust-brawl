class_name NewsScreen
extends Screen
## What changed in every version. After an update it opens once by itself, with only the newest version.

signal closed

const WIDTH := 660.0
const TAGS := {"new": ["NEW", UiStyle.CYAN], "improved": ["IMPROVED", UiStyle.YELLOW], "fixed": ["FIXED", UiStyle.PINK]}

var _title: Label
var _list := Screen.column(8)
var _scroll := ScrollContainer.new()


func _init() -> void:
	super()
	layer = 12


func _ready() -> void:
	var content := add_window()
	_title = UiStyle.label("", 36)
	content.add_child(_title)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	content.add_child(_scroll)
	_first = UiStyle.button("GOT IT", 24, true)
	_first.pressed.connect(close)
	content.add_child(_first)


static func versions() -> Array:
	return Rules.read("updates")["versions"]


## True once after every update. A new player has nothing to catch up on.
static func has_news() -> bool:
	return Save.read("seen_version", "") not in ["", versions()[0]["version"]]


static func mark_seen() -> void:
	Save.write("seen_version", versions()[0]["version"])


func _on_escape() -> void:
	close()


func close() -> void:
	visible = false
	closed.emit()


func show_news(only_newest: bool) -> void:
	for child in _list.get_children():
		child.queue_free()
	_title.text = "WHAT'S NEW" if only_newest else "ALL UPDATES"
	for version: Dictionary in versions().slice(0, 1 if only_newest else versions().size()):
		_add_version(version)
	_scroll.custom_minimum_size = Vector2(WIDTH, 330.0 if only_newest else 460.0)
	_scroll.scroll_vertical = 0
	mark_seen()
	open()


func _add_version(version: Dictionary) -> void:
	var head := Screen.row(12)
	head.add_child(UiStyle.label("%s  %s" % [version["version"], version["title"]], 25, UiStyle.CYAN))
	var date := UiStyle.label(version["date"], 16, UiStyle.MUTED, false)
	date.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(date)
	_list.add_child(head)
	for kind: String in TAGS:
		if (version[kind] as Array).is_empty():
			continue
		var tag := UiStyle.label(TAGS[kind][0], 15, UiStyle.INK)
		tag.add_theme_constant_override(&"outline_size", 0)
		tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var fill := UiStyle.box(TAGS[kind][1])
		fill.content_margin_left = 8
		fill.content_margin_right = 8
		tag.add_theme_stylebox_override(&"normal", fill)
		_list.add_child(tag)
		for text: String in version[kind]:
			_list.add_child(UiStyle.paragraph("-  " + text, 19, WIDTH - 30.0))
