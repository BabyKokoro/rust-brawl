class_name Arena
extends Node3D
## Builds an arena from data/maps/*.json. Props of the same kind are drawn together.

const PROPS_FILE := "res://data/props.json"
const BARRIER_SPACING := 2.4
## The sun stands low behind the arena, so contact shadows lean towards +Z.
## Static props are drawn in groups of this size, so the part behind the camera costs nothing.
const DRAW_AREA := 120.0
const SHADOW_LEAN := 0.35
## Presses anything onto the ground along the sunlight.
const SUN_FLATTEN := Transform3D(Vector3(1.0, 0.0, 0.0), Vector3(-12.0 / 26.0, 0.0, 34.0 / 26.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, 0.025, 0.0))

signal prop_toppled(at: Vector3, speed: float)
signal prop_exploded(at: Vector3, radius: float)

var spawns: Array[Transform3D] = []
var loop_path := PackedVector3Array()
var half_size: float = 60.0
var routes: RouteMap
var map: Dictionary = {}
var water: DeepWater  ## Only on maps with open edges.

var _ground: Ground
var _props: Dictionary = {}
var _loose: Array[LooseProps] = []
var _sun_shadows: Array[MultiMeshInstance3D] = []


func load_map(file: String) -> void:
	map = JSON.parse_string(FileAccess.get_file_as_string(file))
	_props = JSON.parse_string(FileAccess.get_file_as_string(PROPS_FILE))
	half_size = map["half_size"]
	for spawn: Array in map["spawns"]:
		var angle := deg_to_rad(spawn[2])
		spawns.append(Transform3D(Basis(Vector3.UP, angle), Vector3(spawn[0], 0.0, spawn[1])))
	for point: Array in map["loop_path"]:
		loop_path.append(Vector3(point[0], 0.0, point[1]))
	routes = RouteMap.new(map, _props)
	Recovery.use_map(routes if has_open_edges() else null, fall_rule("depth", Recovery.LOWEST))
	var placed := {}
	for prop: Array in map["props"]:
		var kind: String = prop[0]
		var at := Transform3D(Basis(Vector3.UP, deg_to_rad(prop[4])), Vector3(prop[1], prop[2], prop[3]))
		if not placed.has(kind):
			placed[kind] = []
		placed[kind].append(at)
	if not has_open_edges():
		_add_edge(placed)
	for kind: String in placed:
		_add_props(kind, placed[kind])
	_ground = Ground.new(map, RouteMap.rects(map, "grounds"), has_open_edges())
	add_child(_ground)
	add_child(Scenery.new(sea_level(), RouteMap.rects(map, "grounds")))
	add_child(Boats.new(map.get("boats", []), sea_level()))
	if has_open_edges():
		water = DeepWater.new(self)
		add_child(water)
	Graphics.changed.connect(_apply_graphics)
	_apply_graphics()


## Cars can fall off such a map.
func has_open_edges() -> bool:
	return map.has("fall")


func sea_level() -> float:
	return map.get("sea_level", -5.0)


func fall_rule(key: String, otherwise: float) -> float:
	return map.get("fall", {}).get(key, otherwise)


func _apply_graphics() -> void:
	_ground.show_shadows(Graphics.shadows)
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
	var glow := ModelTools.glow_mesh(scene)
	var paint := ModelTools.painted(texture, bumps, info["outline"])
	if not info.has("loose"):
		for group: Array in _by_area(places):
			_add_multimesh(body_mesh, paint, group)
			if glow:
				_add_multimesh(glow, ModelTools.glow(), group)
		_add_solid(info, places)
		return
	var drawn: Array[MultiMesh] = [_add_multimesh(body_mesh, paint, places)]
	if glow:
		drawn.append(_add_multimesh(glow, ModelTools.glow(), places))
	var loose := _add_loose(info, places, drawn)
	if info["loose"].has("topple_kmh"):
		_add_lamp_parts(loose, info, body_mesh, drawn[-1], places)
	for i in places.size():
		loose.show_at(i, places[i])


func _by_area(places: Array) -> Array:
	var areas := {}
	for at: Transform3D in places:
		(areas.get_or_add(Vector2i(floori(at.origin.x / DRAW_AREA), floori(at.origin.z / DRAW_AREA)), []) as Array).append(at)
	return areas.values()


## What cars and bullets bump into.
func _add_solid(info: Dictionary, places: Array) -> void:
	if not info.get("flat", false):
		_add_contact_shadows(info, places)
	var body := StaticBody3D.new()
	body.set_meta(&"surface", info["surface"])
	body.set_meta(&"marks", info.get("marks", false))
	add_child(body)
	for at: Transform3D in places:
		if info.has("ramp"):
			_add_ramp_shape(body, at, info["ramp"])
			continue
		for size: Array in info.get("round", []):
			var tube := CylinderShape3D.new()
			tube.radius = size[0]
			tube.height = size[1]
			_add_shape(body, tube, at.translated_local(Vector3.UP * tube.height * 0.5))
		for box: Array in info.get("box", []) + info.get("floor", []):
			var shape := BoxShape3D.new()
			shape.size = Vector3(box[3], box[4], box[5])
			_add_shape(body, shape, at.translated_local(Vector3(box[0], box[1], box[2])))


func _add_shape(body: StaticBody3D, shape: Shape3D, at: Transform3D) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = at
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
	group.exploded.connect(_on_exploded)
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


## The attacker gets the credit for every fuel drum that goes off because of this.
func blast(at: Vector3, radius: float, push: float, attacker: Car = null) -> void:
	for group in _loose:
		group.blast(at, radius, push, attacker)


func _on_exploded(at: Vector3, rules: Dictionary, attacker: Car) -> void:
	Blast.hurt(get_tree(), at, rules["radius"], rules["damage"], attacker)
	prop_exploded.emit(at, rules["radius"])
	blast(at, rules["radius"], rules["push"], attacker)


func _add_contact_shadows(info: Dictionary, places: Array) -> void:
	var shadows := []
	for box: Array in info.get("box", []):
		if box[1] - box[4] * 0.5 > 1.0:
			continue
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
	_add_shape(body, shape, at)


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
