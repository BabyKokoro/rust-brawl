class_name VenomSting
extends AimedAbility
## STINGER: venom from the tail on a spot close by. A car right there loses its turbo and weapons.
## A cloud stays on the spot and poisons every other car that drives through it.

signal struck(from: Vector3, to: Vector3, victim: Car)
signal spilled(cloud: VenomCloud)

const TAIL_TIP := Vector3(0.0, 2.6, -0.5)


func _begin() -> void:
	var spot := chosen_spot()
	var victim := _find_victim(spot)
	var to := spot + Vector3.UP * 0.4
	if victim:
		victim.health.take(rules["damage"], car)
		victim.shocked = rules["disable"]
		to = victim.global_position + Vector3.UP
	struck.emit(car.global_transform * TAIL_TIP, to, victim)
	var cloud := VenomCloud.new(car, rules)
	car.get_parent().add_child(cloud)
	cloud.global_position = spot
	spilled.emit(cloud)


## The car closest to the spot, when the splash touches it.
func _find_victim(spot: Vector3) -> Car:
	var best: Car = null
	var nearest: float = rules["splash_radius"]
	for other in _cars_near(spot, nearest + 3.0):
		var away := other.global_position - spot
		var gap := Vector2(away.x, away.z).length() - other.data.hit_size.x * 0.5
		if gap <= nearest and absf(away.y) < VenomCloud.HEIGHT:
			best = other
			nearest = gap
	return best
