class_name PropKicker
extends RefCounted
## Throws light props out of the way of a moving car. Without this they stick to its bumper,
## and tyres lying flat would pass through the wheels, which are not solid.

const PROP_LAYER := 4
const REACH := Vector3(1.3, 1.5, 2.9)
const FRONT := -1.4
const UNDER := 0.75

var car: Car
var _query := PhysicsShapeQueryParameters3D.new()


func _init(owner_car: Car) -> void:
	car = owner_car
	var box := BoxShape3D.new()
	box.size = Vector3(REACH.x * 2.0, REACH.y, REACH.z * 2.0)
	_query.shape = box
	_query.collision_mask = PROP_LAYER


func update() -> void:
	var speed := car.linear_velocity.length()
	if speed < 2.0:
		return
	var here := car.global_transform
	_query.transform = here * Transform3D(Basis.IDENTITY, Vector3(0.0, REACH.y * 0.5, 0.0))
	for found: Dictionary in car.get_world_3d().direct_space_state.intersect_shape(_query, 16):
		var body := found.collider as LooseBody
		if body == null:
			continue
		var local := here.affine_inverse() * body.global_position
		var ahead := local.z * signf(car.forward_speed()) < FRONT
		if (not ahead and local.y > UNDER) or (ahead and speed < 5.0):
			continue
		if body.linear_velocity.length() < speed * 0.5:
			car.bumped.emit(speed, body.get_meta(&"surface"))
		var side := here.basis.x * (1.0 if local.x >= 0.0 else -1.0)
		body.linear_velocity = car.linear_velocity * (1.08 if ahead else 0.7) + side * (1.5 + speed * randf_range(0.10, 0.30)) + Vector3.UP * (1.5 + speed * randf_range(0.10, 0.24))
		body.angular_velocity = Vector3(randf_range(-6.0, 6.0), randf_range(-4.0, 4.0), randf_range(-6.0, 6.0))
