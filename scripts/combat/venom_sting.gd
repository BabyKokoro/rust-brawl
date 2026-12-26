class_name VenomSting
extends Ability
## STINGER: venom from the tail along the gun's aim. A direct hit switches off turbo and weapons.
## Where the venom lands, a cloud poisons every other car that drives through it.

signal struck(from: Vector3, to: Vector3, victim: Car)
signal spilled(cloud: VenomCloud)

const TAIL_TIP := Vector3(0.0, 2.6, -0.5)


func _begin() -> void:
	var from := car.global_transform * TAIL_TIP
	var direction := car.gun.direction()
	var victim := _find_victim(from, direction)
	var to := from + direction * float(rules["range"])
	if victim:
		victim.health.take(rules["damage"], car)
		victim.shocked = rules["disable"]
		to = victim.global_position + Vector3.UP
	else:
		var hit := Gun.cast(car, from, direction, rules["range"])
		if not hit.is_empty():
			to = hit.position
	struck.emit(from, to, victim)
	var cloud := VenomCloud.new(car, rules)
	car.get_parent().add_child(cloud)
	cloud.global_position = _floor_under(to)
	spilled.emit(cloud)


## The spray is wide, but it still has to be aimed.
func _find_victim(from: Vector3, direction: Vector3) -> Car:
	var best: Car = null
	var best_angle := deg_to_rad(rules["aim_width"])
	for other in _cars_near(car.global_position, rules["range"]):
		var offset := other.global_position + Vector3.UP - from
		var angle := direction.angle_to(offset)
		if offset.length() > rules["range"] or angle > best_angle:
			continue
		var hit := Gun.cast(car, from, offset.normalized(), offset.length())
		if hit.is_empty() or hit.collider == other:
			best = other
			best_angle = angle
	return best


func _floor_under(at: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN * 14.0, 1)
	var hit := car.get_world_3d().direct_space_state.intersect_ray(query)
	return Vector3(at.x, 0.0, at.z) if hit.is_empty() else hit.position
