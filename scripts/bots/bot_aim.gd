class_name BotAim
extends RefCounted
## Points and fires the gun with human faults: it needs time to react, and part of its shots go wide.
## The accuracy in data/bots.json is about the share of shots that would hit an easy target.

const CHEST := Vector3(0.0, 0.95, 0.0)
const HIT_SPREAD := 0.35
const MISS_FROM := 2.9
const MISS_TO := 4.6
const REST_HEAT := 0.75
const REST_UNTIL := 0.35

var accuracy: float
var reaction: float
var tactics: int
var lead_speed: float = 0.0  ## Metres per second of a slower weapon it wants to fire. 0 is the gun.
var spot := Vector3.INF  ## Aims at this place instead, for Sky Strike.

var _car: Car
var _reach: float
var _target: Car = null
var _ready_in: float = 0.0
var _step: float = 0.0
var _error := Vector3.ZERO
var _resting: bool = false
var _is_slow: bool  ## A gun with a long pause between two shots gets a new aim for every shot.


func _init(car: Car, info: Dictionary, level: Dictionary) -> void:
	_car = car
	_is_slow = car.data.weapon.fire_rate < 2.0
	if _is_slow:
		car.gun.fired.connect(func(_from: Vector3, _to: Vector3, _hit: Dictionary) -> void: _step = 0.0)
	tactics = int(level["tactics_level"])
	reaction = float(info["reaction_time"]) * float(level["reaction_multiplier"])
	# It does not waste shots from far outside the distance it likes.
	_reach = minf(car.data.weapon.max_range, float(info["range_max"]) * 1.2)
	accuracy = clampf(float(info["accuracy"]) + float(level["accuracy_bonus"]), Bots.rule("min_accuracy"), Bots.rule("max_accuracy"))


func is_ready() -> bool:
	return _ready_in <= 0.0


func update(input: DriverInput, sighting: BotSenses.Sighting, delta: float) -> void:
	if spot != Vector3.INF:
		input.aiming = true
		input.aim_point = spot
		return
	if sighting == null or sighting.age > 0.5:
		_target = null
		return
	if sighting.car != _target:
		_target = sighting.car
		_ready_in = reaction
		_step = 0.0
	_ready_in = maxf(_ready_in - delta, 0.0)
	_step -= delta
	if _step <= 0.0:
		_step = INF if _is_slow else Bots.rule("aim_step")
		_error = _pick_error()
	var from := _car.gun.pivot()
	var place := sighting.guess()
	if lead_speed > 0.0:
		place = sighting.guess(from.distance_to(place) / lead_speed)
	var side := (place - from).cross(Vector3.UP).normalized()
	var point := place + CHEST + side * _error.x + Vector3.UP * _error.y
	input.aiming = true
	input.aim_point = point
	_resting = tactics > 0 and _car.gun.heat > (REST_UNTIL if _resting else REST_HEAT)
	input.fire = is_ready() and not _resting and lead_speed == 0.0 and _is_on(point, from)


func _is_on(point: Vector3, from: Vector3) -> bool:
	var offset := point - from
	var weapon := _car.data.weapon
	return offset.length() < _reach and _car.gun.direction().angle_to(offset) < deg_to_rad(weapon.spread_degrees) + 0.7 / maxf(offset.length(), 8.0)


## Most of a miss goes to the side, like the shots of a player who follows too late.
func _pick_error() -> Vector3:
	if randf() < accuracy:
		return Vector3(randf_range(-HIT_SPREAD, HIT_SPREAD), randf_range(-0.2, 0.3), 0.0)
	return Vector3(randf_range(MISS_FROM, MISS_TO) * (1.0 if randf() < 0.5 else -1.0), randf_range(-0.3, 0.8), 0.0)
