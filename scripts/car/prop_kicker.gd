class_name PropKicker
extends RefCounted
## Throws light props out of the way of a moving car. Without this they stick to its bumper,
## and tyres lying flat would pass through the wheels, which are not solid.

const PROP_LAYERS := LooseBody.LOOSE_LAYER | LooseBody.FALLEN_LAYER
const REACH := Vector3(1.3, 1.5, 2.9)
const FRONT := -1.4
const UNDER := 0.75
const DRUM_GAP := 0.4  ## Radius of a drum and a little room.

var car: Car
var _query := PhysicsShapeQueryParameters3D.new()
var _ahead := PhysicsShapeQueryParameters3D.new()


func _init(owner_car: Car) -> void:
	car = owner_car
	var box := BoxShape3D.new()
	box.size = Vector3(REACH.x * 2.0, REACH.y, REACH.z * 2.0)
	_query.shape = box
	_query.collision_mask = PROP_LAYERS
	var nose := BoxShape3D.new()
	nose.size = Vector3(car.data.collision_size.x, 0.8, car.data.collision_size.z)
	_ahead.shape = nose
	_ahead.collision_mask = LooseBody.WALL_LAYER


func update() -> void:
	var speed := car.linear_velocity.length()
	if speed < 2.0:
		return
	_topple(speed)
	var here := car.global_transform
	_query.transform = here * Transform3D(Basis.IDENTITY, Vector3(0.0, REACH.y * 0.5, 0.0))
	for found: Dictionary in car.get_world_3d().direct_space_state.intersect_shape(_query, 16):
		var body := found.collider as LooseBody
		if body == null:
			continue
		if body.collision_layer == LooseBody.FALLEN_LAYER:
			_shove(body, speed)
			continue
		var local := here.affine_inverse() * body.global_position
		var ahead := local.z * signf(car.forward_speed()) < FRONT
		if body.explodes:
			if absf(local.x) < car.data.collision_size.x * 0.5 + DRUM_GAP:
				body.bump(speed, car)
			continue
		if (not ahead and local.y > UNDER) or (ahead and speed < 5.0):
			continue
		if body.linear_velocity.length() < speed * 0.5:
			car.bumped.emit(speed, body.get_meta(&"surface"))
		var side := here.basis.x * (1.0 if local.x >= 0.0 else -1.0)
		body.linear_velocity = car.linear_velocity * (1.08 if ahead else 0.7) + side * (1.5 + speed * randf_range(0.10, 0.30)) + Vector3.UP * (1.5 + speed * randf_range(0.10, 0.24))
		body.angular_velocity = Vector3(randf_range(-6.0, 6.0), randf_range(-4.0, 4.0), randf_range(-6.0, 6.0))


## A fast car breaks a street lamp just before it would hit it like a wall.
func _topple(speed: float) -> void:
	# Look one and a half steps ahead, so the crash never happens.
	var step := car.linear_velocity * car.get_physics_process_delta_time() * 1.5
	_ahead.transform = car.global_transform.translated(step + Vector3.UP * 0.9)
	for found: Dictionary in car.get_world_3d().direct_space_state.intersect_shape(_ahead, 8):
		var body := found.collider as LooseBody
		if body == null or not body.standing or speed < body.topple_speed:
			continue
		var offset := body.global_position - car.global_position
		if offset.dot(car.linear_velocity) <= 0.0:
			continue
		body.topple(car.linear_velocity)
		car.linear_velocity *= body.speed_kept
		car.bumped.emit(speed, body.get_meta(&"surface"))


## A fallen pole slides away instead of stopping the car.
func _shove(body: LooseBody, speed: float) -> void:
	var lying := body.global_transform.basis.y.y < 0.25
	if speed < 4.0 or not lying or body.linear_velocity.length() > speed * 0.3:
		return
	body.sleeping = false
	body.linear_velocity += car.linear_velocity * 0.35 + Vector3.UP * 1.2
	body.angular_velocity += Vector3.UP * randf_range(-1.5, 1.5)
