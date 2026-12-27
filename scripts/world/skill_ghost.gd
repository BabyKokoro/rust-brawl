class_name SkillGhost
extends Node3D
## Shows the driver where a special move would land while its button is held: the area on the ground
## and the move itself as a hologram. Nobody else sees it. It never changes gameplay.

const SMOOTH := 26.0
const AREA := Color("ff4f9a")
const FULL_REACH := Color("ffd23a")
const LIGHT := Color(0.15, 0.9, 1.0)
const ACID := Color(0.52, 1.0, 0.16)
const EAGLE_HEIGHT := 5.4
const CURB := 0.45
const CLEAR_UNTIL := 30.0  ## Metres. Farther away the ring grows higher and the shape brighter.
const DASHES := 15
const PUFFS := 13

var car: Car  ## Nobody behind the loading screen.
var _is_eagle: bool
var _radius: float
var _curb := StandardMaterial3D.new()
var _floor := StandardMaterial3D.new()
var _shape := MeshInstance3D.new()
var _ring: MeshInstance3D
var _look := ShaderMaterial.new()
var _path: MultiMeshInstance3D
var _is_new: bool = true


func _init(id: String, owner_car: Car = null) -> void:
	car = owner_car
	_is_eagle = id == "sky_strike"
	var rules: Dictionary = Rules.read("abilities")[id]
	_radius = rules["radius"] if _is_eagle else rules["cloud_radius"]
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = 10  # After the camera.
	visible = false
	_add_area()
	var look := _look
	look.shader = preload("res://shaders/hologram.gdshader")
	look.set_shader_parameter(&"tint", LIGHT if _is_eagle else ACID)
	look.set_shader_parameter(&"wings", 1.0 if _is_eagle else 0.0)
	_shape.mesh = EagleView.shape() if _is_eagle else _make_cloud(_radius)
	_shape.material_override = look
	_add(_shape)
	if not _is_eagle:
		_add_path()


func _add(node: GeometryInstance3D) -> void:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _add_area() -> void:
	for paint: StandardMaterial3D in [_curb, _floor]:
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	# The venom shuts weapons down only in the middle of its cloud.
	var parts := [[CURB, _curb, _radius], [0.02, _floor, _radius]]
	if not _is_eagle:
		parts.append([0.05, _floor, float(Rules.read("abilities")["venom_sting"]["splash_radius"])])
	for part: Array in parts:
		var ring := CylinderMesh.new()
		ring.top_radius = part[2]
		ring.bottom_radius = part[2]
		ring.height = part[0]
		ring.cap_top = part[1] == _floor
		ring.cap_bottom = false
		ring.radial_segments = 48
		ring.rings = 1
		var node := MeshInstance3D.new()
		node.mesh = ring
		node.material_override = part[1]
		node.position.y = 0.06 + float(part[0]) * 0.5
		_add(node)
		if part[1] == _curb:
			_ring = node


## Drops of venom on a low curve from the tail to the spot.
func _add_path() -> void:
	var drop := BoxMesh.new()
	drop.size = Vector3(0.13, 0.13, 0.55)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = ACID
	drop.material = paint
	_path = MultiMeshInstance3D.new()
	_path.multimesh = MultiMesh.new()
	_path.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_path.multimesh.mesh = drop
	_path.multimesh.instance_count = DASHES
	_path.top_level = true
	_path.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	_add(_path)


func _process(delta: float) -> void:
	if not is_instance_valid(car):
		queue_free()
		return
	var shows := car.input.is_aiming_skill and car.health.alive
	if not shows:
		visible = false
		_is_new = true
		return
	var spot := (car.ability as AimedAbility).find_spot(car.input.skill_point)
	show_at(spot, 1.0 if _is_new else 1.0 - exp(-SMOOTH * delta))
	_is_new = false


func show_at(spot: AimedAbility.Spot, part: float) -> void:
	visible = true
	global_position = global_position.lerp(spot.at, part)
	var color := FULL_REACH if spot.is_far else AREA
	_curb.albedo_color = Color(color, 0.75)
	_floor.albedo_color = Color(color, 0.17)
	var home := car.get_global_transform_interpolated() if car else Transform3D(Basis.IDENTITY, spot.at + Vector3.BACK * 6.0)
	var from := home * VenomSting.TAIL_TIP
	var growth := clampf(home.origin.distance_to(global_position) / CLEAR_UNTIL, 1.0, 3.0)
	_ring.scale.y = growth
	_ring.position.y = 0.06 + CURB * growth * 0.5
	_look.set_shader_parameter(&"strength", 0.95 + growth * 0.4 if _is_eagle else 0.42)
	if _is_eagle:
		var towards := home.origin - global_position
		towards.y = 0.0
		_shape.position = Vector3.UP * EAGLE_HEIGHT
		_shape.basis = Basis.looking_at((Vector3.DOWN + towards.normalized() * EagleView.LEAN).normalized(), Vector3.UP)
		return
	var high := from.distance_to(global_position) * 0.07
	for i in DASHES:
		var t := (i + 0.5) / DASHES
		var at := from.lerp(global_position, t) + Vector3.UP * sin(t * PI) * high
		var next := from.lerp(global_position, t + 0.02) + Vector3.UP * sin((t + 0.02) * PI) * high
		_path.multimesh.set_instance_transform(i, Transform3D(Basis.looking_at(next - at, Vector3.RIGHT if absf((next - at).normalized().y) > 0.98 else Vector3.UP), at))


## A low heap of round puffs, as wide as the real cloud.
static func _make_cloud(radius: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in PUFFS:
		var ball := SphereMesh.new()
		ball.radius = lerpf(1.75, 1.15, i / float(PUFFS))
		ball.height = ball.radius * 1.8
		ball.radial_segments = 14
		ball.rings = 7
		var far := sqrt(i / float(PUFFS)) * (radius - 0.9)
		var at := Vector3(cos(i * 2.4) * far, 0.75 + 0.55 * absf(sin(i * 1.7)), sin(i * 2.4) * far)
		tool.append_from(ball, 0, Transform3D(Basis.IDENTITY, at))
	return tool.commit()
