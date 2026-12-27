class_name CombatOverlay
extends Control
## Crosshair, lock and hit marks of the player.

const HIT_TIME := 0.18

var car: Car
var _hit: float = 0.0
var _kill: float = 0.0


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


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_hit = maxf(_hit - delta, 0.0)
	_kill = maxf(_kill - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or Input.is_action_pressed(&"scoreboard"):
		return
	if car.health.alive and is_instance_valid(car.slot.target):
		_draw_lock(camera, car.slot.target)
	if car.health.alive and not Input.is_action_pressed(&"look_back"):
		_draw_crosshair(camera)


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
