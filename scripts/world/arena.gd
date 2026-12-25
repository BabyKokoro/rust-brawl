class_name Arena
extends Node3D
## Builds an arena from data/maps/*.json. Props of the same kind are drawn together.

const PROPS_FILE := "res://data/props.json"
const WALL_HEIGHT := 14.0
const BACKDROP_RADIUS := 420.0
const BACKDROP_LOW := -5.0
const BACKDROP_HIGH := 40.0
const BARRIER_SPACING := 2.4
## The sun stands low behind the arena, so contact shadows lean towards +Z.
const SHADOW_LEAN := 0.35
const SUN := Vector3(12.0, 26.0, -34.0)
## Presses anything onto the ground along the sunlight.
const SUN_FLATTEN := Transform3D(Vector3(1.0, 0.0, 0.0), Vector3(-12.0 / 26.0, 0.0, 34.0 / 26.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, 0.025, 0.0))

signal prop_toppled(at: Vector3, speed: float)

var spawns: Array[Transform3D] = []
var loop_path := PackedVector3Array()
var half_size: float = 60.0
var routes: RouteMap

var _ground: ShaderMaterial
var _backdrop: MeshInstance3D
var _props: Dictionary = {}
var _loose: Array[LooseProps] = []
var _sun_shadows: Array[MultiMeshInstance3D] = []


func load_map(file: String) -> void:
	var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
	_props = JSON.parse_string(FileAccess.get_file_as_string(PROPS_FILE))
	half_size = map["half_size"]
	for spawn: Array in map["spawns"]:
		var angle := deg_to_rad(spawn[2])
		spawns.append(Transform3D(Basis(Vector3.UP, angle), Vector3(spawn[0], 0.4, spawn[1])))
	for point: Array in map["loop_path"]:
		loop_path.append(Vector3(point[0], 0.0, point[1]))
	routes = RouteMap.new(map, _props)
	var placed := {}
	for prop: Array in map["props"]:
		var kind: String = prop[0]
		var at := Transform3D(Basis(Vector3.UP, deg_to_rad(prop[4])), Vector3(prop[1], prop[2], prop[3]))
		if not placed.has(kind):
			placed[kind] = []
		placed[kind].append(at)
	_add_edge(placed)
	for kind: String in placed:
		_add_props(kind, placed[kind])
	_add_ground(load("res://assets/textures/%s_shadow.png" % map["id"]))
	_add_light()
	_add_backdrop()
	Graphics.changed.connect(_apply_graphics)
	_apply_graphics()


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		_backdrop.global_position = Vector3(camera.global_position.x, 0.0, camera.global_position.z)


func _apply_graphics() -> void:
	_ground.set_shader_parameter(&"shade", 1.0 if Graphics.shadows else 0.0)
	for node in _sun_shadows:
		node.visible = Graphics.shadows


func _add_edge(placed: Dictionary) -> void:
	var list: Array = placed.get_or_add("barrier", [])
	var count := int(half_size * 2.0 / BARRIER_SPACING)
	for i in count:
		var along := -half_size + BARRIER_SPACING * (i + 0.5)
		for side: float in [-1.0, 1.0]:
			list.append(Transform3D(Basis.IDENTITY, Vector3(along, 0.0, side * (half_size - 0.6))))
			list.append(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(side * (half_size - 0.6), 0.0, along)))


func _add_props(kind: String, places: Array) -> void:
	var info: Dictionary = _props[kind]
	var scene: PackedScene = load("res://assets/models/%s.glb" % kind)
	var texture: Texture2D = load("res://assets/textures/%s.png" % kind)
	var bumps: Texture2D = load("res://assets/textures/%s_normal.png" % kind) if info["normal"] else null
	var body_mesh := ModelTools.body_mesh(scene)
	var drawn: Array[MultiMesh] = [_add_multimesh(body_mesh, ModelTools.painted(texture, bumps, info["outline"]), places)]
	var glow := ModelTools.glow_mesh(scene)
	if glow:
		drawn.append(_add_multimesh(glow, ModelTools.glow(), places))
	if info.has("loose"):
		var group := _add_loose(info, places, drawn)
		if info["loose"].has("topple_kmh"):
			_add_lamp_parts(group, info, body_mesh, drawn[-1], places)
		for i in places.size():
			group.show_at(i, places[i])
		return

	_add_contact_shadows(info, places)
	var body := StaticBody3D.new()
	body.set_meta(&"surface", info["surface"])
	add_child(body)
	for at: Transform3D in places:
		if info.has("ramp"):
			_add_ramp_shape(body, at, info["ramp"])
			continue
		for box: Array in info["box"]:
			var shape := BoxShape3D.new()
			shape.size = Vector3(box[3], box[4], box[5])
			var node := CollisionShape3D.new()
			node.shape = shape
			node.transform = at * Transform3D(Basis.IDENTITY, Vector3(box[0], box[1], box[2]))
			body.add_child(node)


## Light props that cars can knock over.
func _add_loose(info: Dictionary, places: Array, drawn: Array[MultiMesh]) -> LooseProps:
	var group := LooseProps.new(info, places)
	for multi in drawn:
		group.draw_with(multi)
	var hidden := []
	hidden.resize(places.size())
	hidden.fill(Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
	group.draw_shadows_with(_add_multimesh(ModelTools.blob_mesh(Vector2.ONE), null, hidden))
	add_child(group)
	_loose.append(group)
	return group


## Lamps can fall, so their light and their sun shadow are drawn apart from the ground picture.
func _add_lamp_parts(group: LooseProps, info: Dictionary, mesh: Mesh, glow: MultiMesh, places: Array) -> void:
	group.draw_lights_with(glow, _add_light_pools(info["light_pool"], places))
	var shadow := _add_multimesh(mesh, ModelTools.flat_shadow(), places)
	_sun_shadows.append(get_child(-1) as MultiMeshInstance3D)
	group.draw_sun_shadows_with(shadow)
	group.toppled.connect(prop_toppled.emit)


func blast(at: Vector3, radius: float, push: float) -> void:
	for group in _loose:
		group.blast(at, radius, push)


func _add_contact_shadows(info: Dictionary, places: Array) -> void:
	var shadows := []
	for box: Array in info.get("box", []):
		for at: Transform3D in places:
			if at.origin.y > 0.1:
				continue
			var size := Vector3(box[3] * 1.35 + 0.5, 1.0, box[5] * 1.35 + 0.5)
			var spot := at * Transform3D(Basis.IDENTITY.scaled(size), Vector3(box[0], 0.0, box[2]))
			spot.origin += Vector3(0.0, 0.02, minf(box[4], 1.6) * SHADOW_LEAN)
			shadows.append(spot)
	if not shadows.is_empty():
		_add_multimesh(ModelTools.blob_mesh(Vector2.ONE), null, shadows)


## Warm light on the ground under each lamp. Painted, so it costs almost nothing.
func _add_light_pools(pool: Array, places: Array) -> MultiMesh:
	var spots := []
	for at: Transform3D in places:
		spots.append(at * Transform3D(Basis.IDENTITY, Vector3(pool[0], 0.03, pool[1])))
	return _add_multimesh(ModelTools.light_pool_mesh(pool[2]), null, spots)


func _add_ramp_shape(body: StaticBody3D, at: Transform3D, size: Array) -> void:
	var length: float = size[0]
	var half: float = size[1] * 0.5
	var height: float = size[2]
	var shape := ConvexPolygonShape3D.new()
	# The low edge is at the origin and the ramp rises towards +Z.
	shape.points = PackedVector3Array([
		Vector3(-half, 0.0, 0.0), Vector3(half, 0.0, 0.0),
		Vector3(-half, 0.0, length), Vector3(half, 0.0, length),
		Vector3(-half, height, length), Vector3(half, height, length),
	])
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = at
	body.add_child(node)


func _add_multimesh(mesh: Mesh, material: Material, places: Array) -> MultiMesh:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = places.size()
	for i in places.size():
		multi.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	# Moving props are already drawn at their smoothed position.
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.material_override = material
	if material == null:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return multi


## The shadows are painted by tools/maps/bake_shadows.py.
func _add_ground(shadow: Texture2D) -> void:
	_ground = ShaderMaterial.new()
	var material := _ground
	material.set_shader_parameter(&"shadow", shadow)
	material.set_shader_parameter(&"half_size", half_size)
	material.shader = preload("res://shaders/ground.gdshader")
	material.set_shader_parameter(&"paint", load("res://assets/textures/ground.png"))
	material.set_shader_parameter(&"wetness", load("res://assets/textures/ground_roughness.png"))
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * half_size * 2.0
	plane.material = material
	var node := MeshInstance3D.new()
	node.mesh = plane
	add_child(node)

	var sea_plane := PlaneMesh.new()
	sea_plane.size = Vector2.ONE * BACKDROP_RADIUS * 2.0
	sea_plane.material = ShaderMaterial.new()
	(sea_plane.material as ShaderMaterial).shader = preload("res://shaders/sea.gdshader")
	var sea := MeshInstance3D.new()
	sea.mesh = sea_plane
	sea.position.y = -5.0
	add_child(sea)

	var body := StaticBody3D.new()
	add_child(body)
	body.set_meta(&"surface", "concrete")
	_add_box(body, Vector3(0.0, -1.0, 0.0), Vector3(half_size * 2.0, 2.0, half_size * 2.0))
	for side: float in [-1.0, 1.0]:
		var wall := side * (half_size + 0.6)
		_add_box(body, Vector3(wall, WALL_HEIGHT * 0.5, 0.0), Vector3(1.0, WALL_HEIGHT, half_size * 2.2))
		_add_box(body, Vector3(0.0, WALL_HEIGHT * 0.5, wall), Vector3(half_size * 2.2, WALL_HEIGHT, 1.0))


func _add_box(body: StaticBody3D, center: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = center
	body.add_child(node)


func _add_light() -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.72, 0.48)
	sun.light_energy = 0.62
	add_child(sun)
	sun.look_at_from_position(SUN, Vector3.ZERO)


func _add_backdrop() -> void:
	var texture: Texture2D = load("res://assets/textures/skyline.png")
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
