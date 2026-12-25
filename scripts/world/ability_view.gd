class_name AbilityView
extends RefCounted
## The look and sound of the special moves. Two styles are kept until the owner picks one.

enum Style { A, B }

const FIRE := Color(1.0, 0.55, 0.12)
const GOLD := Color(1.0, 0.78, 0.25)
const CYAN := Color(0.25, 0.92, 1.0)
const MAGENTA := Color(1.0, 0.25, 0.72)
const VIOLET := Color(0.62, 0.42, 1.0)
const ACID := Color(0.62, 1.0, 0.18)

static var styles: Dictionary = {"bullet_storm": Style.A, "stampede": Style.A, "shock_sting": Style.A}

var car: Car
var effects: Effects
var audio: CombatAudio
var shake: Callable

var _wait: float = 0.0
var _shots: int = 0
var _arc_wait: float = 0.0
var _bolts: int = 0
var _bolt_from := Vector3.ZERO
var _bolt_to := Vector3.ZERO


func _init(owner_car: Car, view: Effects, sounds: CombatAudio, shaker: Callable) -> void:
	car = owner_car
	effects = view
	audio = sounds
	shake = shaker
	var move := car.ability
	move.warned.connect(_on_warned)
	move.started.connect(_on_started)
	if move is Stampede:
		(move as Stampede).struck.connect(_on_stampede_hit)
	if move is ShockSting:
		(move as ShockSting).struck.connect(_on_sting)


func _style() -> int:
	return styles[car.data.ability_id]


## The part of the car that glows during the warning.
func _source() -> Vector3:
	var at := car.global_transform
	if car.ability is Stampede:
		return at * Vector3(0.0, 1.1, -3.0)
	if car.ability is ShockSting:
		return at * ShockSting.TAIL_TIP
	return car.gun.pivot() + Vector3.UP * 0.3 + car.gun.direction() * 1.5


func _main_color() -> Color:
	if car.ability is ShockSting:
		return CYAN if _style() == Style.A else ACID
	if car.ability is Stampede:
		return FIRE if _style() == Style.A else CYAN
	return FIRE if _style() == Style.A else MAGENTA


func _on_warned() -> void:
	audio.play("ability_warning", car.global_position)
	_wait = 0.0


func _on_started() -> void:
	_wait = 0.0
	_shots = 0
	if car.ability is Stampede:
		audio.play("stampede", car.global_position)
		var at := car.global_position
		effects.add(Effects.Kind.RING, at + Vector3.UP * 0.1, Vector3.ZERO, 0.5, Vector2(1.0, 7.0), _main_color())
		shake.call(0.45)


func update(delta: float) -> void:
	_wait -= delta
	if car.ability.state == Ability.State.WARNING:
		_draw_warning()
	elif car.ability.is_active():
		if car.ability is BulletStorm:
			_draw_storm()
		elif car.ability is Stampede:
			_draw_stampede()
	_draw_bolts(delta)
	_draw_shock(delta)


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


## Called for every bullet of Bullet Storm instead of the normal shot.
func storm_shot(from: Vector3, to: Vector3) -> void:
	_shots += 1
	var path := to - from
	var ahead := path.normalized()
	var move := car.linear_velocity
	var stretch := minf(path.length() * 0.3, 5.0)
	if _style() == Style.A:
		effects.add(Effects.Kind.SPARK, from + ahead * 1.0, ahead * 170.0, path.length() * 0.9 / 170.0, Vector2(0.13, 0.10), FIRE, stretch / 0.13)
		effects.add(Effects.Kind.FIRE, from + ahead * 0.5, move + ahead * 9.0, 0.14, Vector2(0.35, 0.85), Color.WHITE)
		effects.add(Effects.Kind.FLASH, from + ahead * 0.4, move, 0.07, Vector2(0.9, 1.3), GOLD)
		effects.add(Effects.Kind.SPARK, from - ahead * 1.3, move + car.global_transform.basis.x * randf_range(3.0, 5.0) + Vector3.UP * 4.0, 0.7, Vector2(0.05, 0.05), GOLD, 2.2, 0.3, 1.0)
	else:
		var color := MAGENTA if _shots % 2 == 0 else CYAN
		effects.add(Effects.Kind.SPARK, from + ahead * 1.0, ahead * 170.0, path.length() * 0.9 / 170.0, Vector2(0.12, 0.12), color, stretch / 0.12)
		effects.add(Effects.Kind.HOOP, from + ahead * 0.3, move + ahead * 14.0, 0.22, Vector2(0.15, 1.15), color)
		effects.add(Effects.Kind.FLASH, from + ahead * 0.3, move, 0.07, Vector2(0.7, 1.0), color)


func storm_impact(at: Vector3, normal: Vector3) -> void:
	if _style() == Style.A:
		effects.add(Effects.Kind.FIRE, at + normal * 0.2, normal * 2.0, 0.24, Vector2(0.3, 0.95), Color.WHITE)
	else:
		effects.add(Effects.Kind.RING if normal.y > 0.7 else Effects.Kind.HOOP, at + normal * 0.1, normal * 0.01, 0.28, Vector2(0.15, 1.3), MAGENTA if _shots % 2 == 0 else CYAN)


func _draw_storm() -> void:
	if _wait > 0.0:
		return
	_wait = 0.07
	shake.call(0.14)
	if _style() == Style.A:
		effects.add(Effects.Kind.SMOKE, _source(), car.linear_velocity * 0.6 + Vector3.UP * 1.6, 0.6, Vector2(0.2, 0.75), Color(0.42, 0.30, 0.42, 0.6), 1.0, 1.0)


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
		if _style() == Style.A:
			effects.add(Effects.Kind.FIRE, wheel + Vector3.UP * 0.25, Vector3.UP * 0.8, randf_range(0.45, 0.8), Vector2(0.75, 0.35), Color.WHITE)
			effects.add(Effects.Kind.FIRE, at * Vector3(side * randf_range(1.0, 1.4), randf_range(0.4, 1.3), -2.3), move * 0.72 + at.basis.x * side * 3.5, 0.24, Vector2(0.7, 0.3), Color.WHITE)
		else:
			effects.add(Effects.Kind.SPARK, wheel, move * 0.02, 0.5, Vector2(0.16, 0.03), CYAN, 5.5)
			effects.add(Effects.Kind.SPARK, at * Vector3(side * randf_range(0.9, 1.5), randf_range(0.3, 2.2), -2.4), move * 0.45 + at.basis.x * side * 3.0, 0.22, Vector2(0.06, 0.02), VIOLET, 16.0)
	if randf() < 0.45:
		if _style() == Style.A:
			effects.add(Effects.Kind.SMOKE, at * Vector3(randf_range(-1.2, 1.2), 0.4, 2.4), Vector3.UP * 1.4, 0.9, Vector2(0.5, 1.5), Color(0.30, 0.20, 0.36, 0.8), 1.0, 0.5)
			effects.add(Effects.Kind.SPARK, at * Vector3(randf_range(-1.0, 1.0), 1.0, -3.2), move * 0.6 + Vector3.UP * 4.0 + at.basis.x * randf_range(-6.0, 6.0), 0.4, Vector2(0.06, 0.02), GOLD, 8.0, 0.5, 1.0)
		else:
			effects.add(Effects.Kind.HOOP, at * Vector3(0.0, 1.2, -3.4), ahead * move.length() * 0.62, 0.34, Vector2(0.5, 2.5), CYAN if randf() < 0.6 else VIOLET)


func _on_stampede_hit(victim: Car) -> void:
	var at := (car.global_position + victim.global_position) * 0.5 + Vector3.UP
	audio.play("stampede_hit", at)
	shake.call(0.9)
	effects.crash(at, 1.0)
	effects.add(Effects.Kind.RING, Vector3(at.x, 0.12, at.z), Vector3.ZERO, 0.5, Vector2(1.0, 9.0), _main_color())
	effects.add(Effects.Kind.FLASH, at, Vector3.ZERO, 0.18, Vector2(3.0, 5.5), _main_color())
	if _style() == Style.A:
		for i in 8:
			effects.add(Effects.Kind.FIRE, at, Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 8.0) * 8.0 + Vector3.UP * randf_range(1.0, 5.0), 0.55, Vector2(0.7, 1.5), Color.WHITE, 1.0, 2.5)
	else:
		for i in 3:
			effects.add(Effects.Kind.HOOP, at, -car.global_transform.basis.z * (4.0 + i * 7.0), 0.5, Vector2(0.8, 3.4 + i), CYAN if i % 2 == 0 else VIOLET)


func _on_sting(from: Vector3, to: Vector3, victim: Car) -> void:
	audio.play("shock", from)
	shake.call(0.5)
	_bolt_from = from
	_bolt_to = to
	_bolts = 7 if _style() == Style.A else 1
	_arc_wait = 0.0
	var color := _main_color()
	effects.add(Effects.Kind.FLASH, from, car.linear_velocity, 0.2, Vector2(1.6, 2.6), color)
	effects.add(Effects.Kind.FLASH, to, Vector3.ZERO, 0.24, Vector2(2.2, 3.8), color)
	effects.add(Effects.Kind.RING, Vector3(to.x, 0.12, to.z), Vector3.ZERO, 0.5, Vector2(0.5, 5.0), color)
	if _style() == Style.B:
		var path := to - from
		effects.add(Effects.Kind.SPARK, from + path * 0.1, path * 5.0, 0.17, Vector2(0.42, 0.42), ACID, 7.0)
		for i in 9:
			effects.add(Effects.Kind.SMOKE, to, Vector3(randf_range(-4.0, 4.0), randf_range(0.5, 5.0), randf_range(-4.0, 4.0)), randf_range(0.8, 1.6), Vector2(0.4, 1.5), Color(0.42, 0.78, 0.14, 0.85), 1.0, 2.0)
		for i in 14:
			effects.add(Effects.Kind.SPARK, to, Vector3(randf_range(-8.0, 8.0), randf_range(2.0, 9.0), randf_range(-8.0, 8.0)), 0.7, Vector2(0.09, 0.04), ACID, 2.5, 0.5, 1.0)
	elif victim:
		effects.crash(to, 0.6)


func _draw_bolts(delta: float) -> void:
	_arc_wait -= delta
	if _bolts <= 0 or _arc_wait > 0.0 or _style() == Style.B:
		return
	_bolts -= 1
	_arc_wait = 0.05
	var from := car.global_transform * ShockSting.TAIL_TIP
	effects.lightning(from, _bolt_to, CYAN, 0.13, 0.07, 1.1)
	effects.lightning(from, _bolt_to, Color(0.75, 0.85, 1.0), 0.05, 0.09, 1.7)


## Every car that is switched off crackles, no matter who did it.
func _draw_shock(_delta: float) -> void:
	if car.shocked <= 0.0 or randf() > 0.5:
		return
	var at := car.global_transform
	# From one side of the body to a point above the roof, so the car does not hide it.
	var a := at * Vector3(1.45 * (1.0 if randf() < 0.5 else -1.0), randf_range(0.5, 1.6), randf_range(-2.2, 2.2))
	var b := at * Vector3(randf_range(-0.8, 0.8), randf_range(2.0, 2.6), randf_range(-1.6, 1.6))
	if styles["shock_sting"] == Style.A:
		effects.lightning(a, b, CYAN, 0.12, 0.12, 0.9)
		effects.add(Effects.Kind.FLASH, a, car.linear_velocity, 0.10, Vector2(0.6, 0.95), CYAN)
	else:
		effects.add(Effects.Kind.SMOKE, a, Vector3.UP * 1.8, 0.7, Vector2(0.15, 0.6), Color(0.45, 0.85, 0.15, 0.8), 1.0, 0.6)
		effects.add(Effects.Kind.SPARK, b, Vector3(0.0, 1.0, 0.0), 0.5, Vector2(0.07, 0.03), ACID, 2.0, 0.2, 1.0)
