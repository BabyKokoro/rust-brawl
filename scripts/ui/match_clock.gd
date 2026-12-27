class_name MatchClock
extends SteelPlate
## The steel plate at the top edge: the time that is left, and how the match stands.

const SIZE := Vector2(384.0, 76.0)
const GONE := Color("3b3470")

var fight: Match


func _init(current: Match) -> void:
	super(SIZE)
	fight = current


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or fight.stage == Match.Stage.WAITING:
		return
	var hurry := fight.time_left <= MatchSetup.rule("hurry_at") and fight.is_running()
	var values: Array = [Screen.clock_text(fight.time_left), hurry and fmod(fight.time_left, 1.0) > 0.5]
	for line: Tally.Line in fight.tally.lines():
		values.append_array([line.kills, line.is_out])
	show_values(values)


func _draw() -> void:
	if _shown.is_empty():
		return
	var middle := SIZE.x * 0.5
	draw_plate(PackedVector2Array([Vector2(2, -4), Vector2(SIZE.x - 2, -4), Vector2(middle + 160, 70), Vector2(middle - 160, 70)]))
	draw_hazard(Vector2(middle - 157, 65), 314.0, 8.0)
	draw_text(Vector2(middle, 46), _shown[0], 40, UiStyle.PINK if _shown[1] else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	if fight.tally.respawns:
		_draw_leaders(middle)
	else:
		_draw_cars(middle)


## Your own kills on the left, and the best of all others on the right.
func _draw_leaders(middle: float) -> void:
	var cars := fight.cars()
	var other: Tally.Line = null
	for line: Tally.Line in fight.tally.ranking():
		if line.car != cars[0]:
			other = line
			break
	var mine := fight.tally.of(cars[0])
	_draw_score(middle - 108.0, "YOU" if mine.car.driver is PlayerDriver else mine.car.title, mine)
	if other:
		_draw_score(middle + 108.0, other.car.title, other)


func _draw_score(x: float, name: String, line: Tally.Line) -> void:
	var color := KillFeed.color_of(line.car)
	draw_text(Vector2(x, 28), name, 15, color, HORIZONTAL_ALIGNMENT_CENTER)
	draw_text(Vector2(x, 56), str(line.kills), 28, color, HORIZONTAL_ALIGNMENT_CENTER)


## One small car for everyone, half on each side. Yours has a white edge. A car that is out turns grey.
func _draw_cars(middle: float) -> void:
	var lines := fight.tally.lines()
	var left := ceili(lines.size() / 2.0)
	for i in lines.size():
		var line: Tally.Line = lines[i]
		var step := (i - left) * 35.0 + 92.0 if i >= left else (i - left + 1) * 35.0 - 92.0
		_draw_small_car(Vector2(middle + step, 34.0), KillFeed.color_of(line.car) if not line.is_out else GONE, line)


func _draw_small_car(at: Vector2, color: Color, line: Tally.Line) -> void:
	var body := PackedVector2Array([Vector2(-14, 6), Vector2(-14, -1), Vector2(-9, -3), Vector2(-5, -10), Vector2(6, -10), Vector2(10, -3), Vector2(14, -1), Vector2(14, 6)])
	for i in body.size():
		body[i] += at
	draw_plate(body, color, Color.WHITE if line.car.is_mine and not line.is_out else UiStyle.INK, 2.5)
	for side: float in [-7.0, 7.0]:
		draw_circle(at + Vector2(side, 6), 4.5, UiStyle.INK)
		draw_circle(at + Vector2(side, 6), 2.0, color)
	if line.is_out:
		draw_line(at + Vector2(-9, -11), at + Vector2(9, 9), UiStyle.PINK, 4.0, true)
		draw_line(at + Vector2(9, -11), at + Vector2(-9, 9), UiStyle.PINK, 4.0, true)
