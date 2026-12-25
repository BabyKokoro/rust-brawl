class_name TurboFlame
extends MeshInstance3D
## The turbo flame of one exhaust pipe. It shoots out of the opening in the direction of the pipe.

const SPARK_TIME := 0.09  ## Seconds until the flame is at full length.
const FADE_TIME := 0.16
const LENGTH_PER_RADIUS := 13.0

static var _mesh: ArrayMesh

var burning: bool = false
var _power: float = 0.0
var _material := ShaderMaterial.new()


func _init(at: Vector3, aim: Vector3, radius: float) -> void:
	if _mesh == null:
		_mesh = _make_mesh()
	mesh = _mesh
	_material.shader = preload("res://shaders/turbo_flame.gdshader")
	_material.set_shader_parameter(&"radius", radius)
	_material.set_shader_parameter(&"length_m", radius * LENGTH_PER_RADIUS)
	_material.set_shader_parameter(&"seed", randf())
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-0.5, -0.5, 0.0), Vector3(1.0, 1.0, 2.5))
	# The mesh grows along +Z.
	transform = Transform3D(Basis.looking_at(-aim), at)
	visible = false


func _process(delta: float) -> void:
	_power = move_toward(_power, 1.0 if burning else 0.0, delta / (SPARK_TIME if burning else FADE_TIME))
	visible = _power > 0.0
	if visible:
		_material.set_shader_parameter(&"power", _power)


## Three shells, from the outside to the core, so the core is drawn last.
static func _make_mesh() -> ArrayMesh:
	const RINGS := 9
	const SIDES := 14
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for shell in 3:
		tool.set_color(Color(shell * 0.5, 0.0, 0.0))
		for ring in RINGS:
			for side in SIDES:
				for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var along := float(ring + corner.y) / RINGS
					var angle := TAU * (side + corner.x) / SIDES
					var wide := sqrt(maxf(1.0 - along * along, 0.0))
					tool.add_vertex(Vector3(cos(angle) * wide, sin(angle) * wide, along))
	return tool.commit()
