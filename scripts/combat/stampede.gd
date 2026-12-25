class_name Stampede
extends Ability
## IRONHORN: a short charge straight ahead that throws other cars away.

signal struck(victim: Car)

var _victims: Array[Car] = []


func _begin() -> void:
	_victims.clear()
	car.health.front_guard = rules["front_damage"]


## Called by the car instead of its normal engine.
func drive(delta: float) -> void:
	var forward := -car.global_transform.basis.z
	var missing := float(rules["speed_kmh"]) / Car.KMH - car.forward_speed()
	var change := clampf(missing, 0.0, float(rules["acceleration"]) * delta)
	car.apply_central_impulse(forward * change * car.mass)


## Running into a wall ends the charge.
func hit_wall() -> void:
	time = rules["duration"]


func strike(victim: Car) -> void:
	if victim in _victims or not victim.health.alive:
		return
	_victims.append(victim)
	victim.health.take(rules["damage"], car)
	# Thrown ahead, up and to its own side, so the heavy car passes below it.
	var axes := car.global_transform.basis
	var side := signf((victim.global_position - car.global_position).dot(axes.x) + randf_range(-0.2, 0.2))
	var turn: float = rules["spin"]
	victim.linear_velocity = -axes.z * float(rules["push"]) + axes.x * side * float(rules["side_push"]) + Vector3.UP * float(rules["lift"])
	victim.angular_velocity = -axes.z * side * turn + Vector3.UP * randf_range(-1.0, 1.0) * turn
	car.linear_velocity *= float(rules["speed_after_hit"])
	struck.emit(victim)


func _stop() -> void:
	car.health.front_guard = 1.0
