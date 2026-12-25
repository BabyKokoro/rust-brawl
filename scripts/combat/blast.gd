class_name Blast
extends RefCounted
## Damage around an explosion. It is full in the middle and falls to half at the edge.
## Walls stop it, so hiding behind something helps.

const WALLS := 1
const EDGE_SHARE := 0.5


static func hurt(tree: SceneTree, at: Vector3, radius: float, damage: float, attacker: Car, skip: Car = null) -> void:
	for car: Car in tree.get_nodes_in_group(&"cars"):
		if car == skip or not car.health.alive:
			continue
		var distance := maxf(at.distance_to(car.global_position + Vector3.UP * 0.8) - car.data.hit_size.x * 0.5, 0.0)
		if distance > radius or _is_covered(car, at):
			continue
		var amount := damage * lerpf(1.0, EDGE_SHARE, distance / radius)
		if is_instance_valid(attacker) and attacker != car:
			attacker.deal_damage(car, amount)
		else:
			car.health.take(amount, null)


static func _is_covered(car: Car, at: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, car.global_position + Vector3.UP * 1.2, WALLS)
	return not car.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
