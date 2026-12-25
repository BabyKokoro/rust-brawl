class_name ModelTools
extends RefCounted
## Turns imported models into game meshes with the shared RUST BRAWL materials.

const PAINTED := preload("res://shaders/painted.gdshader")
const GLOW := preload("res://shaders/glow.gdshader")
const OUTLINE := preload("res://shaders/outline.gdshader")

static var _outline: ShaderMaterial
static var _glow: ShaderMaterial
static var _paint_cache: Dictionary = {}


static func build(scene: PackedScene, texture: Texture2D, bumps: Texture2D, outlined: bool) -> Node3D:
	var root := scene.instantiate() as Node3D
	for mesh_node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var glowing := mesh_node.name.begins_with("glow")
		mesh_node.material_override = glow() if glowing else painted(texture, bumps, outlined)
		if glowing:
			mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


## Finds the painted mesh inside an imported model.
static func body_mesh(scene: PackedScene) -> Mesh:
	return _find_mesh(scene, "body")


static func glow_mesh(scene: PackedScene) -> Mesh:
	return _find_mesh(scene, "glow")


static func _find_mesh(scene: PackedScene, prefix: String) -> Mesh:
	var root := scene.instantiate()
	var found: Mesh = null
	for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if node.name.begins_with(prefix):
			found = node.mesh
	root.free()
	return found


static func painted(texture: Texture2D, bumps: Texture2D, outlined: bool) -> ShaderMaterial:
	var key := [texture, bumps, outlined]
	if _paint_cache.has(key):
		return _paint_cache[key]
	var material := ShaderMaterial.new()
	material.shader = PAINTED
	material.set_shader_parameter(&"paint", texture)
	if bumps:
		material.set_shader_parameter(&"bumps", bumps)
		material.set_shader_parameter(&"use_bumps", true)
	if outlined:
		material.set_meta(&"outlined", true)
		material.next_pass = outline() if Graphics.outlines else null
	_paint_cache[key] = material
	return material


static func refresh_outlines() -> void:
	for material: ShaderMaterial in _paint_cache.values():
		if material.has_meta(&"outlined"):
			material.next_pass = outline() if Graphics.outlines else null


static func outline() -> ShaderMaterial:
	if _outline == null:
		_outline = ShaderMaterial.new()
		_outline.shader = OUTLINE
	return _outline


static func glow() -> ShaderMaterial:
	if _glow == null:
		_glow = ShaderMaterial.new()
		_glow.shader = GLOW
	return _glow


static func blob_shadow(size: Vector2) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = blob_mesh(size)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## A soft dark patch that anchors an object to the ground.
static func blob_mesh(size: Vector2) -> Mesh:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.02, 0.0, 0.06, 0.85))
	gradient.set_color(1, Color(0.02, 0.0, 0.06, 0.0))
	gradient.add_point(0.45, Color(0.02, 0.0, 0.06, 0.72))
	return _decal_mesh(gradient, size, BaseMaterial3D.BLEND_MODE_MIX)


static func light_pool_mesh(radius: float) -> Mesh:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 0.72, 0.34, 0.5))
	gradient.set_color(1, Color(1.0, 0.5, 0.2, 0.0))
	return _decal_mesh(gradient, Vector2.ONE * radius * 2.0, BaseMaterial3D.BLEND_MODE_ADD)


static func _decal_mesh(gradient: Gradient, size: Vector2, blend: BaseMaterial3D.BlendMode) -> Mesh:
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = blend
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var plane := PlaneMesh.new()
	plane.size = size
	plane.material = material
	return plane


static func puff_mesh(size: float) -> Mesh:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_BACK
	var sphere := SphereMesh.new()
	sphere.radius = size
	sphere.height = size * 2.0
	sphere.radial_segments = 8
	sphere.rings = 4
	sphere.material = material
	return sphere


static func curve(from: float, to: float) -> Curve:
	var result := Curve.new()
	result.max_value = maxf(from, to)
	result.add_point(Vector2(0.0, from))
	result.add_point(Vector2(1.0, to))
	return result


static func fade_out() -> Gradient:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	return gradient
