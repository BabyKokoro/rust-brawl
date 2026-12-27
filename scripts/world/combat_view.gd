class_name CombatView
extends Node3D
## Shows and plays everything that happens in a fight. Never changes gameplay.

const RAIL_PINK := Color(1.0, 0.36, 0.72)

var arena: Arena
var items: ItemField
var camera: ChaseCamera
var player: Car:
	set(value):
		player = value
		item_view.player = value
		if is_instance_valid(_ghost):
			_ghost.queue_free()
		_ghost = SkillGhost.new(value.data.ability_id, value) if value.ability is AimedAbility else null
		if _ghost:
			add_child(_ghost)
var effects := Effects.new()
var audio := CombatAudio.new()
var item_view: ItemView
var impacts := BulletImpacts.new(effects)

var _ghost: SkillGhost  ## Where the special move of the player would land.
var _smoke_wait: Dictionary = {}
var _moves: Dictionary = {}
var _shot_tick: Dictionary = {}  ## The pellets of one shot share one muzzle flash.


func _init(world: Arena, field: ItemField, view: ChaseCamera) -> void:
	arena = world
	items = field
	camera = view
	item_view = ItemView.new(items, effects, audio, func(power: float) -> void: camera.shake(power))


func _ready() -> void:
	add_child(impacts)
	add_child(effects)
	arena.props.toppled.connect(_on_toppled)
	arena.props.exploded.connect(_on_prop_exploded)
	if arena.water:
		arena.water.splashed.connect(_on_splashed)
	add_child(audio)
	add_child(item_view)


func watch(car: Car) -> void:
	_smoke_wait[car] = 0.0
	item_view.watch(car)
	if car.ability:
		_moves[car] = AbilityView.new(car, effects, audio, func(power: float) -> void:
			camera.shake(power * clampf(1.3 - car.global_position.distance_to(camera.global_position) / 40.0, 0.0, 1.0)))
	if car.ability is SkyStrike:
		(car.ability as SkyStrike).marked.connect(func(eagle: DivingEagle) -> void: eagle.landed.connect(_on_wind.bind(eagle.wind_radius, car)))
	car.gun.fired.connect(_on_fired.bind(car))
	car.gun.overheated.connect(func() -> void: audio.play("overheat", car.global_position))
	car.health.destroyed.connect(func(_attacker: Car) -> void: explode(car))
	car.rammed.connect(func(victim: Car, _damage: float) -> void: effects.crash((car.global_position + victim.global_position) * 0.5 + Vector3.UP, 0.7))
	car.hit.connect(func(strength: float, surface: String) -> void:
		if surface in ["metal", "concrete"] and strength > 7.0:
			effects.crash(car.global_transform * Vector3(0.0, 0.9, -2.2 if car.forward_speed() >= -1.0 else 2.2), clampf(strength / 26.0, 0.1, 0.8)))
	car.tree_exiting.connect(func() -> void: _forget(car))


func _forget(car: Car) -> void:
	if _moves.has(car):
		(_moves[car] as AbilityView).close()
	_shot_tick.erase(car)
	_smoke_wait.erase(car)
	_moves.erase(car)


func _on_prop_exploded(at: Vector3, radius: float) -> void:
	effects.explosion(at, radius / 9.0)
	audio.play("explosion", at)
	camera.shake(0.7 - at.distance_to(player.global_position) / 40.0)


func _on_splashed(at: Vector3, speed: float) -> void:
	effects.splash(at, clampf(speed / 9.0, 0.6, 1.3))
	audio.play("splash", at)
	camera.shake(0.5 - at.distance_to(player.global_position) / 30.0)


## Nothing of the last match stays: no marks, no missiles, no clouds.
func clear() -> void:
	impacts.clear()
	for thing in get_parent().get_children():
		if thing is Missile or thing is Mine or thing is DivingEagle or thing is VenomCloud:
			thing.queue_free()


func explode(car: Car) -> void:
	var at := car.global_position
	effects.explosion(at)
	audio.play("explosion", at)
	arena.props.blast(at, Rules.combat("blast_radius"), Rules.combat("blast_push"), car)
	camera.shake(1.0 - at.distance_to(camera.global_position) / 55.0)


## The broken cable of a street lamp.
func _on_toppled(at: Vector3, speed: float) -> void:
	effects.crash(at + Vector3.UP * 0.5, 0.45)
	effects.crash(at + Vector3.UP * 6.2, 0.3)
	if at.distance_to(player.global_position) < 12.0:
		camera.shake(clampf(speed / 40.0, 0.2, 0.6))


func _on_fired(from: Vector3, to: Vector3, hit: Dictionary, car: Car) -> void:
	var storm := car.ability is BulletStorm and car.ability.is_active()
	if storm:
		(_moves[car] as AbilityView).storm_shot(from, to)
	else:
		if _shot_tick.get(car, -1) != Engine.get_physics_frames():
			_shot_tick[car] = Engine.get_physics_frames()
			_draw_muzzle(car, from, (to - from).normalized())
		if car.data.weapon.beam:
			_draw_beam(from, to, not hit.is_empty())
		else:
			effects.tracer(from, to, car.data.weapon.shot_color, car.data.weapon.tracer_width)
	audio.play("shot" if storm else car.data.weapon.sound, from)
	if car == player:
		camera.shake(0.30 if car.data.weapon.beam else 0.05)
	if _hits_water(from, to):
		var part := (from.y - arena.sea_level()) / (from.y - to.y)
		impacts.splash(from.lerp(to, part), car.data.weapon.mark_size)
		return
	if hit.is_empty():
		return
	var target: Object = hit.collider
	var surface: String = "car" if target is Car else target.get_meta(&"surface", "concrete")
	impacts.strike(from, hit, car.data.weapon)
	if target is Car and (target as Car).health.bullet_guard < 1.0:
		# The spinning brass knocks bullets away before they arrive.
		effects.sparks(to + (from - to).normalized() * 1.4, (from - to).normalized(), "metal")
	audio.play("bullet_metal" if surface in ["car", "metal", "barrel"] else "bullet_hard", to)
	if car == player and target is Car:
		audio.play("hit_marker")


## The shot of the Railgun, with sparks where it lands.
func _draw_beam(from: Vector3, to: Vector3, has_hit: bool) -> void:
	add_child(RailBeam.new(from, to))
	var ahead := (to - from).normalized()
	effects.add(Effects.Kind.HOOP, from + ahead * 0.3, ahead * 5.0, 0.24, Vector2(0.2, 1.1), RAIL_PINK)
	if not has_hit:
		return
	effects.add(Effects.Kind.FLASH, to - ahead * 0.2, Vector3.ZERO, 0.14, Vector2(1.0, 1.9), RAIL_PINK)
	effects.add(Effects.Kind.HOOP, to - ahead * 0.3, -ahead * 2.0, 0.30, Vector2(0.3, 1.8), RAIL_PINK)
	for i in 8:
		effects.add(Effects.Kind.SPARK, to - ahead * 0.1, -ahead * randf_range(3.0, 9.0) + Vector3(randf_range(-6.0, 6.0), randf_range(0.0, 6.0), randf_range(-6.0, 6.0)), randf_range(0.2, 0.45), Vector2(0.05, 0.015), RAIL_PINK, 7.0, 1.0, 1.0)


## The wind of the eagle also throws loose things.
func _on_wind(at: Vector3, reach: float, car: Variant) -> void:
	arena.props.blast(at, reach, Rules.combat("blast_push"), car if is_instance_valid(car) else null)


func _draw_muzzle(car: Car, from: Vector3, ahead: Vector3) -> void:
	var weapon := car.data.weapon
	effects.muzzle(from, ahead, weapon.shot_color, weapon.flash_size)
	if weapon.throws_casings:
		effects.gun_smoke(from, ahead, car.linear_velocity, weapon.flash_size)
		var side := car.global_transform.basis.x
		effects.casing(car.gun.pivot() + Vector3.UP * 0.15 + side * 0.25, side, car.linear_velocity)


func _hits_water(from: Vector3, to: Vector3) -> bool:
	return arena.water != null and from.y > arena.sea_level() and to.y < arena.sea_level()


func _process(delta: float) -> void:
	for car: Car in _moves:
		(_moves[car] as AbilityView).update(delta)
	for car: Car in _smoke_wait:
		var hurt := car.health.ratio()
		if hurt >= Rules.combat("smoke_below"):
			continue
		_smoke_wait[car] -= delta
		if _smoke_wait[car] > 0.0:
			continue
		var burning := hurt < Rules.combat("fire_below")
		_smoke_wait[car] = 0.09 if burning else 0.16
		effects.exhaust_smoke(car.global_transform * Vector3(0.0, 1.35, -1.1), car.linear_velocity, burning)
