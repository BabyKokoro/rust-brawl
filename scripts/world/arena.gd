class_name Arena
extends Node3D
## Builds an arena from data/maps/*.json. The things that stand on it are in ArenaProps.

const BARRIER_SPACING := 2.4

var spawns: Array[Transform3D] = []
var loop_path := PackedVector3Array()
var half_size: float = 60.0
var routes: RouteMap
var map: Dictionary = {}
var props := ArenaProps.new()
var water: DeepWater  ## Only on maps with open edges.

var _ground: Ground


func load_map(file: String) -> void:
	map = JSON.parse_string(FileAccess.get_file_as_string(file))
	half_size = map["half_size"]
	for spawn: Array in map["spawns"]:
		var angle := deg_to_rad(spawn[2])
		spawns.append(Transform3D(Basis(Vector3.UP, angle), Vector3(spawn[0], 0.0, spawn[1])))
	for point: Array in map["loop_path"]:
		loop_path.append(Vector3(point[0], 0.0, point[1]))
	routes = RouteMap.new(map, Rules.read("props"))
	Recovery.use_map(routes if has_open_edges() else null, fall_rule("depth", Recovery.LOWEST))
	var placed := {}
	for prop: Array in map["props"]:
		var kind: String = prop[0]
		var at := Transform3D(Basis(Vector3.UP, deg_to_rad(prop[4])), Vector3(prop[1], prop[2], prop[3]))
		(placed.get_or_add(kind, []) as Array).append(at)
	if not has_open_edges():
		_add_edge(placed)
	add_child(props)
	for kind: String in placed:
		props.add(kind, placed[kind])
	props.add_contact_shadows()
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
	props.show_sun_shadows(Graphics.shadows)


func _add_edge(placed: Dictionary) -> void:
	var list: Array = placed.get_or_add("barrier", [])
	var count := int(half_size * 2.0 / BARRIER_SPACING)
	for i in count:
		var along := -half_size + BARRIER_SPACING * (i + 0.5)
		for side: float in [-1.0, 1.0]:
			list.append(Transform3D(Basis.IDENTITY, Vector3(along, 0.0, side * (half_size - 0.6))))
			list.append(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(side * (half_size - 0.6), 0.0, along)))
