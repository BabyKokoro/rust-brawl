class_name AbilityView
extends RefCounted
## The look and sound of the special moves.
## Bullet Storm keeps three styles until the owner picks one.

enum Storm { THUNDER, WHIRLWIND, TWISTER }

const ICE := Color(0.62, 0.80, 1.0)
const SAND := Color(1.0, 0.80, 0.55)
const GOLD := Color(1.0, 0.78, 0.25)
const CYAN := Color(0.25, 0.92, 1.0)
const VIOLET := Color(0.62, 0.42, 1.0)
const ACID := Color(0.62, 1.0, 0.18)

static var storm_style: int = Storm.THUNDER

var car: Car
var effects: Effects
var audio: CombatAudio
var shake: Callable

var _wait: float = 0.0
var _shots: int = 0
var _turn: float = 0.0
var _strike_wait: float = 0.0
var _storm_from := Vector3.ZERO
var _storm_to := Vector3.ZERO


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
		return ACID
	if car.ability is Stampede:
		return CYAN
	return [ICE, GOLD, SAND][storm_style]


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
			_draw_storm(delta)
		elif car.ability is Stampede:
			_draw_stampede()
	_draw_poison()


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
	var length := path.length()
	var ahead := path.normalized()
	var move := car.linear_velocity
	var stretch := minf(length * 0.3, 5.0)
	var color := _main_color()
	effects.add(Effects.Kind.SPARK, from + ahead, ahead * 170.0, length * 0.9 / 170.0, Vector2(0.13, 0.11), color if storm_style == Storm.THUNDER else GOLD, stretch / 0.13)
	effects.add(Effects.Kind.FLASH, from + ahead * 0.4, move, 0.07, Vector2(0.9, 1.3), color)
	match storm_style:
		Storm.THUNDER:
			# Every third bullet drags a bolt along.
			if _shots % 3 == 0:
				effects.lightning(from, to, ICE, 0.05, 0.07, 0.5)
		Storm.WHIRLWIND:
			effects.add(Effects.Kind.FIRE, from + ahead * 0.5, move + ahead * 9.0, 0.12, Vector2(0.3, 0.7), Color.WHITE)
		Storm.TWISTER:
			_storm_from = from
			_storm_to = to


## A lying whirlwind: dust and wind spin around the path of the bullets, wider towards the target.
func _draw_twister() -> void:
	var path := _storm_to - _storm_from
	var length := path.length()
	var ahead := path.normalized()
	var side := ahead.cross(Vector3.UP).normalized()
	var above := side.cross(ahead)
	for arm in 2:
		var along := 0.6 + randf() * 0.8
		while along < length:
			var angle := along * 0.62 - _turn * 9.0 + arm * PI
			var radius := 0.25 + along * 0.068
			var out := side * cos(angle) + above * sin(angle)
			var turning := (side * sin(angle) - above * cos(angle)) * radius * 9.0
			var size := 0.24 + along * 0.034
			var light := 0.82 + 0.18 * sin(angle)
			effects.add(Effects.Kind.SMOKE, _storm_from + ahead * along + out * radius, turning + ahead * 5.0, 0.26, Vector2(size, size * 1.25), Color(1.0 * light, 0.66 * light, 0.60 * light, 0.92))
			along += 0.7 + along * 0.045
	for i in 7:
		var along := randf_range(1.0, length)
		var angle := randf() * TAU
		var radius := 0.35 + along * 0.085
		var out := side * cos(angle) + above * sin(angle)
		var turning := (side * sin(angle) - above * cos(angle)) * radius * 13.0
		effects.add(Effects.Kind.SPARK, _storm_from + ahead * along + out * radius, turning + ahead * 9.0, 0.14, Vector2(0.05, 0.03), Color.WHITE, 14.0 + along * 0.5)


func storm_impact(at: Vector3, normal: Vector3) -> void:
	match storm_style:
		Storm.THUNDER:
			effects.add(Effects.Kind.FLASH, at + normal * 0.2, Vector3.ZERO, 0.1, Vector2(0.7, 1.2), ICE)
			if _shots % 2 == 0:
				effects.lightning(at, at + normal * 1.2 + Vector3(randf_range(-1.6, 1.6), randf_range(0.2, 1.8), randf_range(-1.6, 1.6)), ICE, 0.06, 0.12, 0.4)
		Storm.WHIRLWIND:
			effects.add(Effects.Kind.FLASH, at + normal * 0.2, Vector3.ZERO, 0.1, Vector2(0.6, 1.0), GOLD)
			for i in 2:
				effects.add(Effects.Kind.CASE, at + normal * 0.1, normal * 5.0 + Vector3(randf_range(-5.0, 5.0), randf_range(1.0, 6.0), randf_range(-5.0, 5.0)), 0.5, Vector2(0.08, 0.08), GOLD, 2.6, 0.4, 1.0)
		Storm.TWISTER:
			effects.add(Effects.Kind.FLASH, at + normal * 0.2, Vector3.ZERO, 0.1, Vector2(0.6, 1.0), GOLD)
			effects.add(Effects.Kind.SMOKE, at + normal * 0.3, normal * 2.0 + Vector3.UP * 1.5, 0.5, Vector2(0.25, 0.9), Color(0.80, 0.56, 0.55, 0.6), 1.0, 1.0)


func _draw_storm(delta: float) -> void:
	_turn += delta
	_strike_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.03
	shake.call(0.14)
	if storm_style == Storm.THUNDER:
		_draw_cloud()
	elif storm_style == Storm.WHIRLWIND:
		_draw_whirlwind()
	elif _shots > 0:
		_wait = 0.06
		_draw_twister()


## A dark cloud turns above the car, throws rain and strikes the gun again and again.
func _draw_cloud() -> void:
	var middle := car.global_position + Vector3.UP * 4.0
	var move := car.linear_velocity
	for i in 2:
		var angle := randf() * TAU
		var radius := sqrt(randf()) * 2.1
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var dark := randf_range(0.75, 1.25)
		effects.add(Effects.Kind.SMOKE, middle + out * radius + Vector3.UP * randf_range(-0.2, 0.5), move + out.cross(Vector3.UP) * 3.0, 0.65, Vector2(0.75, 1.25), Color(0.24 * dark, 0.20 * dark, 0.42 * dark, 0.95))
	for i in 2:
		var spot := Vector3(randf_range(-2.4, 2.4), randf_range(-0.6, -0.2), randf_range(-2.4, 2.4))
		effects.add(Effects.Kind.SPARK, middle + spot, move + Vector3(1.5, -17.0, 0.0), 0.2, Vector2(0.025, 0.02), Color(0.55, 0.72, 1.0, 0.6), 16.0)
	if _strike_wait <= 0.0:
		_strike_wait = randf_range(0.14, 0.3)
		var from := middle + Vector3(randf_range(-1.6, 1.6), -0.3, randf_range(-1.6, 1.6))
		effects.lightning(from, _source() - Vector3.UP * 0.2, ICE, 0.10, 0.10, 0.7)
		effects.add(Effects.Kind.FLASH, from, move, 0.12, Vector2(1.4, 2.2), ICE)


## Bullets race around the car in a funnel that opens towards the sky.
func _draw_whirlwind() -> void:
	var move := car.linear_velocity
	_wait = 0.05
	for arm in 4:
		for level in 7:
			var height := 0.2 + level * 0.52
			var radius := 2.0 + height * 0.40
			var angle := -_turn * 8.0 + arm * TAU / 4.0 + height * 0.8
			var out := Vector3(cos(angle), 0.0, sin(angle))
			var at := car.global_position + out * radius + Vector3.UP * height
			var turning := out.cross(Vector3.DOWN) * -radius * 8.0
			effects.add(Effects.Kind.CASE, at, move + turning, 0.055, Vector2(0.10, 0.10), GOLD, 2.6)
			if level % 2 == 0:
				effects.add(Effects.Kind.SPARK, at - turning * 0.06, move + turning, 0.09, Vector2(0.035, 0.02), Color(1.0, 0.72, 0.25, 0.6), 18.0)
	var angle := randf() * TAU
	var out := Vector3(cos(angle), 0.0, sin(angle))
	effects.add(Effects.Kind.SMOKE, car.global_position + out * 2.1 + Vector3.UP * 0.2, move + out.cross(Vector3.UP) * 7.0 + Vector3.UP, 0.4, Vector2(0.25, 0.8), Color(0.62, 0.45, 0.62, 0.5), 1.0, 1.0)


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
	effects.add(Effects.Kind.RING, Vector3(at.x, 0.12, at.z), Vector3.ZERO, 0.5, Vector2(1.0, 9.0), _main_color())
	effects.add(Effects.Kind.FLASH, at, Vector3.ZERO, 0.18, Vector2(3.0, 5.5), _main_color())
	for i in 3:
		effects.add(Effects.Kind.HOOP, at, -car.global_transform.basis.z * (4.0 + i * 7.0), 0.5, Vector2(0.8, 3.4 + i), CYAN if i % 2 == 0 else VIOLET)


func _on_sting(from: Vector3, to: Vector3, victim: Car) -> void:
	audio.play("shock", from)
	var carried := victim.linear_velocity if victim else Vector3.ZERO
	shake.call(0.5)
	var path := to - from
	effects.add(Effects.Kind.FLASH, from, car.linear_velocity, 0.2, Vector2(1.6, 2.6), ACID)
	effects.add(Effects.Kind.FLASH, to, Vector3.ZERO, 0.24, Vector2(2.2, 3.8), ACID)
	effects.add(Effects.Kind.RING, Vector3(to.x, 0.12, to.z), Vector3.ZERO, 0.5, Vector2(0.5, 5.0), ACID)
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
