class_name LooseProps
extends Node3D
## All light props of one kind: many physics bodies, drawn together in one go.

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
	if _bodies[index].sleeping:
		_awake.erase(index)
		show_at(index, _bodies[index].global_transform)
	else:
		_awake[index] = true


func _process(_delta: float) -> void:
	for index: int in _awake:
		show_at(index, _bodies[index].get_global_transform_interpolated())


func show_at(index: int, at: Transform3D) -> void:
	for multi in _drawn:
		multi.set_instance_transform(index, at)
	if _shadows:
		var spot := Transform3D(Basis.IDENTITY.scaled(_shadow_size * clampf(1.4 - at.origin.y * 0.35, 0.0, 1.0)), Vector3(at.origin.x, 0.02, at.origin.z))
		_shadows.set_instance_transform(index, spot)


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
