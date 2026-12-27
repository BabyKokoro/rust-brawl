class_name KillFeed
extends Control
## The last kills in the top right corner: who destroyed whom.

const TIME := 5.0
const FADE := 0.6
const MOST := 4
const ROW := 30.0
const FONT_SIZE := 21
const WIDTH := 360.0

var _rows: Array[Dictionary] = []
var _shapes := Shapes.new()


func _init() -> void:
	custom_minimum_size = Vector2(WIDTH, ROW * MOST)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func add(victim: Car, attacker: Car) -> void:
	var has_killer := attacker != null and attacker != victim
	_rows.push_front({"killer": attacker.title if has_killer else "", "killer_color": color_of(attacker) if has_killer else Color.WHITE,
		"victim": victim.title, "victim_color": color_of(victim), "mine": victim.is_mine or (has_killer and attacker.is_mine), "left": TIME})
	if _rows.size() > MOST:
		_rows.pop_back()


## Every bot has its own color. Your own car is cyan, like the crosshair.
static func color_of(car: Car) -> Color:
	if car.is_mine:
		return UiStyle.CYAN
	return Bots.color((car.driver as BotDriver).id) if car.driver is BotDriver else Color.WHITE


func _process(delta: float) -> void:
	if _rows.is_empty() or not is_visible_in_tree():
		return
	for row in _rows:
		row["left"] -= delta
	_rows = _rows.filter(func(row: Dictionary) -> bool: return row["left"] > 0.0)
	queue_redraw()


func _draw() -> void:
	var words: Array[Array] = []
	for i in _rows.size():
		var row := _rows[i]
		var alpha := clampf(row["left"] / FADE, 0.0, 1.0)
		var top := i * ROW
		var victim_width := _width(row["victim"])
		var killer_width := _width(row["killer"])
		var total := victim_width + 42.0 + killer_width
		var left := size.x - total - 12.0
		var plate := PackedVector2Array([Vector2(left - 12.0, top + ROW - 3.0), Vector2(left - 4.0, top), Vector2(size.x, top), Vector2(size.x, top + ROW - 3.0)])
		_shapes.polygon(plate, Color(SteelPlate.FILL, 0.88 * alpha))
		if row["mine"]:
			_shapes.line(plate[0], plate[1], Color(UiStyle.CYAN, alpha), 3.0)
		words.append([Vector2(left, top + 21.0), row["killer"], Color(row["killer_color"], alpha)])
		_draw_blast(Vector2(left + killer_width + 21.0, top + 13.0), alpha)
		words.append([Vector2(size.x - 12.0 - victim_width, top + 21.0), row["victim"], Color(row["victim_color"], alpha)])
	_shapes.draw_on(self)
	for word in words:
		_write(word[0], word[1], word[2])


func _width(text: String) -> float:
	return UiStyle.BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x


func _write(at: Vector2, text: String, color: Color) -> void:
	draw_string(UiStyle.BOLD, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, color)


func _draw_blast(middle: Vector2, alpha: float) -> void:
	for look: Array in [[12.0, Color("ff5a2a")], [6.5, UiStyle.YELLOW]]:
		var star := PackedVector2Array()
		for i in 16:
			star.append(middle + Vector2.from_angle(TAU * i / 16.0) * (look[0] if i % 2 == 0 else look[0] * 0.55))
		_shapes.polygon(star, Color(look[1], alpha))
