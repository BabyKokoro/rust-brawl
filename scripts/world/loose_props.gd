class_name LooseProps
extends Node3D
## All light props of one kind: many physics bodies, drawn together in one go.

signal toppled(at: Vector3, speed: float)
signal exploded(at: Vector3, rules: Dictionary, attacker: Car)

const FLICKER_TIME := 0.7
## Presses anything onto the ground along the sunlight.
const SUN_FLATTEN := Transform3D(Vector3(1.0, 0.0, 0.0), Vector3(-12.0 / 26.0, 0.0, 34.0 / 26.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, 0.025, 0.0))

var _bodies: Array[LooseBody] = []
var _drawn: Array[MultiMesh] = []
var _shadows: MultiMesh
var _shadow_size := Vector3.ONE
var _awake: Dictionary = {}
var _glow: MultiMesh  ## Flickers and goes out when the prop falls.
var _dying: Dictionary = {}
var _pools: MultiMesh
var _pool_places: Array[Transform3D] = []
var _sun_shadows: MultiMesh
var _topple_blast: float = INF
var _explosion: Dictionary = {}  ## Only for fuel drums.
var _fuses: Dictionary = {}  ## Drums that are about to go off, with the car that caused it.


func _init(info: Dictionary, places: Array) -> void:
	var box: Array = info["box"][0]
	_shadow_size = Vector3(box[3] * 1.35 + 0.5, 1.0, box[5] * 1.35 + 0.5)
	_topple_blast = info["loose"].get("topple_blast", INF)
	_explosion = info["loose"].get("explodes", {})
	for at: Transform3D in places:
		var body := LooseBody.new(info, at)
		body.toppled.connect(_on_toppled.bind(_bodies.size()))
		body.sleeping_state_changed.connect(_on_sleep_changed.bind(_bodies.size()))
		body.exploded.connect(_on_exploded.bind(_bodies.size()))
		_bodies.append(body)
		add_child(body)


## Every mesh added here follows the bodies.
func draw_with(multi: MultiMesh) -> void:
	_drawn.append(multi)


func draw_shadows_with(multi: MultiMesh) -> void:
	_shadows = multi


## Glowing parts and the light on the ground. Both go out when the prop falls.
func draw_lights_with(glow: MultiMesh, pools: MultiMesh) -> void:
	_drawn.erase(glow)
	_glow = glow
	_pools = pools
	for index in pools.instance_count:
		_pool_places.append(pools.get_instance_transform(index))


## The same mesh pressed flat on the ground along the sunlight.
func draw_sun_shadows_with(multi: MultiMesh) -> void:
	_sun_shadows = multi


func _on_toppled(speed: float, index: int) -> void:
	_awake[index] = true
	_dying[index] = FLICKER_TIME
	toppled.emit(_bodies[index].global_position, speed)
	var gone := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO)
	if _pools:
		_pools.set_instance_transform(index, gone)


func _on_sleep_changed(index: int) -> void:
	# A body that fell asleep is drawn one last time at its resting place.
	if _bodies[index].gone:
		return
	if _bodies[index].sleeping:
		_awake.erase(index)
		show_at(index, _bodies[index].global_transform)
	else:
		_awake[index] = true


func _on_exploded(attacker: Car, index: int) -> void:
	_awake.erase(index)
	_fuses.erase(index)
	var at := _bodies[index].global_position
	show_at(index, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), at + Vector3.DOWN * 20.0))
	exploded.emit(at, _explosion, attacker)


func _physics_process(delta: float) -> void:
	for index: int in _fuses.keys():
		_fuses[index][0] -= delta
		if _fuses[index][0] <= 0.0:
			var cause: Variant = _fuses[index][1]
			_bodies[index].explode(cause if is_instance_valid(cause) else null)


func _process(delta: float) -> void:
	for index: int in _dying.keys():
		_dying[index] -= delta
		if _dying[index] <= 0.0:
			_dying.erase(index)
	for index: int in _awake:
		show_at(index, _bodies[index].get_global_transform_interpolated())


func show_at(index: int, at: Transform3D) -> void:
	for multi in _drawn:
		multi.set_instance_transform(index, at)
	if _glow:
		_glow.set_instance_transform(index, at if is_lit(index) else Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), at.origin))
	if _sun_shadows:
		_sun_shadows.set_instance_transform(index, SUN_FLATTEN * at)
	if _shadows:
		var spot := Transform3D(Basis.IDENTITY.scaled(_shadow_size * clampf(1.4 - at.origin.y * 0.35, 0.0, 1.0)), Vector3(at.origin.x, 0.02, at.origin.z))
		_shadows.set_instance_transform(index, spot)


## Everything stands again where the map put it.
func restore() -> void:
	_awake.clear()
	_dying.clear()
	_fuses.clear()
	for index in _bodies.size():
		_bodies[index].restore()
		show_at(index, _bodies[index].global_transform)
	if _pools:
		for index in _bodies.size():
			_pools.set_instance_transform(index, _pool_places[index])


func is_lit(index: int) -> bool:
	return _bodies[index].standing or (_dying.has(index) and fmod(_dying[index], 0.16) > 0.07)


## Pushes everything near an explosion.
func blast(at: Vector3, radius: float, push: float, attacker: Car = null) -> void:
	for index in _bodies.size():
		var body := _bodies[index]
		if body.gone:
			continue
		var offset := body.global_position + Vector3.UP * 0.5 - at
		var distance := offset.length()
		if distance > radius:
			continue
		var power := push * (1.0 - distance / radius)
		if body.explodes and not _fuses.has(index):
			# Neighbours follow one after another.
			_fuses[index] = [_explosion["fuse"] * randf_range(0.6, 1.8), attacker]
		if body.standing:
			if power / push >= _topple_blast:
				body.topple(offset.normalized() * power)
			continue
		body.linear_velocity += offset.normalized() * power + Vector3.UP * power * 0.6
		body.angular_velocity += Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * power
