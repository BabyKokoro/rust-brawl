class_name RailBeam
extends MeshInstance3D
## One shot of the Railgun. The line stays in the air for a moment.

const LIFE := 0.42

static var _strip: QuadMesh

var _age: float = 0.0
var _look := ShaderMaterial.new()


func _init(from: Vector3, to: Vector3) -> void:
	if _strip == null:
		_strip = QuadMesh.new()
		_strip.subdivide_depth = 12
	mesh = _strip
	_look.shader = preload("res://shaders/rail_beam.gdshader")
	_look.set_shader_parameter(&"from", from)
	_look.set_shader_parameter(&"to", to)
	material_override = _look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	custom_aabb = AABB(from, Vector3.ZERO).expand(to).grow(1.0)


func _process(delta: float) -> void:
	_age += delta / LIFE
	_look.set_shader_parameter(&"age", minf(_age, 1.0))
	if _age >= 1.0:
		queue_free()
