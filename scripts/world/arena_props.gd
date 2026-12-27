class_name ArenaProps
extends Node3D
## Everything that stands on a map: draws it, makes it solid, and lets loose things fly.
## Props of the same kind are drawn together. Their sizes and rules are in data/props.json.

signal toppled(at: Vector3, speed: float)
signal exploded(at: Vector3, radius: float)

## Static props with more triangles than this in total are drawn in four parts, one for every quarter of
## the map, so the part behind the camera costs nothing. Fewer parts are cheaper for all other props.
const SPLIT_ABOVE := 15000
## The sun stands low behind the arena, so contact shadows lean towards +Z.
const SHADOW_LEAN := 0.35

var loose: Array[LooseProps] = []
var _sun_shadows: Array[MultiMeshInstance3D] = []
var _contact_shadows: Array[Transform3D] = []


## Places is a list of Transform3D.
func add(kind: String, places: Array) -> void:
	var info: Dictionary = Rules.read("props")[kind]
	var scene: PackedScene = load("res://assets/models/%s.glb" % kind)
	var texture: Texture2D = load("res://assets/textures/%s.png" % kind)
	var bumps: Texture2D = load("res://assets/textures/%s_normal.png" % kind) if info["normal"] else null
	var body_mesh := ModelTools.body_mesh(scene)
	var glow := ModelTools.glow_mesh(scene)
	var paint := ModelTools.painted(texture, bumps, info["outline"])
	if not info.has("loose"):
		for group: Array in _by_quarter(places) if _triangles(body_mesh) * places.size() > SPLIT_ABOVE else [places]:
			_add_multimesh(body_mesh, paint, group)
			if glow:
				_add_multimesh(glow, ModelTools.glow(), group)
		_add_solid(info, places)
		return
	var drawn: Array[MultiMesh] = [_add_multimesh(body_mesh, paint, places).multimesh]
	if glow:
		drawn.append(_add_multimesh(glow, ModelTools.glow(), places).multimesh)
	var group := _add_loose(info, places, drawn)
	if info["loose"].has("topple_kmh"):
		_add_lamp_parts(group, info, body_mesh, drawn[-1], places)
	for i in places.size():
		group.show_at(i, places[i])


## One soft patch below every static box that stands on the ground. All of them are drawn together.
func add_contact_shadows() -> void:
	if not _contact_shadows.is_empty():
		_add_multimesh(ModelTools.blob_mesh(Vector2.ONE), null, _contact_shadows)


func show_sun_shadows(on: bool) -> void:
	for node in _sun_shadows:
		node.visible = on


## The attacker gets the credit for every fuel drum that goes off because of this.
func blast(at: Vector3, radius: float, push: float, attacker: Car = null) -> void:
	for group in loose:
		group.blast(at, radius, push, attacker)


## A new match starts with everything in its place.
func restore() -> void:
	for group in loose:
		group.restore()


func _by_quarter(places: Array) -> Array:
	var quarters := {}
	for at: Transform3D in places:
		(quarters.get_or_add([at.origin.x < 0.0, at.origin.z < 0.0], []) as Array).append(at)
	return quarters.values()


static func _triangles(mesh: Mesh) -> int:
	return (mesh as ArrayMesh).surface_get_array_index_len(0) / 3


## What cars and bullets bump into.
func _add_solid(info: Dictionary, places: Array) -> void:
	if not info.get("flat", false):
		_find_contact_shadows(info, places)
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
	group.draw_shadows_with(_add_multimesh(ModelTools.blob_mesh(Vector2.ONE), null, hidden).multimesh)
	group.exploded.connect(_on_exploded)
	add_child(group)
	loose.append(group)
	return group


## Lamps can fall, so their light and their sun shadow are drawn apart from the ground picture.
func _add_lamp_parts(group: LooseProps, info: Dictionary, mesh: Mesh, glow: MultiMesh, places: Array) -> void:
	group.draw_lights_with(glow, _add_light_pools(info["light_pool"], places))
	var shadow := _add_multimesh(mesh, ModelTools.flat_shadow(), places)
	_sun_shadows.append(shadow)
	group.draw_sun_shadows_with(shadow.multimesh)
	group.toppled.connect(toppled.emit)


func _on_exploded(at: Vector3, rules: Dictionary, attacker: Car) -> void:
	Blast.hurt(get_tree(), at, rules["radius"], rules["damage"], attacker)
	exploded.emit(at, rules["radius"])
	blast(at, rules["radius"], rules["push"], attacker)


func _find_contact_shadows(info: Dictionary, places: Array) -> void:
	for box: Array in info.get("box", []):
		if box[1] - box[4] * 0.5 > 1.0:
			continue
		for at: Transform3D in places:
			if at.origin.y > 0.1:
				continue
			var size := Vector3(box[3] * 1.35 + 0.5, 1.0, box[5] * 1.35 + 0.5)
			var spot := at * Transform3D(Basis.IDENTITY.scaled(size), Vector3(box[0], 0.0, box[2]))
			spot.origin += Vector3(0.0, 0.02, minf(box[4], 1.6) * SHADOW_LEAN)
			_contact_shadows.append(spot)


## Warm light on the ground under each lamp. Painted, so it costs almost nothing.
func _add_light_pools(pool: Array, places: Array) -> MultiMesh:
	var spots := []
	for at: Transform3D in places:
		spots.append(at * Transform3D(Basis.IDENTITY, Vector3(pool[0], 0.03, pool[1])))
	return _add_multimesh(ModelTools.light_pool_mesh(pool[2]), null, spots).multimesh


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


func _add_multimesh(mesh: Mesh, material: Material, places: Array) -> MultiMeshInstance3D:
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
	return node
