class_name AbilityView
extends RefCounted
## The look and sound of the special moves.

const GOLD := Color(1.0, 0.78, 0.25)
const CYAN := Color(0.25, 0.92, 1.0)
const VIOLET := Color(0.62, 0.42, 1.0)
const ACID := Color(0.62, 1.0, 0.18)

var car: Car
var effects: Effects
var audio: CombatAudio
var shake: Callable

var _wait: float = 0.0
var _swirl: BrassSwirl
var _cloud: VenomCloud
var _cloud_wait: float = 0.0
var _edge_wait: int = 0


func _init(owner_car: Car, view: Effects, sounds: CombatAudio, shaker: Callable) -> void:
	car = owner_car
	effects = view
	audio = sounds
	shake = shaker
	var move := car.ability
	move.warned.connect(_on_warned)
	move.started.connect(_on_started)
	move.ended.connect(_on_ended)
	if move is BulletStorm:
		(move as BulletStorm).cut.connect(_on_cut)
	elif move is Stampede:
		(move as Stampede).struck.connect(_on_stampede_hit)
		(move as Stampede).waved.connect(_on_wave)
	elif move is VenomSting:
		(move as VenomSting).struck.connect(_on_sting)
		(move as VenomSting).spilled.connect(_on_spilled)
	elif move is SkyStrike:
		(move as SkyStrike).marked.connect(_on_marked)


## The part of the car that glows during the warning.
func _source() -> Vector3:
	var at := car.global_transform
	if car.ability is Stampede:
		return at * Vector3(0.0, 1.1, -3.0)
	if car.ability is VenomSting:
		return at * VenomSting.TAIL_TIP
	if car.ability is SkyStrike:
		return car.gun.pivot() + Vector3.UP * 0.57 + car.gun.direction() * 0.6
	return car.gun.pivot() + Vector3.UP * 0.3 + car.gun.direction() * 1.5


func _main_color() -> Color:
	if car.ability is VenomSting:
		return ACID
	if car.ability is Stampede:
		return CYAN
	return GOLD


func _on_warned() -> void:
	audio.play("ability_warning", car.global_position)
	_wait = 0.0


func _on_started() -> void:
	_wait = 0.0
	if car.ability is BulletStorm:
		audio.play("whirlwind", car.global_position)
		_swirl = BrassSwirl.new()
		effects.get_parent().add_child(_swirl)
		_swirl.follow(car.global_position, car.linear_velocity)
	if car.ability is Stampede:
		audio.play("stampede", car.global_position)
		var at := car.global_position
		effects.add(Effects.Kind.RING, at + Vector3.UP * 0.1, Vector3.ZERO, 0.5, Vector2(1.0, 7.0), _main_color())
		shake.call(0.45)


func _on_ended() -> void:
	if is_instance_valid(_swirl):
		_swirl.stop()
	_swirl = null


## Also called when the car leaves the game in the middle of a move.
func close() -> void:
	_on_ended()


func update(delta: float) -> void:
	_wait -= delta
	if car.ability.state == Ability.State.WARNING:
		_draw_warning()
	elif car.ability.is_active():
		if car.ability is BulletStorm:
			_draw_storm()
		elif car.ability is Stampede:
			_draw_stampede()
	_draw_poison()
	_draw_cloud(delta)


func _draw_warning() -> void:
	if _wait > 0.0:
		return
	_wait = 0.03
	var color := _main_color()
	var at := _source()
	var move := car.linear_velocity
	var part := car.ability.time / 0.4
	effects.add(Effects.Kind.FLASH, at + move * 0.016, move, 0.09, Vector2(0.4 + part * 1.3, 0.3 + part), color)
	# Sparks are pulled into the glowing part.
	var from := Vector3(randf_range(-1.0, 1.0), randf_range(-0.6, 1.0), randf_range(-1.0, 1.0)).normalized() * 1.9
	effects.add(Effects.Kind.SPARK, at + from, move - from * 5.0, 0.18, Vector2(0.05, 0.02), color, 6.0)
	if car.ability is SkyStrike:
		# Shows where the eagle would dive, as long as the aim can still change.
		effects.add(Effects.Kind.RING, (car.ability as SkyStrike).chosen_spot() + Vector3.UP * 0.12, Vector3.ZERO, 0.08, Vector2(3.2, 2.6), color)


## Called for every bullet of Bullet Storm instead of the normal shot.
func storm_shot(from: Vector3, to: Vector3) -> void:
	var path := to - from
	var length := path.length()
	var ahead := path.normalized()
	var move := car.linear_velocity
	effects.add(Effects.Kind.SPARK, from + ahead, ahead * 170.0, length * 0.9 / 170.0, Vector2(0.10, 0.08), GOLD, minf(length * 0.3, 5.0) / 0.10)
	effects.add(Effects.Kind.FLASH, from + ahead * 0.4, move, 0.06, Vector2(0.75, 1.1), GOLD)
	effects.add(Effects.Kind.FIRE, from + ahead * 0.5, move + ahead * 9.0, 0.10, Vector2(0.25, 0.6), Color.WHITE)


func _draw_storm() -> void:
	if is_instance_valid(_swirl):
		_swirl.follow(car.get_global_transform_interpolated().origin, car.linear_velocity)
	if _wait > 0.0:
		return
	_wait = 0.05
	shake.call(0.14)
	# Dust is dragged off the ground around the car.
	var angle := randf() * TAU
	var out := Vector3(cos(angle), 0.0, sin(angle))
	effects.add(Effects.Kind.SMOKE, car.global_position + out * 2.3 + Vector3.UP * 0.15, car.linear_velocity * 0.7 + out.cross(Vector3.UP) * 8.0 + Vector3.UP * 0.8, 0.45, Vector2(0.2, 0.75), Color(0.66, 0.47, 0.60, 0.32), 1.0, 1.0)


## The brass scrapes along a car that comes too close.
func _on_cut(victim: Car) -> void:
	var towards := (car.global_position - victim.global_position).normalized()
	var at := victim.global_position + towards * 1.3 + Vector3.UP * randf_range(0.5, 1.4)
	effects.sparks(at, towards, "car")
	effects.sparks(at + Vector3.UP * randf_range(-0.4, 0.4) + towards.cross(Vector3.UP) * randf_range(-1.2, 1.2), towards, "car")
	audio.play("bullet_metal", at)


func _draw_stampede() -> void:
	if _wait > 0.0:
		return
	_wait = 0.022
	var at := car.global_transform
	var move := car.linear_velocity
	var ahead := -at.basis.z
	shake.call(0.2)
	for side: float in [-1.0, 1.0]:
		var wheel := at * Vector3(side * 1.06, 0.12, 1.5)
		effects.add(Effects.Kind.SPARK, wheel, move * 0.02, 0.5, Vector2(0.16, 0.03), CYAN, 5.5)
		effects.add(Effects.Kind.SPARK, at * Vector3(side * randf_range(0.9, 1.5), randf_range(0.3, 2.2), -2.4), move * 0.45 + at.basis.x * side * 3.0, 0.22, Vector2(0.06, 0.02), VIOLET, 16.0)
	if randf() < 0.45:
		effects.add(Effects.Kind.HOOP, at * Vector3(0.0, 1.2, -3.4), ahead * move.length() * 0.62, 0.34, Vector2(0.5, 2.5), CYAN if randf() < 0.6 else VIOLET)


func _on_stampede_hit(victim: Car) -> void:
	var at := (car.global_position + victim.global_position) * 0.5 + Vector3.UP
	audio.play("stampede_hit", at)
	shake.call(0.9)
	effects.crash(at, 1.0)
	effects.add(Effects.Kind.RING, effects.floor_under(at) + Vector3.UP * 0.12, Vector3.ZERO, 0.5, Vector2(1.0, 9.0), _main_color())
	effects.add(Effects.Kind.FLASH, at, Vector3.ZERO, 0.18, Vector2(3.0, 5.5), _main_color())
	for i in 3:
		effects.add(Effects.Kind.HOOP, at, -car.global_transform.basis.z * (4.0 + i * 7.0), 0.5, Vector2(0.8, 3.4 + i), CYAN if i % 2 == 0 else VIOLET)


## Everything around the crash is pushed away.
func _on_wave(at: Vector3) -> void:
	var floor_spot := effects.floor_under(at) + Vector3.UP * 0.14
	var reach: float = car.ability.rules["wave_radius"]
	effects.add(Effects.Kind.RING, floor_spot, Vector3.ZERO, 0.55, Vector2(1.0, reach * 1.1), CYAN)
	effects.add(Effects.Kind.RING, floor_spot, Vector3.ZERO, 0.75, Vector2(0.5, reach), VIOLET)
	for i in 14:
		var away := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 14.0 + randf() * 0.3)
		effects.add(Effects.Kind.SMOKE, floor_spot + away * 1.5, away * randf_range(9.0, 14.0) + Vector3.UP * 0.6, randf_range(0.5, 0.8), Vector2(0.35, 1.15), Color(0.66, 0.50, 0.78, 0.55), 1.0, 2.6)
	shake.call(0.8)


func _on_marked(eagle: DivingEagle) -> void:
	audio.play("eagle_cry", eagle.global_position)
	effects.get_parent().add_child(EagleView.new(eagle, car.global_position))
	eagle.landed.connect(_on_landed.bind(eagle.wind_radius))


## The impact and the wind of the wings.
func _on_landed(at: Vector3, reach: float) -> void:
	audio.play("eagle_hit", at)
	shake.call(1.0)
	var ground := at + Vector3.UP * 0.12
	effects.add(Effects.Kind.FLASH, at + Vector3.UP * 1.2, Vector3.ZERO, 0.20, Vector2(3.5, 7.0), GOLD)
	effects.add(Effects.Kind.SCORCH, at + Vector3.UP * 0.05, Vector3.ZERO, 12.0, Vector2(2.6, 3.0), Color(0.06, 0.02, 0.05, 0.75))
	for i in 3:
		effects.add(Effects.Kind.RING, ground + Vector3.UP * 0.02 * i, Vector3.ZERO, 0.45 + i * 0.16, Vector2(1.0, reach * (1.12 - i * 0.2)), GOLD if i != 1 else Color(1.0, 0.95, 0.80))
	for i in 22:
		var away := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 22.0 + randf() * 0.25)
		effects.add(Effects.Kind.SMOKE, ground + away * 2.0, away * randf_range(11.0, 19.0) + away.cross(Vector3.UP) * 4.0 + Vector3.UP * 0.8, randf_range(0.5, 0.9), Vector2(0.4, 1.4), Color(0.80, 0.58, 0.62, 0.50), 1.0, 2.4)
		effects.add(Effects.Kind.SPARK, ground + away * 1.5 + Vector3.UP * randf_range(0.2, 1.6), away * randf_range(14.0, 24.0) + away.cross(Vector3.UP) * 8.0, randf_range(0.3, 0.55), Vector2(0.07, 0.02), GOLD, 14.0, 1.6)
	# Feathers of light that float away.
	for i in 16:
		effects.add(Effects.Kind.CHIP, at + Vector3(randf_range(-3.0, 3.0), randf_range(1.0, 5.0), randf_range(-3.0, 3.0)), Vector3(randf_range(-5.0, 5.0), randf_range(1.0, 5.0), randf_range(-5.0, 5.0)), randf_range(0.9, 1.6), Vector2(0.16, 0.10), Color(1.0, 0.72, 0.22), 2.4, 1.4, 0.25)


func _on_spilled(cloud: VenomCloud) -> void:
	_cloud = cloud
	_cloud_wait = 0.0
	effects.add(Effects.Kind.SCORCH, cloud.global_position + Vector3.UP * 0.05, Vector3.ZERO, cloud.total_time, Vector2(cloud.radius * 0.4, cloud.radius * 1.15), Color(0.30, 0.62, 0.08, 0.62))


func _draw_cloud(delta: float) -> void:
	if not is_instance_valid(_cloud) or _cloud.time_left < 0.5:
		return
	_cloud_wait -= delta
	if _cloud_wait > 0.0:
		return
	_cloud_wait = 0.05
	var middle := _cloud.global_position
	for i in 3:
		var angle := randf() * TAU
		# Every third puff marks the edge, so it is clear where the poison ends.
		var far := _cloud.radius * (0.92 if i == 0 else sqrt(randf()) * 0.85)
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var shade := randf_range(0.70, 1.15)
		effects.add(Effects.Kind.SMOKE, middle + out * far + Vector3.UP * randf_range(0.3, 1.1), out.cross(Vector3.DOWN) * 0.9 + Vector3.UP * 0.6, 1.5, Vector2(0.55, 1.55), Color(0.38 * shade, 0.74 * shade, 0.12, 0.46))
	if randf() < 0.5:
		var angle := randf() * TAU
		effects.add(Effects.Kind.SPARK, middle + Vector3(cos(angle), 0.0, sin(angle)) * randf() * _cloud.radius, Vector3.UP * randf_range(2.0, 4.5), 0.6, Vector2(0.07, 0.03), ACID, 1.6, 0.3, 0.6)
	_edge_wait -= 1
	if _edge_wait <= 0:
		_edge_wait = 8
		effects.add(Effects.Kind.RING, middle + Vector3.UP * 0.08, Vector3.ZERO, 0.9, Vector2(_cloud.radius * 0.96, _cloud.radius * 1.04), Color(ACID, 0.8))


func _on_sting(from: Vector3, to: Vector3, victim: Car) -> void:
	audio.play("venom", from)
	var carried := victim.linear_velocity if victim else Vector3.ZERO
	shake.call(0.5)
	var path := to - from
	effects.add(Effects.Kind.FLASH, from, car.linear_velocity, 0.2, Vector2(1.6, 2.6), ACID)
	effects.add(Effects.Kind.FLASH, to, Vector3.ZERO, 0.24, Vector2(2.2, 3.8), ACID)
	effects.add(Effects.Kind.RING, effects.floor_under(to) + Vector3.UP * 0.12, Vector3.ZERO, 0.5, Vector2(0.5, 5.0), ACID)
	effects.add(Effects.Kind.SPARK, from + path * 0.1, path * 5.0, 0.17, Vector2(0.42, 0.42), ACID, 7.0)
	# Drops fall out of the jet along the way.
	for i in 12:
		effects.add(Effects.Kind.SPARK, from + path * randf(), path * 0.35 + Vector3(randf_range(-1.0, 1.0), randf_range(0.0, 2.0), randf_range(-1.0, 1.0)), 0.55, Vector2(0.10, 0.05), ACID, 2.0, 0.4, 1.0)
	for i in 9:
		effects.add(Effects.Kind.SMOKE, to, carried + Vector3(randf_range(-2.5, 2.5), randf_range(0.5, 3.5), randf_range(-2.5, 2.5)), randf_range(0.6, 1.1), Vector2(0.4, 1.4), Color(0.42, 0.78, 0.14, 0.85), 1.0, 0.5)
	for i in 14:
		effects.add(Effects.Kind.SPARK, to, Vector3(randf_range(-8.0, 8.0), randf_range(2.0, 9.0), randf_range(-8.0, 8.0)), 0.7, Vector2(0.09, 0.04), ACID, 2.5, 0.5, 1.0)


## Every poisoned car bubbles and drips as long as it loses HP.
func _draw_poison() -> void:
	if (car.poison.time <= 0.0 and car.shocked <= 0.0) or randf() > 0.4:
		return
	var at := car.global_transform
	var spot := at * Vector3(1.35 * (1.0 if randf() < 0.5 else -1.0), randf_range(0.5, 1.5), randf_range(-2.0, 2.0))
	var top := at * Vector3(randf_range(-0.8, 0.8), randf_range(1.6, 2.1), randf_range(-1.6, 1.6))
	effects.add(Effects.Kind.SMOKE, top, car.linear_velocity * 0.5 + Vector3.UP * 1.8, 0.8, Vector2(0.15, 0.65), Color(0.45, 0.85, 0.15, 0.75), 1.0, 0.6)
	effects.add(Effects.Kind.SPARK, spot, car.linear_velocity * 0.6 + Vector3.UP, 0.5, Vector2(0.09, 0.05), ACID, 1.8, 0.2, 1.0)
