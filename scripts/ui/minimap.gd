class_name Minimap
extends Control
## A piece of the map from above, with north at the top. It follows the car on the screen.

const SIZE := Vector2(192.0, 150.0)
const RANGE := 68.0  ## Metres from the middle to the left and right side.
const MARGIN := 1.08  ## The picture shows this much of the map, with some water around it.

var car: Car
var _picture: Texture2D
var _reach: float


func _init(map: String, half_size: float) -> void:
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_picture = UiStyle.icon("map_%s" % map)
	_reach = half_size * MARGIN


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


## The middle of the window. At the edge of the map it stops, so it never shows emptiness.
func center() -> Vector2:
	var half := Vector2(RANGE, RANGE * SIZE.y / SIZE.x).min(Vector2.ONE * _reach)
	var at := car.get_global_transform_interpolated().origin
	return Vector2(clampf(at.x, half.x - _reach, _reach - half.x), clampf(at.z, half.y - _reach, _reach - half.y))


## Where a place of the world lies on this control.
func spot_of(at: Vector3) -> Vector2:
	return (Vector2(at.x, at.z) - center()) * SIZE.x * 0.5 / RANGE + SIZE * 0.5


func _draw() -> void:
	if not is_instance_valid(car):
		return
	var half := Vector2(RANGE, RANGE * SIZE.y / SIZE.x)
	var pixels := _picture.get_size() / (_reach * 2.0)
	draw_texture_rect_region(_picture, Rect2(Vector2.ZERO, SIZE), Rect2((center() - half + Vector2.ONE * _reach) * pixels, half * 2.0 * pixels))
	for other: Car in get_tree().get_nodes_in_group(&"cars"):
		if other != car and other.health.alive:
			_draw_other(other)
	_draw_own()
	draw_rect(Rect2(Vector2.ONE, SIZE - Vector2.ONE * 2.0), SteelPlate.EDGE, false, 4.0)


## A car outside the window becomes a smaller dot at its edge.
func _draw_other(other: Car) -> void:
	var spot := spot_of(other.get_global_transform_interpolated().origin)
	var inside := Rect2(Vector2.ONE * 8.0, SIZE - Vector2.ONE * 16.0)
	var is_near := inside.has_point(spot)
	spot = spot.clamp(inside.position, inside.end)
	draw_circle(spot, 7.5 if is_near else 5.5, UiStyle.INK)
	draw_circle(spot, 5.5 if is_near else 3.5, KillFeed.color_of(other))


func _draw_own() -> void:
	var at := car.get_global_transform_interpolated()
	var ahead := Vector2(-at.basis.z.x, -at.basis.z.z)
	if ahead.length_squared() < 0.01:
		return
	ahead = ahead.normalized()
	var side := ahead.orthogonal()
	var spot := spot_of(at.origin)
	for look: Array in [[12.0, UiStyle.INK], [8.5, KillFeed.color_of(car)]]:
		var s: float = look[0]
		draw_colored_polygon(PackedVector2Array([spot + ahead * s, spot + side * s * 0.75 - ahead * s * 0.8, spot - ahead * s * 0.35, spot - side * s * 0.75 - ahead * s * 0.8]), look[1])
