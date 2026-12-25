class_name ShockSting
extends Ability
## STINGER: venom from the tail along the gun's aim. It switches off turbo and weapons,
## and the poison keeps eating HP for a while.

signal struck(from: Vector3, to: Vector3, victim: Car)

const TAIL_TIP := Vector3(0.0, 2.6, -0.5)


func _begin() -> void:
	var from := car.global_transform * TAIL_TIP
	var direction := car.gun.direction()
	var victim := _find_victim(from, direction)
	if victim:
		victim.health.take(rules["damage"], car)
		victim.shocked = rules["disable"]
		victim.poison.start(rules["poison_per_second"], rules["poison_time"], car)
		struck.emit(from, victim.global_position + Vector3.UP, victim)
		return
	var hit := Gun.cast(car, from, direction, rules["range"])
	struck.emit(from, hit.position if not hit.is_empty() else from + direction * rules["range"], null)


## The spray is wide, but it still has to be aimed.
func _find_victim(from: Vector3, direction: Vector3) -> Car:
	var best: Car = null
	var best_angle := deg_to_rad(rules["aim_width"])
	for other: Car in car.get_tree().get_nodes_in_group(&"cars"):
		if other == car or not other.health.alive:
			continue
		var offset := other.global_position + Vector3.UP - from
		var angle := direction.angle_to(offset)
		if offset.length() > rules["range"] or angle > best_angle:
			continue
		var hit := Gun.cast(car, from, offset.normalized(), offset.length())
		if hit.is_empty() or hit.collider == other:
			best = other
			best_angle = angle
	return best
