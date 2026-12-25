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
	cloud.global_position = Vector3(to.x, 0.0, to.z)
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
