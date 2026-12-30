class_name DangerGuard
extends RefCounted
## Keeps a car off the mines its driver knows of. The pilot already picks a way around them, but a car has a
## length and drives in curves. So this looks at the path of the whole car for the next second, and changes
## the steering as little as needed. When every way leads over a mine it brakes.

const STEERS := [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1, 1.6, -1.6, 2.0, -2.0]
const STEP := 0.12  ## Seconds
const SLOW := 3.0
const SLOWEST := 2.0  ## Metres per second. Standing still is never dangerous.
const HEIGHT := 2.5  ## A mine on the deck does not matter below it.


## Changes the commands only when they would lead over a mine.
static func apply(car: Car, input: DriverInput, dangers: PackedVector3Array, rules: Dictionary) -> void:
	var speed := car.forward_speed()
	if absf(speed) < SLOWEST:
		speed = SLOWEST * (signf(input.throttle) if input.throttle != 0.0 else 1.0)
		if input.brake:
			return
	var reach := absf(speed) * float(rules["danger_time"]) + 7.0
	var near := PackedVector3Array()
	for at in dangers:
		if at.distance_to(car.global_position) < reach and absf(at.y - car.global_position.y) < HEIGHT:
			near.append(car.global_transform.affine_inverse() * at)
	if near.is_empty():
		return
	# Right beside a mine every way is close to it. Then no way may lead any closer.
	var need := minf(float(Items.info("mine")["trigger_radius"]) + float(rules["danger_gap"]), _gap_at(car, Vector2.ZERO, 0.0, near) - 0.02)
	var steer := _free_steer(car, input.steer, speed, near, need, rules["danger_time"])
	if not is_nan(steer):
		input.steer = steer
		return
	if absf(speed) < SLOW:
		# Almost standing: the way out may be the other way.
		steer = _free_steer(car, 0.0, -speed, near, need, rules["danger_time"])
		if not is_nan(steer):
			input.steer = steer
			input.throttle = -signf(speed)
			input.turbo = false
			return
	input.turbo = false
	input.brake = true


## The free steering that is closest to the wanted one. NAN when every way leads over a mine.
static func _free_steer(car: Car, wanted: float, speed: float, near: PackedVector3Array, need: float, time: float) -> float:
	for change: float in STEERS:
		var steer := clampf(wanted + change, -1.0, 1.0)
		if _gap_on_path(car, steer, speed, near, time) >= need:
			return steer
	return NAN


## The smallest distance between the car and a mine on the way.
static func _gap_on_path(car: Car, steer: float, speed: float, near: PackedVector3Array, time: float) -> float:
	var turn := steer * car.data.turn_rate * clampf(absf(speed) / 7.0, 0.0, 1.0) * lerpf(1.0, 0.62, clampf(absf(speed) / 40.0, 0.0, 1.0)) * signf(speed)
	var at := Vector2.ZERO
	var angle := 0.0
	var least := INF
	for i in ceili(time / STEP):
		angle += turn * STEP
		at += Vector2(sin(angle), cos(angle)) * speed * STEP
		least = minf(least, _gap_at(car, at, angle, near))
	return least


## From the side of the car to the nearest mine, with the car at another place. X is to the right and y ahead,
## seen from where the car is now.
static func _gap_at(car: Car, at: Vector2, angle: float, near: PackedVector3Array) -> float:
	var half := Vector2(car.data.hit_size.x, car.data.hit_size.z) * 0.5
	var ahead := Vector2(sin(angle), cos(angle))
	var least := INF
	for danger in near:
		var offset := Vector2(danger.x, -danger.z) - at
		var along := maxf(absf(offset.dot(ahead)) - half.y, 0.0)
		var beside := maxf(absf(offset.dot(Vector2(ahead.y, -ahead.x))) - half.x, 0.0)
		least = minf(least, Vector2(along, beside).length())
	return least
