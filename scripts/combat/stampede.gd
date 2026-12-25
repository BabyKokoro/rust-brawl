class_name Stampede
extends Ability
## IRONHORN: a short charge straight ahead that throws other cars away.
## The crash sends out a shock wave, so cars beside the victim fly too.

signal struck(victim: Car)
signal waved(at: Vector3)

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
	if is_active() and time < rules["duration"]:
		time = rules["duration"]
		_shock_wave(car.global_position - car.global_transform.basis.z * 2.5)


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
	_shock_wave(victim.global_position)


## Throws every car around the crash that was not hit yet.
func _shock_wave(at: Vector3) -> void:
	for other in _cars_near(at, rules["wave_radius"]):
		if other in _victims:
			continue
		_victims.append(other)
		other.health.take(rules["wave_damage"], car)
		var away := other.global_position - at
		away.y = 0.0
		away = away.normalized() if away.length() > 0.1 else car.global_transform.basis.x
		other.linear_velocity += away * float(rules["wave_push"]) + Vector3.UP * float(rules["wave_lift"])
		other.angular_velocity += away.cross(Vector3.DOWN) * float(rules["spin"]) * 0.6
	waved.emit(at)


func _stop() -> void:
	car.health.front_guard = 1.0
