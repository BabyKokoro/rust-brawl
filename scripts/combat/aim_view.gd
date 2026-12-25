class_name AimView
extends RefCounted
## Where the crosshair is on the screen. It follows the mouse exactly and only stops at the
## two sides that the gun can reach. It never looks at what is behind it, so nothing pulls on it.

## The limit is measured at this distance, so both sides stay at the same place on the screen.
const DISTANCE := 25.0


static func mouse_spot(car: Car, at: Transform3D, camera: Camera3D, mouse: Vector2) -> Vector2:
	var limit := deg_to_rad(car.gun.data.aim_limit)
	var left := _side(car, at, limit)
	var right := _side(car, at, -limit)
	if camera.is_position_behind(left) or camera.is_position_behind(right):
		return mouse
	var from := camera.unproject_position(left).x
	var to := camera.unproject_position(right).x
	return Vector2(clampf(mouse.x, minf(from, to), maxf(from, to)), mouse.y)


## Straight ahead, for driving without a mouse.
static func forward_spot(car: Car, at: Transform3D, camera: Camera3D) -> Vector2:
	var ahead := at * Vector3(0.0, Gun.BUMPER_HEIGHT, -DISTANCE)
	return Vector2(-100.0, -100.0) if camera.is_position_behind(ahead) else camera.unproject_position(ahead)


static func _side(car: Car, at: Transform3D, yaw: float) -> Vector3:
	return at * (car.data.gun_pivot + Basis(Vector3.UP, yaw) * Vector3.FORWARD * DISTANCE)
