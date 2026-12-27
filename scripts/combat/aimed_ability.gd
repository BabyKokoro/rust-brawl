class_name AimedAbility
extends Ability
## A special move that lands on a chosen spot. The spot always lies on the ground: in reach, and in front of the car.

const STEP_BACK := 1.5
const WALL := 0.7  ## A point this high above the ground lies on a wall.

## Where the move would land.
class Spot:
	var at: Vector3
	var is_far: bool  ## It wanted to go farther than the move can reach.

var _point := Vector3.ZERO
var _aimed_car: Car = null  ## A car under the crosshair is followed until the move leaves.


func _on_triggered() -> void:
	var input := car.input
	if input.has_skill_point:
		_point = input.skill_point
		_aimed_car = input.skill_car
	else:
		_point = input.aim_point if input.aiming else car.gun.pivot() + car.gun.direction() * float(rules["range"])
		_aimed_car = null


## The spot of the move that was started.
func chosen_spot() -> Vector3:
	if is_instance_valid(_aimed_car) and _aimed_car.health.alive:
		_point = _aimed_car.global_position
	return find_spot(_point).at


## The place on the ground for any point in the world. Behind the reach it stops at the full distance,
## in front of a wall it lies at its foot, and over water it moves back to the shore.
func find_spot(point: Vector3) -> Spot:
	var ahead := -car.global_transform.basis.z
	ahead = Vector3(ahead.x, 0.0, ahead.z).normalized()
	var offset := point - car.global_position
	offset.y = 0.0
	var limit := deg_to_rad(car.data.weapon.aim_limit + Gun.CLOSE_EXTRA)
	var side := clampf(ahead.signed_angle_to(offset, Vector3.UP), -limit, limit) if offset.length() > 0.1 else 0.0
	var way := ahead.rotated(Vector3.UP, side)
	var far := offset.length()
	var spot := Spot.new()
	spot.is_far = far > float(rules["range"])
	var top := point.y + 0.5
	if spot.is_far:
		far = rules["range"]
		top = car.global_position.y + 2.0
	while far > 0.0:
		var ground := _ground_below(Vector3(car.global_position.x + way.x * far, top, car.global_position.z + way.z * far))
		if ground == Vector3.INF:
			# Over water, or at the side of the quay below the ground.
			top = maxf(top, car.global_position.y + 2.0)
		else:
			var drop := top - 0.5 - ground.y
			if not _is_inside_wall(ground) and (spot.is_far or (drop > -0.1 and drop < WALL)):
				spot.at = ground
				return spot
			# In or on a wall. One step back it is free.
			top = ground.y + 0.5
		far -= STEP_BACK
	spot.at = car.global_position
	return spot


## A ray that starts inside a wall does not notice it.
func _is_inside_wall(ground: Vector3) -> bool:
	var query := PhysicsPointQueryParameters3D.new()
	query.position = ground + Vector3.UP * 0.6
	query.collision_mask = 1
	return not car.get_world_3d().direct_space_state.intersect_point(query, 1).is_empty()


func _ground_below(at: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 30.0, 1)
	var hit := car.get_world_3d().direct_space_state.intersect_ray(query)
	return Vector3.INF if hit.is_empty() else hit.position
