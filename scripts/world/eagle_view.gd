class_name EagleView
extends Node3D
## The look of Sky Strike: a mark on the ground and an eagle of light that dives on it.

const VISIBLE_FOR := 0.62  ## Seconds of the dive that can be seen.
const START_HEIGHT := 60.0
const LAND_HEIGHT := 5.4
const LIGHT_HEIGHT := 9.0
const OPEN_TIME := 0.20
const FADE_TIME := 0.55
const LEAN := 0.42  ## How much it flies towards the shooter, so its wings face the shot.

const ORANGE := Color(1.0, 0.25, 0.025)
const AMBER := Color(1.0, 0.47, 0.05)
const EMBER_RED := Color(0.68, 0.075, 0.02)
const SNOW := Color(1.0, 0.90, 0.68)
const CREAM := Color(1.0, 0.86, 0.50)

static var _mesh: ArrayMesh

var _eagle: DivingEagle
var _body := MeshInstance3D.new()
var _mark := MeshInstance3D.new()
var _light := MeshInstance3D.new()
var _feathers := ShaderMaterial.new()
var _paint := ShaderMaterial.new()
var _glow := ShaderMaterial.new()
var _ahead := Vector3.DOWN
var _since: float = 0.0


func _init(eagle: DivingEagle, shooter: Vector3) -> void:
	_eagle = eagle
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var towards := shooter - eagle.global_position
	towards.y = 0.0
	towards = towards.normalized() if towards.length() > 0.5 else Vector3.BACK
	_ahead = (Vector3.DOWN + towards * LEAN).normalized()
	_feathers.shader = preload("res://shaders/eagle.gdshader")
	_body.mesh = shape()
	_body.material_override = _feathers
	_body.basis = Basis.looking_at(_ahead, Vector3.UP)
	_body.visible = false
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * eagle.wind_radius * 2.12
	_paint.shader = preload("res://shaders/strike_mark.gdshader")
	for number: Array in [[&"reach", eagle.wind_radius * 1.06], [&"radius", eagle.radius], [&"wind", eagle.wind_radius]]:
		_paint.set_shader_parameter(number[0], number[1])
	_mark.mesh = plane
	_mark.material_override = _paint
	_mark.position.y = 0.07
	var wall := CylinderMesh.new()
	wall.top_radius = eagle.light_radius
	wall.bottom_radius = eagle.light_radius
	wall.height = LIGHT_HEIGHT
	wall.cap_top = false
	wall.cap_bottom = false
	wall.radial_segments = 32
	wall.rings = 1
	_glow.shader = preload("res://shaders/strike_light.gdshader")
	_light.mesh = wall
	_light.material_override = _glow
	_light.position.y = LIGHT_HEIGHT * 0.5
	for node: MeshInstance3D in [_body, _mark, _light]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


func _ready() -> void:
	global_position = _eagle.global_position


func _process(delta: float) -> void:
	if not is_instance_valid(_eagle):
		queue_free()
		return
	if _eagle.has_landed:
		_since += delta
	var left := maxf(_eagle.time_left, 0.0)
	for look: ShaderMaterial in [_paint, _glow]:
		look.set_shader_parameter(&"part", 1.0 - left / _eagle.delay)
		look.set_shader_parameter(&"gone", clampf(_since / 0.35, 0.0, 1.0))
	_body.visible = left < VISIBLE_FOR and _since < FADE_TIME
	if not _body.visible:
		return
	var dive := left / VISIBLE_FOR
	_body.position = Vector3.UP * LAND_HEIGHT - _ahead * dive * START_HEIGHT + Vector3.UP * _since * 5.0
	_feathers.set_shader_parameter(&"spread", 1.0 - clampf(left / OPEN_TIME, 0.0, 0.88))
	_feathers.set_shader_parameter(&"gone", smoothstep(0.12, FADE_TIME, _since))
	_body.scale = Vector3.ONE * (1.0 + _since * 0.5)


## The eagle itself, built only once.
static func shape() -> ArrayMesh:
	if _mesh == null:
		_mesh = _build()
	return _mesh


## X is to the side, Y is up and -Z is ahead.
static func _build() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_body(tool, [[-2.6, 0.12], [-1.6, 0.62], [-0.2, 0.84], [0.9, 0.74], [1.55, 0.56]], Vector3.ZERO, Vector3.FORWARD, ORANGE)
	_add_body(tool, [[1.3, 0.60], [1.7, 0.55], [2.2, 0.62], [2.65, 0.52], [2.95, 0.26], [3.0, 0.0]], Vector3.ZERO, Vector3.FORWARD, SNOW)
	# A collar of feathers between the head and the body.
	for i in 12:
		var around := TAU * i / 12.0
		var out := Vector3(cos(around), sin(around), 0.0)
		_add_feather(tool, out * 0.50 + Vector3(0.0, 0.0, -1.75), (out * 0.42 + Vector3.BACK).normalized(), 1.25, 0.24, SNOW, 1.0, 0.0)
	_add_body(tool, [[0.0, 0.36], [0.35, 0.30], [0.70, 0.19]], Vector3(0.0, 0.02, -2.7), Vector3(0.0, -0.18, -1.0).normalized(), AMBER)
	_add_body(tool, [[0.0, 0.20], [0.30, 0.13], [0.62, 0.0]], Vector3(0.0, -0.09, -3.34), Vector3(0.0, -0.95, -0.45).normalized(), AMBER)
	for side: float in [-1.0, 1.0]:
		_add_body(tool, [[0.0, 0.17], [0.08, 0.13], [0.10, 0.0]], Vector3(side * 0.44, 0.24, -2.42), Vector3(side, 0.32, -0.35).normalized(), Color(1.0, 0.10, 0.02))
		_add_body(tool, [[0.0, 0.0], [0.10, 0.10], [0.75, 0.07], [0.85, 0.0]], Vector3(side * 0.64, 0.50, -2.05), Vector3(-side * 0.30, -0.12, -1.0).normalized(), EMBER_RED)
		# Three layers of feathers: how many, length, width, color, tip, and height above the wing.
		for layer: Array in [[12, 5.8, 0.42, ORANGE, 0.0, 0.0], [10, 3.8, 0.36, AMBER, 1.0, 0.10], [8, 2.2, 0.30, EMBER_RED, 0.2, 0.20]]:
			for i: int in layer[0]:
				var t := i / float(layer[0] - 1)
				var angle := deg_to_rad(10.0 + 100.0 * t)
				var root := Vector3(side * (0.55 + 2.4 * (1.0 - t)), 0.32 + layer[5] + 0.7 * (1.0 - t), -0.9 + 0.9 * t * 0.5)
				var way := Vector3(side * cos(angle), 0.45 * cos(angle), sin(angle)).normalized()
				_add_feather(tool, root, way, layer[1] * (0.72 + 0.28 * sin(PI * (0.2 + 0.6 * (1.0 - t)))), layer[2], layer[3], layer[4], i * 0.012)
		# The claws reach for the target.
		for toe: float in [-1.0, 0.0, 1.0]:
			_add_body(tool, [[0.0, 0.16], [1.1, 0.12], [1.9, 0.0]], Vector3(side * 0.55 + toe * 0.10, -0.55, -1.2), Vector3(side * 0.10 + toe * 0.16, -0.42, -1.0).normalized(), CREAM)
	for i in 7:
		var angle := (i - 3) * 0.20
		_add_feather(tool, Vector3(0.0, 0.05, 2.0), Vector3(sin(angle) * 1.3, 0.1, 1.0).normalized(), 3.0, 0.34, ORANGE if i % 2 == 0 else EMBER_RED, 0.4, 0.02 * (i % 2))
	return tool.commit()


static func _add_feather(tool: SurfaceTool, root: Vector3, way: Vector3, length: float, width: float, color: Color, tip: float, lift: float) -> void:
	var up := (Vector3.UP - way * way.y).normalized()
	var side := way.cross(up).normalized() * width
	root += up * lift
	var outline: Array[Vector2] = [Vector2(-0.5, 0.0), Vector2(-1.0, 0.30), Vector2(-0.95, 0.75), Vector2(0.0, 1.0), Vector2(0.80, 0.78), Vector2(0.90, 0.30), Vector2(0.5, 0.0)]
	var corner := func(point: Vector2, edge: float) -> void:
		tool.set_color(color)
		tool.set_normal(up)
		tool.set_uv(Vector2(edge, point.y))
		tool.set_uv2(Vector2(tip, 0.0))
		tool.add_vertex(root + side * point.x + way * length * point.y)
	# Two middle points make the edge equally wide on the long sides.
	var low := Vector2(0.0, 0.30)
	var high := Vector2(0.0, 0.74)
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var middle := high if a.y + b.y > 1.04 else low
		corner.call(a, 0.0)
		corner.call(b, 0.0)
		corner.call(middle, 1.0)
		if absf(b.y - a.y) > 0.4:
			corner.call(b if a.y < b.y else a, 0.0)
			corner.call(high, 1.0)
			corner.call(low, 1.0)


## A round part along a line: a list of distance and radius.
static func _add_body(tool: SurfaceTool, outline: Array, from: Vector3, way: Vector3, color: Color) -> void:
	const SIDES := 12
	var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
	var up := side.cross(way)
	for i in outline.size() - 1:
		for s in SIDES:
			var corners: Array[Array] = []
			for step: Array in [[outline[i], s], [outline[i + 1], s], [outline[i + 1], s + 1], [outline[i], s + 1]]:
				var angle: float = TAU * step[1] / SIDES
				var out := side * cos(angle) + up * sin(angle)
				corners.append([from + way * float(step[0][0]) + out * float(step[0][1]), out])
			for index: int in [0, 1, 2, 0, 2, 3]:
				tool.set_color(color)
				tool.set_normal(corners[index][1])
				tool.set_uv(Vector2(1.0, 0.0))
				tool.set_uv2(Vector2(0.0, 1.0))
				tool.add_vertex(corners[index][0])
