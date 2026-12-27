class_name NameTags
extends Control
## The name and HP above other cars, and what bots say. Spectators also read what each bot is up to.

const WALLS := 1
const RANGE := 75.0
const RANGE_WATCHING := 130.0
const HEIGHT := 3.0
const BAR := Vector2(96.0, 9.0)
const TALK_TIME := 2.4

var car: Car
var shows_intent: bool = false
var is_flying: bool = false  ## Then the car that was followed gets its name too.
var _seen: Dictionary = {}
var _look_wait: float = 0.0
var _talk: Dictionary = {}  ## Car to {"text", "left"}.


func _init(own_car: Car) -> void:
	car = own_car
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## A short remark beside the name of a bot.
func say(speaker: Car, text: String) -> void:
	_talk[speaker] = {"text": text, "left": TALK_TIME}


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	for speaker: Variant in _talk.keys():
		_talk[speaker]["left"] -= delta
		if not is_instance_valid(speaker) or _talk[speaker]["left"] <= 0.0:
			_talk.erase(speaker)
	_look_wait -= delta
	if _look_wait <= 0.0:
		_look_wait = 0.15
		_look_for_cars()
	queue_redraw()


## Names are hidden for cars behind a wall, because bots cannot see through walls either.
func _look_for_cars() -> void:
	_seen.clear()
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(car):
		return
	var from := camera.global_position if shows_intent else car.global_position
	for other: Car in get_tree().get_nodes_in_group(&"cars"):
		if (other == car and not is_flying) or not other.health.alive or other.global_position.distance_to(from) > (RANGE_WATCHING if shows_intent else RANGE):
			continue
		var query := PhysicsRayQueryParameters3D.create(camera.global_position, other.global_position + Vector3.UP * 1.6, WALLS)
		if other.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			_seen[other] = true


func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	for other: Variant in _seen:
		if is_instance_valid(other) and (other as Car).health.alive:
			_draw_tag(camera, other)


func _draw_tag(camera: Camera3D, other: Car) -> void:
	var at := other.get_global_transform_interpolated().origin + Vector3.UP * HEIGHT
	if camera.is_position_behind(at):
		return
	var spot := camera.unproject_position(at)
	var near := clampf(26.0 / camera.global_position.distance_to(at), 0.55, 1.15)
	var bar := BAR * near
	var corner := spot - Vector2(bar.x * 0.5, bar.y)
	draw_rect(Rect2(corner - Vector2.ONE * 2.0, bar + Vector2.ONE * 4.0), Color(UiStyle.INK, 0.9))
	var ratio := other.health.ratio()
	draw_rect(Rect2(corner, Vector2(bar.x * ratio, bar.y)), CarPlate.hp_color(ratio))
	var font_size := int(19.0 * near)
	var line := corner.y - 6.0
	if shows_intent and other.driver is BotDriver:
		var small := maxi(font_size - 4, 13)
		_write(Vector2(spot.x, line), (other.driver as BotDriver).intent(), small, Color.WHITE, UiStyle.MEDIUM)
		line -= small + 3.0
		font_size = maxi(font_size, 15)
	if _talk.has(other):
		_draw_talk(Vector2(corner.x, line), _talk[other]["text"], maxi(font_size, 15))
	if font_size >= 12:
		_write(Vector2(spot.x, line), other.title, font_size, KillFeed.color_of(other))


func _write(at: Vector2, text: String, font_size: int, color: Color, font: Font = UiStyle.BOLD) -> void:
	at.x -= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x * 0.5
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, UiStyle.INK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## A white bubble to the left of the name.
func _draw_talk(at: Vector2, text: String, font_size: int) -> void:
	var width := UiStyle.BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var box := Rect2(at.x - width - 30.0, at.y - font_size - 6.0, width + 20.0, font_size + 12.0)
	draw_rect(box.grow(3.0), UiStyle.INK)
	draw_rect(box, Color.WHITE)
	var tip := Vector2(box.end.x, box.position.y + box.size.y * 0.5)
	draw_colored_polygon(PackedVector2Array([tip + Vector2(-1.0, -6.0), tip + Vector2(10.0, 2.0), tip + Vector2(-1.0, 7.0)]), Color.WHITE)
	draw_string(UiStyle.BOLD, Vector2(box.position.x + 10.0, box.end.y - 0.32 * font_size), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, UiStyle.INK)
