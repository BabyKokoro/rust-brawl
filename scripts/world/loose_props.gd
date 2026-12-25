class_name LooseProps
extends Node3D
## All light props of one kind: many physics bodies, drawn together in one go.

const REACH := Vector3(1.3, 1.5, 2.9)
const FRONT := -1.4

var _bodies: Array[LooseBody] = []
var _drawn: Array[MultiMesh] = []
var _shadows: MultiMesh
var _shadow_size := Vector3.ONE
var _awake: Dictionary = {}


func _init(info: Dictionary, places: Array) -> void:
	var box: Array = info["box"][0]
	_shadow_size = Vector3(box[3] * 1.35 + 0.5, 1.0, box[5] * 1.35 + 0.5)
	for at: Transform3D in places:
		var body := LooseBody.new(info, at)
		body.sleeping_state_changed.connect(_on_sleep_changed.bind(_bodies.size()))
		_bodies.append(body)
		add_child(body)


## Every mesh added here follows the bodies.
func draw_with(multi: MultiMesh) -> void:
	_drawn.append(multi)


func draw_shadows_with(multi: MultiMesh) -> void:
	_shadows = multi


func _on_sleep_changed(index: int) -> void:
	# A body that fell asleep is drawn one last time at its resting place.
	_awake[index] = not _bodies[index].sleeping
	if _bodies[index].sleeping:
		show_at(index, _bodies[index].global_transform)


func _process(_delta: float) -> void:
	for index: int in _awake:
		if _awake[index]:
			show_at(index, _bodies[index].get_global_transform_interpolated())


func show_at(index: int, at: Transform3D) -> void:
	for multi in _drawn:
		multi.set_instance_transform(index, at)
	if _shadows:
		var spot := Transform3D(Basis.IDENTITY.scaled(_shadow_size * clampf(1.4 - at.origin.y * 0.35, 0.0, 1.0)), Vector3(at.origin.x, 0.02, at.origin.z))
		_shadows.set_instance_transform(index, spot)


## Throws props out of the way of a moving car. Without this they stick to its bumper,
## and tyres lying flat would pass through the wheels, which are not solid.
func _physics_process(_delta: float) -> void:
	for car: Car in get_tree().get_nodes_in_group(&"cars"):
		if car.linear_velocity.length_squared() < 4.0:
			continue
		var here := car.global_position
		for body in _bodies:
			var offset := body.global_position - here
			if absf(offset.x) > 3.2 or absf(offset.z) > 3.2 or offset.y > REACH.y:
				continue
			var local := offset * car.global_transform.basis
			if absf(local.x) < REACH.x and absf(local.z) < REACH.z and local.y < REACH.y:
				var speed := car.linear_velocity.length()
				var ahead := local.z * signf(car.forward_speed()) < FRONT
				if not ahead and local.y > 0.75:
					continue
				if ahead and speed < 5.0:
					continue
				var side := car.global_transform.basis.x * (1.0 if local.x >= 0.0 else -1.0)
				if body.linear_velocity.length() < speed * 0.5:
					car.bumped.emit(speed, body.get_meta(&"surface"))
				body.linear_velocity = car.linear_velocity * (1.08 if ahead else 0.7) + side * (1.5 + speed * randf_range(0.10, 0.30)) + Vector3.UP * (1.5 + speed * randf_range(0.10, 0.24))
				body.angular_velocity = Vector3(randf_range(-6.0, 6.0), randf_range(-4.0, 4.0), randf_range(-6.0, 6.0))


## Pushes everything near an explosion.
func blast(at: Vector3, radius: float, push: float) -> void:
	for body in _bodies:
		var offset := body.global_position + Vector3.UP * 0.5 - at
		var distance := offset.length()
		if distance > radius:
			continue
		var power := push * (1.0 - distance / radius)
		body.linear_velocity += offset.normalized() * power + Vector3.UP * power * 0.6
		body.angular_velocity += Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * power
