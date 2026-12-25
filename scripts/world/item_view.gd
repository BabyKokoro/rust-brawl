class_name ItemView
extends Node3D
## Draws the pads, the items that turn above them, and everything that flies or lies in wait.

const PAD := "item_pad"
const FLOAT_HEIGHT := 1.25  ## The middle of the item above the middle of its pad.
const BOB := 0.08
const TURN_SPEED := 1.1
const BEAM_RADIUS := 1.12
const BEAM_HEIGHT := 1.9
const RESTING := 0.16  ## How bright an empty pad still glows.
const ITEM_SCALE := 1.15
const SEEN_FROM := 85.0  ## Farther away only the light of a pad is drawn.

var field: ItemField
var effects: Effects
var audio: CombatAudio
var player: Car:
	set(value):
		player = value
		player.slots.empty_click.connect(func() -> void: audio.play("slot_empty"))
		_slot = 0
var shake: Callable

var _models: Dictionary = {}  ## Place: Node3D
var _pads: MultiMesh
var _rings: MultiMesh
var _beams: MultiMesh
var _dropped: Dictionary = {}
var _shots: Dictionary = {}  ## Missile or mine: its trail or blink timer
var _mine_glow: ShaderMaterial
var _time: float = 0.0
var _slot: int = 0
var _lock: float = 0.0
var _beep: float = 0.0


func _init(items: ItemField, view: Effects, sounds: CombatAudio, shaker: Callable) -> void:
	field = items
	effects = view
	audio = sounds
	shake = shaker


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var scene: PackedScene = load("res://assets/models/%s.glb" % PAD)
	var count := field.places.size() + 8
	_pads = _multimesh(ModelTools.body_mesh(scene), ModelTools.painted(load("res://assets/textures/%s.png" % PAD), null, true), count, false)
	_rings = _multimesh(ModelTools.glow_mesh(scene), ModelTools.glow(), count, true)
	var column := CylinderMesh.new()
	column.top_radius = BEAM_RADIUS * 1.12
	column.bottom_radius = BEAM_RADIUS
	column.height = BEAM_HEIGHT
	column.radial_segments = 28
	column.rings = 1
	column.cap_top = false
	column.cap_bottom = false
	var light := ShaderMaterial.new()
	light.shader = preload("res://shaders/pad_light.gdshader")
	_beams = _multimesh(column, light, count, true)
	field.appeared.connect(_on_appeared)
	field.removed.connect(_clear)
	field.taken.connect(_on_taken)
	_draw_pads()


func watch(car: Car) -> void:
	car.slots.launched.connect(_on_launched)


func _multimesh(mesh: Mesh, material: Material, count: int, colored: bool) -> MultiMesh:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = colored
	multi.mesh = mesh
	multi.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.custom_aabb = AABB(Vector3(-130.0, -5.0, -130.0), Vector3(260.0, 30.0, 260.0))
	add_child(node)
	return multi


func _on_appeared(place: ItemField.Place) -> void:
	_clear(place)
	var root := Node3D.new()
	root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for offset in Items.model_offsets(place.kind):
		var model := Items.build_model(place.kind)
		model.position = offset
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			mesh.visibility_range_end = SEEN_FROM
		root.add_child(model)
	root.scale = Vector3.ONE * ITEM_SCALE
	add_child(root)
	_models[place] = root
	_place_model(place, root)
	_draw_pads()
	if place.dropped:
		effects.add(Effects.Kind.FLASH, place.at + Vector3.UP, Vector3.ZERO, 0.2, Vector2(0.8, 2.2), Items.color(place.kind))


func _clear(place: ItemField.Place) -> void:
	if _models.has(place):
		(_models[place] as Node3D).queue_free()
		_models.erase(place)
	_draw_pads()


func _on_taken(place: ItemField.Place, car: Car, kind: String) -> void:
	_clear(place)
	var color := Items.color(kind)
	var at := place.item_spot() + Vector3.UP * FLOAT_HEIGHT
	effects.add(Effects.Kind.FLASH, at, car.linear_velocity * 0.3, 0.2, Vector2(1.0, 2.6), color)
	effects.add(Effects.Kind.RING, place.at + Vector3.UP * 0.2, Vector3.ZERO, 0.45, Vector2(0.8, 4.0), color)
	for i in 10:
		var away := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 10.0)
		effects.add(Effects.Kind.SPARK, at, car.linear_velocity * 0.5 + away * 4.0 + Vector3.UP * randf_range(1.0, 5.0), 0.5, Vector2(0.07, 0.03), color, 3.0, 1.0, 1.0)
	audio.play("repair" if kind == "repair_kit" else "pickup", at)


func _on_launched(shot: Node3D) -> void:
	var model: Node3D = Items.build_model(shot.kind)
	shot.add_child(model)
	_shots[shot] = 0.0
	if shot is Mine:
		audio.play("mine_drop", shot.global_position)
		(shot as Mine).armed.connect(func() -> void: audio.play("mine_armed", shot.global_position))
	else:
		# The model points up, a missile flies forward.
		model.rotation.x = -PI / 2.0
		model.scale = Vector3.ONE * (0.95 if shot.kind == "heavy_rocket" else 1.0)
		audio.play("rocket" if shot.kind == "heavy_rocket" else "missile", shot.global_position)
		for i in 5:
			effects.add(Effects.Kind.SMOKE, shot.global_position, -shot.velocity * 0.12 + Vector3(randf_range(-1.5, 1.5), randf_range(0.0, 1.5), randf_range(-1.5, 1.5)), 0.7, Vector2(0.25, 0.9), Color(0.75, 0.66, 0.82, 0.7), 1.0, 1.5)
		if (shot as Missile).shooter == player:
			shake.call(0.35 if shot.kind == "heavy_rocket" else 0.18)
	shot.burst.connect(_on_burst.bind(shot.kind))
	shot.tree_exiting.connect(func() -> void: _shots.erase(shot))


func _on_burst(at: Vector3, kind: String) -> void:
	var big := kind == "heavy_rocket"
	if kind == "homing_missile":
		effects.small_blast(at)
		audio.play("missile_hit", at)
	else:
		effects.explosion(at, 0.8 if big else 0.62)
		audio.play("explosion", at)
	var reach := 60.0 if big else 35.0
	shake.call((0.9 if big else 0.5) * clampf(1.0 - at.distance_to(player.global_position) / reach, 0.0, 1.0))


func _process(delta: float) -> void:
	if not get_tree().paused:
		_time += delta
	for place: ItemField.Place in _models:
		_place_model(place, _models[place])
		if place.life < 4.0:
			(_models[place] as Node3D).visible = fmod(place.life, 0.3) > 0.1
	if get_tree().paused or player == null:
		return
	_play_signals(delta)
	for shot: Node3D in _shots:
		_shots[shot] -= delta
		if shot is Missile:
			_draw_trail(shot)
		elif _shots[shot] <= 0.0:
			_blink(shot)


## Only the player hears the seeker, the slots and the alarm.
func _play_signals(delta: float) -> void:
	_beep -= delta
	var slots := player.slots
	if slots.active != _slot:
		_slot = slots.active
		if not slots.current().kind.is_empty():
			audio.play("slot_switch")
	if slots.lock >= 1.0 and _lock < 1.0:
		audio.play("lock_on")
	elif slots.lock > 0.0 and slots.lock < 1.0 and _beep <= 0.0:
		_beep = 0.22
		audio.play("lock_tick")
	_lock = slots.lock
	for shot: Node3D in _shots:
		if shot is Missile and (shot as Missile).is_after(player) and _beep <= 0.0:
			_beep = clampf(shot.global_position.distance_to(player.global_position) / 90.0, 0.27, 0.6)
			audio.play("missile_alarm")


func _place_model(place: ItemField.Place, root: Node3D) -> void:
	# Exactly above the middle of the pad.
	var phase := place.at.x * 0.7 + place.at.z * 0.3
	root.position = place.item_spot() + Vector3.UP * (FLOAT_HEIGHT + sin(_time * 2.0 + phase) * BOB)
	root.rotation.y = _time * TURN_SPEED + phase


func _draw_trail(shot: Missile) -> void:
	var tail := shot.get_global_transform_interpolated().origin - shot.velocity.normalized() * 0.65
	var big := shot.kind == "heavy_rocket"
	effects.add(Effects.Kind.FIRE, tail, shot.velocity * 0.35, 0.13, Vector2(0.34 if big else 0.24, 0.06), Color.WHITE)
	if _shots[shot] <= 0.0:
		_shots[shot] = 0.025
		effects.add(Effects.Kind.SMOKE, tail, Vector3(randf_range(-0.5, 0.5), 0.5, randf_range(-0.5, 0.5)), 0.95 if big else 0.7, Vector2(0.2, 0.75 if big else 0.5), Color(0.72, 0.62, 0.80, 0.62), 1.0, 0.8)


## Slow while it waits, fast in its last seconds.
func _blink(mine: Mine) -> void:
	var left: float = float(mine.info["life"]) - mine.age
	_shots[mine] = 0.12 if left < 3.0 else (0.55 if mine.is_armed else 0.2)
	effects.add(Effects.Kind.FLASH, mine.global_position + Vector3.UP * 0.32, Vector3.ZERO, 0.14, Vector2(0.35, 0.75), Color(1.0, 0.16, 0.22) if mine.is_armed else Color(1.0, 0.8, 0.2))
	if mine.is_armed:
		effects.add(Effects.Kind.RING, mine.global_position + Vector3.DOWN * 0.22, Vector3.ZERO, 0.5, Vector2(0.4, 2.0), Color(1.0, 0.30, 0.16, 0.75))


func _draw_pads() -> void:
	var gone := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO)
	for i in _pads.instance_count:
		if i >= field.places.size():
			for multi: MultiMesh in [_pads, _rings, _beams]:
				multi.set_instance_transform(i, gone)
			continue
		var place := field.places[i]
		var full := not place.kind.is_empty()
		var color := Items.color(place.kind) if full else UiStyle.LINE * RESTING * 2.0
		var at := Transform3D(Basis.IDENTITY, place.at + Vector3.UP * 0.01)
		_pads.set_instance_transform(i, gone if place.dropped else at)
		_rings.set_instance_transform(i, at.scaled_local(Vector3(0.6, 1.0, 0.6)) if place.dropped else at)
		# The mesh is almost white, so this is the colour of the ring.
		_rings.set_instance_color(i, color)
		var height := place.height + BEAM_HEIGHT if place.height > 0.0 else BEAM_HEIGHT
		var wide := 0.6 if place.dropped else 1.0
		_beams.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(wide, height / BEAM_HEIGHT, wide)), place.at + Vector3.UP * (height * 0.5 + 0.12)))
		_beams.set_instance_color(i, Color(color, 1.0 if full else 0.12))
