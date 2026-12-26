class_name BotDodge
extends RefCounted
## Gets out of the way of things a player can see too: missiles, mines, venom, a charging IRONHORN and the mark of Sky Strike.
## Every danger gets one chance, and the difficulty decides how often it is noticed in time.

const DODGE_TIME := 0.9
const MINE_RANGE := 15.0
const CHARGE_RANGE := 34.0
const EASY_TO_SEE := 1.6  ## A glowing, roaring IRONHORN is noticed more often.

var _car: Car
var _chance: float
var _mine_care: float
var _senses: BotSenses
var _pilot: Pilot
var _reaction: float
var _noticed: Dictionary = {}  ## Instance id to whether it reacts.
var _wait: float = 0.0
var _left: float = 0.0
var _side: float = 1.0


func _init(car: Car, info: Dictionary, level: Dictionary, senses: BotSenses, pilot: Pilot, reaction: float) -> void:
	_car = car
	_chance = level["dodge_chance"]
	_mine_care = info["mine_care"]
	_senses = senses
	_pilot = pilot
	_reaction = reaction


## Runs a few times per second.
func look_around() -> void:
	if _left > 0.0:
		return
	var tree := _car.get_tree()
	for missile: Missile in tree.get_nodes_in_group(&"missiles"):
		if missile.is_after(_car) and missile.global_position.distance_to(_car.global_position) < 55.0 and _reacts_to(missile, _chance):
			_start(_free_side(missile.global_position))
			return
	for sighting in _senses.visible_rivals():
		if _charges_at_me(sighting.car):
			if _reacts_to(sighting.car, _chance * EASY_TO_SEE):
				_start(_free_side(sighting.place))
				return
		else:
			_noticed.erase(sighting.car.get_instance_id())
	for danger: Node3D in tree.get_nodes_in_group(&"ground_dangers"):
		var reach: float = danger.get(&"radius") + 3.0
		if danger.get(&"_owner_car") != _car and danger.global_position.distance_to(_car.global_position) < reach and _reacts_to(danger, _chance):
			_start(_free_side(danger.global_position))
			return
	for mine: Mine in tree.get_nodes_in_group(&"mines"):
		var offset := mine.global_position - _car.global_position
		if offset.length() > MINE_RANGE or absf(BotMoves.angle_to(_car, mine.global_position)) > 0.4:
			continue
		if _senses.can_see(mine.global_position + Vector3.UP * 0.4) and _reacts_to(mine, (0.35 + _chance * 0.65) * _mine_care):
			_start(-signf(BotMoves.angle_to(_car, mine.global_position) + 0.001))
			_left = 0.45
			return


func update(input: DriverInput, delta: float) -> void:
	if _left <= 0.0:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_left -= delta
	# Never into a wall or the water.
	if _pilot.mode == Pilot.Mode.BACK or _pilot.room_to_side(_car, _side * 0.7, 12.0) < 9.0:
		return
	input.throttle = 1.0
	input.steer = _side
	input.brake = false
	input.turbo = true


## IRONHORN glows before it charges, so there is a moment to turn away.
func _charges_at_me(other: Car) -> bool:
	if not other.ability is Stampede or other.ability.state == Ability.State.CHARGING:
		return false
	var offset := _car.global_position - other.global_position
	return offset.length() < CHARGE_RANGE and (-other.global_transform.basis.z).angle_to(offset) < 0.35


func _start(side: float) -> void:
	_side = side
	_wait = _reaction
	_left = DODGE_TIME


func _reacts_to(danger: Node3D, chance: float) -> bool:
	var key := danger.get_instance_id()
	if not _noticed.has(key):
		if _noticed.size() > 60:
			_noticed.clear()
		_noticed[key] = randf() < chance
		return _noticed[key]
	return false


## The side with more room. A little away from the danger.
func _free_side(from: Vector3) -> float:
	var left := _pilot.room_to_side(_car, -0.8, 16.0)
	var right := _pilot.room_to_side(_car, 0.8, 16.0)
	if absf(left - right) < 3.0:
		return -signf(BotMoves.angle_to(_car, from) + 0.001)
	return -1.0 if left > right else 1.0
