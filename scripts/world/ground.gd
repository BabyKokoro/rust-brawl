class_name Ground
extends Node3D
## The concrete floor of an arena. A map can have several pieces with water between them.

const DEPTH := 8.0
const WALL_HEIGHT := 14.0

var _material := ShaderMaterial.new()


func _init(map: Dictionary, pieces: Array[Rect2], open_edges: bool) -> void:
	var half: float = map["half_size"]
	_material.shader = preload("res://shaders/ground.gdshader")
	# Shadows and road markings are painted by tools/maps/bake_shadows.py.
	_material.set_shader_parameter(&"shadow", load("res://assets/textures/%s_shadow.png" % map["id"]))
	_material.set_shader_parameter(&"half_size", half)
	_material.set_shader_parameter(&"marked", 1.0 if map.has("paint") else 0.0)
	_material.set_shader_parameter(&"paint", load("res://assets/textures/ground.png"))
	_material.set_shader_parameter(&"wetness", load("res://assets/textures/ground_roughness.png"))
	var body := StaticBody3D.new()
	body.set_meta(&"surface", "concrete")
	body.set_meta(&"marks", true)
	add_child(body)
	for piece in pieces:
		var center := Vector3(piece.get_center().x, 0.0, piece.get_center().y)
		var plane := PlaneMesh.new()
		plane.size = piece.size
		plane.material = _material
		var node := MeshInstance3D.new()
		node.mesh = plane
		node.position = center
		add_child(node)
		_add_box(body, center + Vector3.DOWN * DEPTH * 0.5, Vector3(piece.size.x, DEPTH, piece.size.y))
	if open_edges:
		return
	for side: float in [-1.0, 1.0]:
		var wall := side * (half + 0.6)
		_add_box(body, Vector3(wall, WALL_HEIGHT * 0.5, 0.0), Vector3(1.0, WALL_HEIGHT, half * 2.2))
		_add_box(body, Vector3(0.0, WALL_HEIGHT * 0.5, wall), Vector3(half * 2.2, WALL_HEIGHT, 1.0))


func show_shadows(on: bool) -> void:
	_material.set_shader_parameter(&"shade", 1.0 if on else 0.0)


func _add_box(body: StaticBody3D, center: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = center
	body.add_child(node)
