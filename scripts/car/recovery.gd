class_name Recovery
extends RefCounted
## Gets a stuck, flipped or fallen car going again, close to where it already is.
## It never sends a car back to its spawn, so it cannot be used to escape a fight.

const RULES_FILE := "res://data/recovery.json"
const UPRIGHT_LIMIT := 0.35
const LOWEST := -8.0
const SAFE_SPOT_INTERVAL := 0.5
const DIRECTIONS := 12
const CLEARANCE := 0.75
const SAME_PLACE := 5.0
const WAY_OUT := 25.0
const WHEEL_STEP := 0.35

static var _rules: Dictionary = {}
static var _routes: RouteMap  ## Only for a map with open edges.
static var _fall_height: float = LOWEST

signal freed

var car: Car
var progress: float = 0.0  ## 0 to 1 while the button is held.
var cooldown: float = 0.0
var stuck_time: float = 0.0  ## How long the car has pushed without moving.

var _flipped_time: float = 0.0
var _safe_timer: float = 0.0
var _safe_spot := Transform3D.IDENTITY
var _released: bool = true
var _freed_at := Vector3.INF  ## Where the button was used last.


func _init(owner_car: Car) -> void:
	car = owner_car
	if _rules.is_empty():
		_rules = JSON.parse_string(FileAccess.get_file_as_string(RULES_FILE))


static func use_map(routes: RouteMap, fall_height: float) -> void:
	_routes = routes
	_fall_height = fall_height


func reset(at: Transform3D) -> void:
	_safe_spot = at
	progress = 0.0
	cooldown = 0.0
	stuck_time = 0.0
	_flipped_time = 0.0
	_freed_at = Vector3.INF


func is_flipped() -> bool:
	return car.global_transform.basis.y.y < UPRIGHT_LIMIT


func is_slow() -> bool:
	return car.linear_velocity.length() * Car.KMH < _rules["max_speed_kmh"]


## A car under fire cannot use this to get away.
func is_locked() -> bool:
	return car.health.recently_attacked()


func needs_help() -> bool:
	return is_flipped() or stuck_time > _rules["stuck_hint_delay"]


func update(delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)
	if car.global_position.y < _fall_height:
		_move_to(_find_free_spot(_safe_spot))
		return
	_remember_safe_spot(delta)
	var braking := car.input.drift or car.input.brake
	var pushing := not braking and absf(car.input.throttle) > 0.5 and car.linear_velocity.length() < 0.8
	stuck_time = stuck_time + delta if pushing else 0.0

	_flipped_time = _flipped_time + delta if is_flipped() else 0.0
	if _flipped_time > _rules["flipped_delay"]:
		_move_to(_find_free_spot())
		return
	_released = _released or not car.input.unstick
	if car.input.unstick and _released and cooldown == 0.0 and is_slow() and not is_locked():
		progress += delta / float(_rules["hold_time"])
		if progress >= 1.0:
			var again := car.global_position.distance_to(_freed_at) < SAME_PLACE
			_move_to(_find_way_out() if again else _find_free_spot())
			_freed_at = car.global_position
			cooldown = _rules["cooldown"]
			_released = false
			freed.emit()
	else:
		progress = 0.0


func _remember_safe_spot(delta: float) -> void:
	_safe_timer += delta
	if _safe_timer < SAFE_SPOT_INTERVAL:
		return
	_safe_timer = 0.0
	if car.grounded_wheels == 4 and car.global_transform.basis.y.y > 0.97 and (_routes == null or _routes.is_free(car.global_position)):
		_safe_spot = Transform3D(_level_heading(), car.global_position + Vector3.UP * 0.3)


func _level_heading() -> Basis:
	var heading := -car.global_transform.basis.z
	heading.y = 0.0
	return Basis.looking_at(heading.normalized() if heading.length_squared() > 0.01 else Vector3.FORWARD)


## Looks for room in growing circles around the car and never behind a wall.
func _find_free_spot(around := Transform3D(_level_heading(), car.global_position)) -> Transform3D:
	var facing := around.basis
	var radius := 0.0
	while radius <= _rules["search_radius"]:
		for i in (DIRECTIONS if radius > 0.0 else 1):
			var offset := Vector3.BACK.rotated(Vector3.UP, TAU * i / DIRECTIONS) * radius
			var spot: Variant = _check_spot(around.origin, around.origin + facing * offset, facing)
			if spot != null:
				return spot
		radius += 1.0
	return _safe_spot


## The button did not help here before, so this time the nose turns to the side with the most room.
func _find_way_out() -> Transform3D:
	var spot := _find_free_spot()
	var space := car.get_world_3d().direct_space_state
	var best := spot
	var best_room := 0.0
	for i in DIRECTIONS:
		var facing := Basis(Vector3.UP, TAU * i / DIRECTIONS)
		if _check_spot(spot.origin, spot.origin, facing) == null:
			continue
		var from := spot.origin + Vector3.UP * 0.5
		var ahead := -facing.z
		var room := 0.0
		while room < WAY_OUT and not (_routes and _routes.is_void(spot.origin + ahead * (room + 1.0))):
			room += 1.0
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + ahead * (room + 0.1), 1, [car.get_rid()]))
		if not hit.is_empty():
			room = from.distance_to(hit.position)
		if room > best_room:
			best_room = room
			best = Transform3D(facing, spot.origin)
	return best


func _check_spot(center: Vector3, at: Vector3, facing: Basis) -> Variant:
	var space := car.get_world_3d().direct_space_state
	var skip: Array[RID] = [car.get_rid()]
	if _routes and _routes.is_void(at):
		return null
	var eye := center + Vector3.UP
	var path := PhysicsRayQueryParameters3D.create(eye, at + Vector3.UP, 1, skip)
	if at.distance_to(center) > 0.1 and not space.intersect_ray(path).is_empty():
		return null
	var down := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.5, at + Vector3.DOWN * 4.0, 1, skip)
	var ground := space.intersect_ray(down)
	if ground.is_empty() or ground.normal.y < 0.9 or not _carries_wheels(ground, facing):
		return null
	var shape := BoxShape3D.new()
	shape.size = car.data.collision_size + Vector3(0.5, 0.0, 0.5)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(facing, ground.position + Vector3.UP * (CLEARANCE + shape.size.y * 0.5))
	query.collision_mask = 3
	query.exclude = skip
	if not space.intersect_shape(query, 1).is_empty():
		return null
	return Transform3D(facing, ground.position + Vector3.UP * 0.3)


## All four wheels need ground. On top of a barrier the car would hang with its wheels in the air.
func _carries_wheels(ground: Dictionary, facing: Basis) -> bool:
	var space := car.get_world_3d().direct_space_state
	for corner: Vector2 in [Vector2(1.0, 1.0), Vector2(-1.0, 1.0), Vector2(1.0, -1.0), Vector2(-1.0, -1.0)]:
		var offset := facing * Vector3(corner.x * car.data.track_half, 0.0, corner.y * car.data.wheel_base_half)
		# The same height as in the middle, or what the slope makes of it.
		offset.y = -(ground.normal.x * offset.x + ground.normal.z * offset.z) / ground.normal.y
		var at: Vector3 = ground.position + offset
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * WHEEL_STEP, at + Vector3.DOWN * WHEEL_STEP, 1, [car.get_rid()])).is_empty():
			return false
	return true


func _move_to(at: Transform3D) -> void:
	car.teleport(at)
	progress = 0.0
	stuck_time = 0.0
	_flipped_time = 0.0
