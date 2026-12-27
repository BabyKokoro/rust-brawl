class_name ResultScreen
extends Screen
## How the match ended: the winner, the numbers of every car, and who hurt you the most.

signal lobby_pressed
signal setup_pressed
signal again_pressed

const WIDTH := 672.0
const CELLS := [84.0, 108.0, 92.0]

var _title: Label
var _place: Label
var _table := Screen.column(7)
var _rival_box: PanelContainer
var _rival := Screen.row(18)


func _ready() -> void:
	var shade := TextureRect.new()
	shade.texture = _side_shade()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(shade)
	var line := Screen.row(20)
	add_page(38).add_child(line)
	var left := Screen.column(0)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(left)
	_title = UiStyle.label("", 88, UiStyle.YELLOW)
	_title.add_theme_constant_override(&"outline_size", 14)
	left.add_child(_title)
	_place = UiStyle.label("", 24, Color.WHITE, false)
	left.add_child(_place)
	var right := Screen.column(12)
	right.custom_minimum_size.x = WIDTH
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(right)
	var panel := UiStyle.panel(18)
	right.add_child(panel)
	panel.add_child(_table)
	_rival_box = UiStyle.panel(16)
	(_rival_box.get_theme_stylebox(&"panel") as StyleBoxFlat).border_color = UiStyle.PINK
	_rival_box.add_child(_rival)
	right.add_child(_rival_box)
	var buttons := Screen.row(12)
	right.add_child(buttons)
	for info: Array in [["LOBBY", lobby_pressed], ["CHANGE SETUP", setup_pressed]]:
		var button := UiStyle.button(info[0], 24)
		button.pressed.connect((info[1] as Signal).emit)
		buttons.add_child(button)
	_first = UiStyle.button("PLAY AGAIN", 32, true)
	_first.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_first.pressed.connect(again_pressed.emit)
	buttons.add_child(_first)


## Open on the left, where the car stands, and dark behind the table.
func _side_shade() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.03, 0.024, 0.11, 0.25))
	gradient.set_color(1, Color(0.03, 0.024, 0.11, 0.86))
	gradient.add_point(0.32, Color(0.03, 0.024, 0.11, 0.30))
	gradient.add_point(0.50, Color(0.03, 0.024, 0.11, 0.80))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 256
	texture.height = 1
	return texture


func fill(fight: Match, player: Car) -> void:
	var best := fight.tally.winner()
	var watched := player.driver is BotDriver
	var is_draw := best == null and (watched or fight.tally.place_of(player) == 1)
	if is_draw:
		_title.text = "DRAW"
	elif watched:
		_title.text = "%s WINS" % best.title
	else:
		_title.text = "VICTORY" if best == player else "DEFEAT"
	_title.add_theme_font_size_override(&"font_size", 60 if watched else 88)
	_title.add_theme_color_override(&"font_color", KillFeed.color_of(best) if watched and best else (UiStyle.YELLOW if best == player or is_draw else UiStyle.PINK))
	_place.text = "%s, %s" % [String(fight.mode["title"]).capitalize(), Maps.title(Maps.chosen).capitalize()]
	for child in _table.get_children() + _rival.get_children():
		child.queue_free()
	var lives := not fight.tally.respawns
	_table.add_child(CarRow.heading(["KILLS", "DAMAGE", "TIME" if lives else "DEATHS"], CELLS))
	for line: Tally.Line in fight.tally.ranking():
		var row := CarRow.new(70.0)
		row.add_cells(CELLS)
		var last: Variant = line.deaths if not lives else Screen.clock_text(line.time if line.is_out else fight.tally.time)
		row.show_car(line.car, fight.tally.place_of(line.car), [line.kills, roundi(line.damage), last])
		_table.add_child(row)
	_fill_rival(fight, player, best)


func _fill_rival(fight: Match, player: Car, best: Car) -> void:
	var rival := fight.tally.rival_of(player)
	_rival_box.visible = rival != null
	if rival == null:
		return
	var picture := TextureRect.new()
	picture.texture = UiStyle.car_icon(rival)
	picture.custom_minimum_size = Vector2(124, 100)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_rival.add_child(picture)
	var words := Screen.column(-2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rival.add_child(words)
	var owner := "YOUR RIVAL" if player.driver is PlayerDriver else "RIVAL OF %s" % player.title
	words.add_child(UiStyle.label(owner, 16, UiStyle.PINK, false))
	words.add_child(UiStyle.label(rival.title, 32))
	var target := "you" if player.driver is PlayerDriver else player.title
	words.add_child(UiStyle.label("Hit %s for %d damage" % [target, roundi(fight.tally.of(player).hurt_by[rival])], 19, Color.WHITE, false))
	if not rival.driver is BotDriver:
		return
	var lines: Dictionary = (rival.driver as BotDriver).info["lines"]
	var better := best == rival or (best != player and fight.tally.place_of(rival) < fight.tally.place_of(player))
	var bubble := PanelContainer.new()
	bubble.add_theme_stylebox_override(&"panel", UiStyle.box(Color.WHITE, UiStyle.INK, 3, 11))
	bubble.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var said := UiStyle.label((lines["win" if better else "lose"] as Array).pick_random(), 18, UiStyle.INK)
	said.add_theme_constant_override(&"outline_size", 0)
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	said.custom_minimum_size.x = 220
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble.add_child(said)
	_rival.add_child(bubble)
