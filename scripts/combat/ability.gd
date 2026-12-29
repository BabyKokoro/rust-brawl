class_name Ability
extends RefCounted
## The special move of a car: a meter, a short warning and then the move itself.

signal warned  ## The warning starts. Other drivers can still react.
signal started
signal ended

enum State { CHARGING, WARNING, ACTIVE }

var car: Car
var rules: Dictionary = {}
var charge: float = 0.0
var state: State = State.CHARGING
var time: float = 0.0  ## Seconds in the current state.

var _shared: Dictionary = {}
var _released: bool = true


static func create(id: String, owner_car: Car) -> Ability:
	var made: Ability
	match id:
		"bullet_storm": made = BulletStorm.new()
		"stampede": made = Stampede.new()
		"venom_sting": made = VenomSting.new()
		"sky_strike": made = SkyStrike.new()
		_: return null
	made.car = owner_car
	made._shared = Rules.read("abilities")
	made.rules = made._shared[id]
	return made


func reset() -> void:
	if state != State.CHARGING:
		_finish()
	charge = 0.0


func is_active() -> bool:
	return state == State.ACTIVE


func is_ready() -> bool:
	return state == State.CHARGING and charge >= 1.0


## How full its meter is. While the move runs, what is left of it.
func part() -> float:
	if state == State.CHARGING:
		return charge
	return 1.0 - time / float(rules["duration"]) if is_active() else 1.0


func on_damage_dealt(amount: float) -> void:
	_fill(amount * _shared["charge_per_damage_dealt"])


func on_damage_taken(amount: float) -> void:
	_fill(amount * _shared["charge_per_damage_taken"])


func _fill(amount: float) -> void:
	if state == State.CHARGING:
		charge = clampf(charge + amount * car.data.ability_charge_multiplier, 0.0, 1.0)


func update(delta: float) -> void:
	time += delta
	_released = _released or not car.input.ability
	match state:
		State.CHARGING:
			_fill(_shared["charge_per_second"] * delta)
			if car.input.ability and _released and is_ready() and car.shocked <= 0.0:
				_released = false
				charge = 0.0
				_on_triggered()
				_enter(State.WARNING)
				warned.emit()
		State.WARNING:
			if time >= _shared["warning"]:
				_enter(State.ACTIVE)
				_begin()
				started.emit()
		State.ACTIVE:
			_run(delta)
			if time >= rules["duration"]:
				_finish()


func _enter(next: State) -> void:
	state = next
	time = 0.0


func _finish() -> void:
	var was_active := state == State.ACTIVE
	_enter(State.CHARGING)
	if was_active:
		_stop()
		ended.emit()


## Every other living car within reach of a place.
func _cars_near(at: Vector3, radius: float) -> Array[Car]:
	var near: Array[Car] = []
	for other: Car in car.get_tree().get_nodes_in_group(&"cars"):
		if other != car and other.health.alive and other.global_position.distance_to(at) <= radius:
			near.append(other)
	return near


## The button was pressed, and the warning starts.
func _on_triggered() -> void:
	pass


func _begin() -> void:
	pass


func _run(_delta: float) -> void:
	pass


func _stop() -> void:
	pass
