class_name SkyStrike
extends Ability
## TALON: marks the spot the gun points at. A moment later an eagle of light dives on it.
## A direct hit hurts the most, and the wind of its wings throws every car around.

signal marked(eagle: DivingEagle)

const STEP_BACK := 2.0


func _begin() -> void:
	var eagle := DivingEagle.new(car, rules)
	car.get_parent().add_child(eagle)
	eagle.global_position = find_spot()
	marked.emit(eagle)


## The ground below the first thing the gun points at. Over water the spot moves back to the shore.
func find_spot() -> Vector3:
	var from := car.gun.pivot()
	var ahead := car.gun.direction()
	var hit := Gun.cast(car, from, ahead, rules["range"])
	var far: float = from.distance_to(hit.position) if not hit.is_empty() else float(rules["range"])
	while far > 0.0:
		var ground := _ground_below(from + ahead * far)
		if ground != Vector3.INF:
			return ground
		far -= STEP_BACK
	return car.global_position


func _ground_below(at: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN * 30.0, 1)
	var hit := car.get_world_3d().direct_space_state.intersect_ray(query)
	return Vector3.INF if hit.is_empty() else hit.position
