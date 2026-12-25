class_name BrassSwirl
extends Node3D
## The whirlwind of Bullet Storm: solid cartridges, their trails and dusty air.
## Everything moves on the graphics card. This node only follows the car.

const FULL := 60  ## Cartridges that still have their bullet.
const EMPTY := 44
const WIND := 22
const AFTER := 1.8  ## Seconds until the last cartridge on the ground is gone.
const SEGMENTS := 14
## Outline of a cartridge from the base to the tip: radius, height, part.
const CASE := [
	[0.0, 0.0, "steel"], [0.022, 0.0, "steel"], [0.022, 0.004, "brass"], [0.056, 0.004, "brass"], [0.056, 0.018, "brass"],
	[0.046, 0.024, "groove"], [0.046, 0.036, "groove"], [0.054, 0.044, "brass"], [0.050, 0.235, "brass"], [0.034, 0.275, "brass"], [0.034, 0.315, "brass"]]
const TIP := [[0.031, 0.317, "copper"], [0.031, 0.345, "copper"], [0.024, 0.385, "copper"], [0.012, 0.415, "copper"], [0.0, 0.425, "copper"]]
const MOUTH := [[0.029, 0.313, "groove"], [0.028, 0.25, "dark"], [0.0, 0.245, "dark"]]
const PARTS := {
	"brass": Color(0.0, 0.0, 1.0), "copper": Color(1.0, 0.0, 1.0), "steel": Color(0.0, 1.0, 0.9),
	"groove": Color(0.0, 0.0, 0.45), "dark": Color(0.0, 1.0, 0.16)}

static var _full_mesh: ArrayMesh
static var _empty_mesh: ArrayMesh
static var _trail_mesh: ArrayMesh
static var _funnel_mesh: ArrayMesh

var _age: float = 0.0
var _stopped_at: float = INF
var _drift := Vector3.ZERO
var _materials: Array[ShaderMaterial] = []


func _init() -> void:
	if _full_mesh == null:
		_full_mesh = _lathe(CASE + TIP)
		_empty_mesh = _lathe(CASE + MOUTH)
		_trail_mesh = _ribbon(8)
		_funnel_mesh = _funnel()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	var seeds: Array[Color] = []
	for i in FULL + EMPTY:
		# Spread evenly first and then shaken, so there are no holes and no pattern.
		seeds.append(Color(fmod(i * 0.7549 + randf() * 0.04, 1.0), fmod(i * 0.5698 + randf() * 0.06, 1.0), randf(), randf()))
	var brass := _material(preload("res://shaders/brass.gdshader"))
	_add(_full_mesh, brass, seeds.slice(0, FULL), Color.WHITE)
	_add(_empty_mesh, brass, seeds.slice(FULL), Color.WHITE)
	var streaks := _material(preload("res://shaders/whirl_trail.gdshader"))
	_add(_trail_mesh, streaks, seeds, Color(1.0, 0.72, 0.34, 0.42))
	var wind: Array[Color] = []
	for i in WIND:
		wind.append(Color(randf(), randf(), randf_range(0.2, 1.0), randf()))
	var lines := _material(preload("res://shaders/whirl_trail.gdshader"))
	lines.set_shader_parameter(&"seconds", 0.20)
	lines.set_shader_parameter(&"width", 0.035)
	_add(_trail_mesh, lines, wind, Color(1.0, 0.86, 0.80, 0.34))
	var air := MeshInstance3D.new()
	air.mesh = _funnel_mesh
	air.material_override = _material(preload("res://shaders/funnel.gdshader"))
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(air)


func follow(at: Vector3, speed: Vector3) -> void:
	if _stopped_at == INF:
		global_position = at
		_drift = speed


## The cartridges fly on for a moment and fall to the ground.
func stop() -> void:
	if _stopped_at < INF:
		return
	_stopped_at = _age
	for material in _materials:
		material.set_shader_parameter(&"stopped_at", _stopped_at)


func _process(delta: float) -> void:
	_age += delta
	if _stopped_at < INF:
		_drift *= exp(-2.2 * delta)
		global_position += Vector3(_drift.x, 0.0, _drift.z) * delta
		if _age > _stopped_at + AFTER:
			queue_free()
	for material in _materials:
		material.set_shader_parameter(&"age", _age)


func _material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	_materials.append(material)
	return material


func _add(mesh: Mesh, material: ShaderMaterial, seeds: Array[Color], color: Color) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.use_colors = true
	multi.mesh = mesh
	multi.instance_count = seeds.size()
	for i in seeds.size():
		multi.set_instance_transform(i, Transform3D.IDENTITY)
		multi.set_instance_custom_data(i, seeds[i])
		multi.set_instance_color(i, color)
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = material
	node.custom_aabb = AABB(Vector3(-14.0, -1.0, -14.0), Vector3(28.0, 8.0, 28.0))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Turns an outline around the upright axis. The middle of the cartridge ends up at zero.
static func _lathe(outline: Array) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in outline.size() - 1:
		var low: Array = outline[i]
		var high: Array = outline[i + 1]
		var slope := Vector2(high[1] - low[1], low[0] - high[0]).normalized()
		for s in SEGMENTS:
			var corners := []
			for step: Array in [[low, s], [high, s], [high, s + 1], [low, s + 1]]:
				var angle: float = TAU * step[1] / SEGMENTS
				var out := Vector3(cos(angle), 0.0, sin(angle))
				corners.append([out * float(step[0][0]) + Vector3.UP * (float(step[0][1]) - 0.2), out * slope.x + Vector3.UP * slope.y])
			for index: int in [0, 1, 2, 0, 2, 3]:
				tool.set_color(PARTS[low[2]])
				tool.set_normal(corners[index][1])
				tool.add_vertex(corners[index][0])
	return tool.commit()


static func _ribbon(steps: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in steps:
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			tool.set_uv(Vector2((i + corner.x) / steps, corner.y))
			tool.add_vertex(Vector3(corner.x, corner.y, 0.0))
	return tool.commit()


static func _funnel() -> ArrayMesh:
	const ROWS := 8
	const COLUMNS := 32
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in ROWS:
		for column in COLUMNS:
			for corner: Vector2 in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)]:
				var part := Vector2((column + corner.x) / COLUMNS, (row + corner.y) / ROWS)
				var angle := part.x * TAU
				var height := part.y * 3.7
				var out := Vector3(cos(angle), 0.0, sin(angle))
				tool.set_uv(part)
				tool.set_normal((out - Vector3.UP * 0.4).normalized())
				tool.add_vertex(out * (1.75 + height * 0.45) + Vector3.UP * (0.05 + height))
	return tool.commit()
