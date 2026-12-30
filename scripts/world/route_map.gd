class_name RouteMap
extends RefCounted
## Knows where the solid things of an arena stand and finds a way around them.
## It holds nothing a player cannot see: walls and props, but no cars and no items.

const CELL := 1.0
const COMFORT_COST := 2.5
const SHORE_COMFORT := 6.0  ## Metres.
const LONGEST_JUMP := 18.0  ## Metres from the end of a ramp to something in the air.
const LONGEST_RUN := 20.0
const SHORTEST_RUN := 12.0

## A ramp that leads to something in the air.
class Jump:
	var start: Vector3  ## Where the run-up begins.
	var foot: Vector3
	var lip: Vector3
	var way: Vector3  ## The direction of the jump, level.

var _grid := AStarGrid2D.new()
var _half: float
var _count: int
var _ramps: Array[Jump] = []
var _jumps: Dictionary = {}  ## Place to the ramps that lead there.
var _floor: Array[Rect2] = []  ## Everywhere a car can stand: the ground and the crossings.


func _init(map: Dictionary, kinds: Dictionary) -> void:
	var rules := Rules.read("driving")
	_half = map["half_size"]
	_count = int(_half * 2.0 / CELL)
	_grid.region = Rect2i(0, 0, _count, _count)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	var margin: float = rules["route_margin"]
	var comfort: float = rules["route_comfort"]
	_grid.fill_solid_region(_grid.region, true)
	for piece in rects(map, "grounds"):
		_grid.fill_solid_region(_cells(piece.grow(-floorf(margin + 1.0))), false)
		if map.has("grounds"):
			# Better not along the water.
			_grid.fill_weight_scale_region(_cells(piece), COMFORT_COST)
			_grid.fill_weight_scale_region(_cells(piece.grow(-SHORE_COMFORT)), 1.0)
		_floor.append(piece)
	for prop: Array in map["props"]:
		var info: Dictionary = kinds[prop[0]]
		if prop[2] > 0.1 or (info.has("loose") and not info["loose"].has("topple_kmh")):
			continue
		var at := Transform3D(Basis(Vector3.UP, deg_to_rad(prop[4])), Vector3(prop[1], 0.0, prop[3]))
		if info.has("round"):
			var radius: float = info["round"][0][0]  # The widest part comes first.
			_mark(at, Vector3.ZERO, Vector2.ZERO, radius + margin, radius + comfort)
		if info.has("ramp"):
			var ramp: Array = info["ramp"]
			_add_ramp(at, ramp[0])
			_mark(at, Vector3(0.0, 0.0, ramp[0] * 0.5), Vector2(ramp[1], ramp[0]) * 0.5, margin, comfort)
		for box: Array in info.get("box", []):
			if box[1] - box[4] * 0.5 < 3.0:  # Higher parts, such as a lintel, are no obstacle.
				_mark(at, Vector3(box[0], 0.0, box[2]), Vector2(box[3], box[5]) * 0.5, margin, comfort)
	# Dead ends where a car can hardly turn.
	if map.has("avoid"):
		for corner in rects(map, "avoid"):
			_grid.fill_solid_region(_cells(corner), true)
	# Bridges, and the crane deck with its ramps.
	for passage in rects(map, "passes"):
		_grid.fill_solid_region(_cells(passage), false)
		_grid.fill_weight_scale_region(_cells(passage), 1.0)
		_floor.append(passage.grow(margin))


## The low edge of a ramp is at its origin, and it rises towards +Z.
func _add_ramp(at: Transform3D, length: float) -> void:
	var ramp := Jump.new()
	ramp.foot = at.origin
	ramp.way = at.basis.z
	ramp.lip = at.origin + ramp.way * length
	_ramps.append(ramp)


## All ramps with a free run-up that end right before a place and point at it.
func jumps_to(at: Vector3) -> Array:
	if not _jumps.has(at):
		_jumps[at] = _ramps.filter(func(ramp: Jump) -> bool: return _leads_to(ramp, at))
	return _jumps[at]


func _leads_to(ramp: Jump, at: Vector3) -> bool:
	var offset := Vector3(at.x, 0.0, at.z) - ramp.lip
	var ahead := offset.dot(ramp.way)
	if ahead < 0.0 or ahead > LONGEST_JUMP or (offset - ramp.way * ahead).length() > 1.0:
		return false
	# The cells right before the ramp are marked as solid, because they are close to it.
	var run := 4.0
	while run < LONGEST_RUN and is_free(ramp.foot - ramp.way * (run + 1.0)) and not is_void(ramp.foot - ramp.way * (run + 1.0)):
		run += 1.0
	ramp.start = ramp.foot - ramp.way * run
	return run >= SHORTEST_RUN


## Lists of [x from, z from, x to, z to] in a map file. Without "grounds" the whole square is ground.
static func rects(map: Dictionary, key: String) -> Array[Rect2]:
	var half: float = map["half_size"]
	var result: Array[Rect2] = []
	for edge: Array in map.get(key, [[-half, -half, half, half]] if key == "grounds" else []):
		result.append(Rect2(edge[0], edge[1], edge[2] - edge[0], edge[3] - edge[1]))
	return result


func _cells(area: Rect2) -> Rect2i:
	return Rect2i(Vector2i(area.position + Vector2.ONE * _half), Vector2i(area.size))


## True where there is only water below.
func is_void(at: Vector3) -> bool:
	for piece in _floor:
		if piece.has_point(Vector2(at.x, at.z)):
			return false
	return true


func _mark(at: Transform3D, center: Vector3, half: Vector2, margin: float, comfort: float) -> void:
	var middle := at * center
	var turn := at.basis.inverse()
	var reach := half.length() + comfort
	var low := _cell(middle - Vector3(reach, 0.0, reach))
	var high := _cell(middle + Vector3(reach, 0.0, reach))
	for x in range(low.x, high.x + 1):
		for y in range(low.y, high.y + 1):
			var cell := Vector2i(x, y)
			var local := turn * (_place(cell) - middle)
			var gap := Vector2(maxf(absf(local.x) - half.x, 0.0), maxf(absf(local.z) - half.y, 0.0)).length()
			if gap < margin:
				_grid.set_point_solid(cell)
			elif gap < comfort:
				_grid.set_point_weight_scale(cell, COMFORT_COST)


func _cell(at: Vector3) -> Vector2i:
	return Vector2i(clampi(floori((at.x + _half) / CELL), 0, _count - 1), clampi(floori((at.z + _half) / CELL), 0, _count - 1))


func _place(cell: Vector2i) -> Vector3:
	return Vector3((cell.x + 0.5) * CELL - _half, 0.0, (cell.y + 0.5) * CELL - _half)


## A place as it lies on the map, without its height.
static func flat(at: Vector3) -> Vector3:
	return Vector3(at.x, 0.0, at.z)


func half_size() -> float:
	return _half


func covers(at: Vector3) -> bool:
	return maxf(absf(at.x), absf(at.z)) < _half


func is_free(at: Vector3) -> bool:
	return not _grid.is_point_solid(_cell(at))


## True when a car can drive in a straight line from one place to the other.
func is_open(from: Vector3, to: Vector3) -> bool:
	var steps := ceili(from.distance_to(to) / (CELL * 0.5))
	for i in range(1, steps + 1):
		if not is_free(from.lerp(to, float(i) / steps)):
			return false
	return true


## The way around everything solid. Empty when there is none.
func find(from: Vector3, to: Vector3) -> PackedVector3Array:
	var result := PackedVector3Array()
	for cell in _grid.get_id_path(_nearest_free(_cell(from)), _nearest_free(_cell(to))):
		result.append(_place(cell))
	return result


func _nearest_free(cell: Vector2i) -> Vector2i:
	for radius in 12:
		var best := Vector2i(-1, -1)
		for x in range(-radius, radius + 1):
			for y in range(-radius, radius + 1):
				var other := cell + Vector2i(x, y)
				if maxi(absi(x), absi(y)) != radius or not _grid.is_in_boundsv(other) or _grid.is_point_solid(other):
					continue
				if best.x < 0 or cell.distance_squared_to(other) < cell.distance_squared_to(best):
					best = other
		if best.x >= 0:
			return best
	return cell
