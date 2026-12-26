class_name CombatOverlay
extends Control
## Crosshair, hit marks, and the name and HP above other cars.

const WALLS := 1
const TAG_RANGE := 75.0
const TAG_HEIGHT := 3.0
const TAG_SIZE := Vector2(96.0, 9.0)
const HIT_TIME := 0.18
const TALK_TIME := 2.4

var car: Car
var _hit: float = 0.0
var _kill: float = 0.0
var _seen: Dictionary = {}
var _look_wait: float = 0.0
var _talk: Dictionary = {}  ## Car to {"text", "left"}.


func _init(owner_car: Car) -> void:
	car = owner_car
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	car.gun.shows_aim = true
	car.gun.fired.connect(func(_from: Vector3, _to: Vector3, hit: Dictionary) -> void:
		if not hit.is_empty() and hit.collider is Car:
			_hit = HIT_TIME
			if not (hit.collider as Car).health.alive:
				_kill = 0.45)


## A short remark beside the name of a bot.
func say(speaker: Car, text: String) -> void:
	_talk[speaker] = {"text": text, "left": TALK_TIME}


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_hit = maxf(_hit - delta, 0.0)
	_kill = maxf(_kill - delta, 0.0)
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
	for other: Car in get_tree().get_nodes_in_group(&"cars"):
		if other == car or not other.health.alive or other.global_position.distance_to(car.global_position) > TAG_RANGE:
			continue
		var query := PhysicsRayQueryParameters3D.create(camera.global_position, other.global_position + Vector3.UP * 1.6, WALLS)
		if car.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			_seen[other] = true


func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	for other: Variant in _seen:
		if is_instance_valid(other) and (other as Car).health.alive:
			_draw_tag(camera, other)
	if car.health.alive and is_instance_valid(car.slot.target):
		_draw_lock(camera, car.slot.target)
	if car.health.alive and not Input.is_action_pressed(&"look_back"):
		_draw_crosshair(camera)


func _draw_tag(camera: Camera3D, other: Car) -> void:
	var at := other.get_global_transform_interpolated().origin + Vector3.UP * TAG_HEIGHT
	if camera.is_position_behind(at):
		return
	var spot := camera.unproject_position(at)
	var distance := camera.global_position.distance_to(at)
	var scale_now := clampf(26.0 / distance, 0.55, 1.15)
	var bar := TAG_SIZE * scale_now
	var corner := spot - Vector2(bar.x * 0.5, bar.y)
	draw_rect(Rect2(corner - Vector2.ONE * 2.0, bar + Vector2.ONE * 4.0), Color(UiStyle.INK, 0.9))
	var ratio := other.health.ratio()
	draw_rect(Rect2(corner, Vector2(bar.x * ratio, bar.y)), UiStyle.PINK if ratio < 0.3 else (UiStyle.YELLOW if ratio < 0.6 else UiStyle.GREEN))
	var font_size := int(19.0 * scale_now)
	if _talk.has(other):
		_draw_talk(corner - Vector2(0.0, 6.0), _talk[other]["text"], maxi(font_size, 15))
	if font_size >= 12:
		var width := UiStyle.BOLD.get_string_size(other.title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var text_at := Vector2(spot.x - width * 0.5, corner.y - 6.0)
		draw_string_outline(UiStyle.BOLD, text_at, other.title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, UiStyle.INK)
		draw_string(UiStyle.BOLD, text_at, other.title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, KillFeed.color_of(other))


## A white bubble to the left of the name.
func _draw_talk(at: Vector2, text: String, font_size: int) -> void:
	var width := UiStyle.BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var box := Rect2(at.x - width - 30.0, at.y - font_size - 6.0, width + 20.0, font_size + 12.0)
	draw_rect(box.grow(3.0), UiStyle.INK)
	draw_rect(box, Color.WHITE)
	var tip := Vector2(box.end.x, box.position.y + box.size.y * 0.5)
	draw_colored_polygon(PackedVector2Array([tip + Vector2(-1.0, -6.0), tip + Vector2(10.0, 2.0), tip + Vector2(-1.0, 7.0)]), Color.WHITE)
	draw_string(UiStyle.BOLD, Vector2(box.position.x + 10.0, box.end.y - 0.32 * font_size), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, UiStyle.INK)


## The ring closes around the target while the seeker looks at it.
func _draw_lock(camera: Camera3D, other: Car) -> void:
	var at := other.get_global_transform_interpolated().origin + Vector3.UP
	if camera.is_position_behind(at):
		return
	var spot := camera.unproject_position(at)
	var part := car.slot.lock
	var locked := part >= 1.0
	var radius := clampf(1500.0 / camera.global_position.distance_to(at), 26.0, 120.0) * lerpf(1.5, 1.0, part)
	var color := UiStyle.PINK if locked else UiStyle.YELLOW
	draw_arc(spot, radius, -PI / 2.0, -PI / 2.0 + TAU * part, 48, Color(UiStyle.INK, 0.8), 8.0, true)
	draw_arc(spot, radius, -PI / 2.0, -PI / 2.0 + TAU * part, 48, color, 4.0, true)
	draw_arc(spot, radius, 0.0, TAU, 48, Color(color, 0.25), 2.0, true)
	if locked:
		var width := UiStyle.BOLD.get_string_size("LOCKED", HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var text_at := spot + Vector2(-width * 0.5, radius + 24.0)
		draw_string_outline(UiStyle.BOLD, text_at, "LOCKED", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, UiStyle.INK)
		draw_string(UiStyle.BOLD, text_at, "LOCKED", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, color)


func _draw_crosshair(camera: Camera3D) -> void:
	var at := car.get_global_transform_interpolated()
	var spot := AimView.mouse_spot(car, at, camera, get_viewport().get_mouse_position()) if car.input.aiming else AimView.forward_spot(car, at, camera)
	var locked := car.gun.on_target
	var color := UiStyle.MUTED if car.gun.cooling else (UiStyle.PINK if locked else UiStyle.CYAN)
	var radius := 10.0 if locked else 13.0
	for pass_now: Array in [[5.0, Color(UiStyle.INK, 0.85)], [2.5, color]]:
		draw_arc(spot, radius, 0.0, TAU, 28, pass_now[1], pass_now[0], true)
		for side: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(spot + side * (radius - 4.0), spot + side * (radius + 7.0), pass_now[1], pass_now[0])
	draw_circle(spot, 2.0, color)
	if car.gun.heat > 0.02:
		draw_arc(spot, radius + 13.0, -PI / 2.0, -PI / 2.0 + TAU * car.gun.heat, 32, UiStyle.PINK if car.gun.heat > 0.8 or car.gun.cooling else UiStyle.YELLOW, 3.0, true)
	if _hit > 0.0 or _kill > 0.0:
		var mark := UiStyle.PINK if _kill > 0.0 else Color.WHITE
		var far := 26.0 if _kill > 0.0 else 20.0
		for side: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
			draw_line(spot + side * 8.0, spot + side * far * 0.75, mark, 3.0)
