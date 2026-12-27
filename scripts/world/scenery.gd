class_name Scenery
extends Node3D
## Sun, sky and sea around an arena.

const PANORAMA := "res://assets/textures/skyline.png"
const BACKDROP_RADIUS := 420.0
const BACKDROP_LOW := -5.0
const BACKDROP_HIGH := 40.0
## The sun stands low behind the arena, so contact shadows lean towards +Z.
const SUN := Vector3(12.0, 26.0, -34.0)

const MOST_LAND := 4

var _sea_level: float
var _land: Array[Rect2]
var _water := ShaderMaterial.new()
var _backdrop: MeshInstance3D


## The sea makes foam along the edges of the land.
func _init(sea_level: float, land: Array[Rect2]) -> void:
	_sea_level = sea_level
	_land = land.slice(0, MOST_LAND)


func _ready() -> void:
	_add_light()
	_add_sea()
	_add_backdrop()


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		_backdrop.global_position = Vector3(camera.global_position.x, 0.0, camera.global_position.z)


func _add_sea() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * BACKDROP_RADIUS * 2.0
	_water.shader = preload("res://shaders/sea.gdshader")
	_water.set_shader_parameter(&"panorama", load(PANORAMA))
	var edges := PackedVector4Array()
	for rect in _land:
		edges.append(Vector4(rect.position.x, rect.position.y, rect.end.x, rect.end.y))
	edges.resize(MOST_LAND)
	_water.set_shader_parameter(&"land", edges)
	_water.set_shader_parameter(&"land_count", _land.size())
	plane.material = _water
	Graphics.changed.connect(_apply_graphics)
	_apply_graphics()
	var sea := MeshInstance3D.new()
	sea.mesh = plane
	sea.position.y = _sea_level
	add_child(sea)


func _apply_graphics() -> void:
	_water.set_shader_parameter(&"fine", Graphics.props_detail)


func _add_light() -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.72, 0.48)
	sun.light_energy = 0.62
	sun.add_to_group(&"sun")
	add_child(sun)
	sun.look_at_from_position(SUN, Vector3.ZERO)


func _add_backdrop() -> void:
	var texture: Texture2D = load(PANORAMA)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/backdrop.gdshader")
	material.set_shader_parameter(&"panorama", texture)
	_backdrop = MeshInstance3D.new()
	_backdrop.mesh = _make_backdrop_mesh()
	_backdrop.material_override = material
	_backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_backdrop)


## The panorama is spread evenly over the angles, so the mesh follows a sphere.
func _make_backdrop_mesh() -> ArrayMesh:
	const COLUMNS := 64
	const ROWS := 9
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for row in ROWS + 1:
		var part := float(row) / ROWS
		var height := deg_to_rad(lerpf(BACKDROP_LOW, BACKDROP_HIGH, part))
		for column in COLUMNS + 1:
			var turn := float(column) / COLUMNS
			var angle := (turn - 0.5) * TAU
			points.append(Vector3(sin(angle) * cos(height), sin(height), -cos(angle) * cos(height)) * BACKDROP_RADIUS)
			uvs.append(Vector2(turn, 1.0 - part))
	for row in ROWS:
		for column in COLUMNS:
			var a := row * (COLUMNS + 1) + column
			var b := a + COLUMNS + 1
			indices.append_array([a, b, a + 1, a + 1, b, b + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
