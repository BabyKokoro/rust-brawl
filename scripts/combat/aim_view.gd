class_name AimView
extends RefCounted
## How far the crosshair may move on the screen. It stops at the two sides that the gun can reach,
## and above and below at the edge of the screen. It never looks at what is behind it, so nothing pulls on it.

## The limit is measured at this distance, so both sides stay at the same place on the screen.
const DISTANCE := 25.0
const EDGE := 22.0  ## Pixels, so the whole crosshair stays on the screen.


static func keep_inside(car: Car, at: Transform3D, camera: Camera3D, spot: Vector2) -> Vector2:
	var size := camera.get_viewport().get_visible_rect().size
	spot = spot.clamp(Vector2.ONE * EDGE, size - Vector2.ONE * EDGE)
	var limit := deg_to_rad(car.gun.data.aim_limit)
	var left := _side(car, at, limit)
	var right := _side(car, at, -limit)
	if camera.is_position_behind(left) or camera.is_position_behind(right):
		return spot
	var from := camera.unproject_position(left).x
	var to := camera.unproject_position(right).x
	spot.x = clampf(spot.x, minf(from, to), maxf(from, to))
	return spot


## Straight ahead, for driving without a mouse.
static func forward_spot(car: Car, at: Transform3D, camera: Camera3D) -> Vector2:
	var ahead := at * Vector3(0.0, Gun.BUMPER_HEIGHT, -DISTANCE)
	return Vector2(-100.0, -100.0) if camera.is_position_behind(ahead) else camera.unproject_position(ahead)


static func _side(car: Car, at: Transform3D, yaw: float) -> Vector3:
	return at * (car.data.gun_pivot + Basis(Vector3.UP, yaw) * Vector3.FORWARD * DISTANCE)
