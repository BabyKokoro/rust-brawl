class_name CarHealth
extends RefCounted
## HP and armor of one car.

signal damaged(amount: float, attacker: Car)
signal destroyed(attacker: Car)

var hp: float = 100.0
var max_hp: float = 100.0
var armor: float = 0.0
var alive: bool = true
var protection: float = 0.0  ## Seconds without damage after a respawn.
var since_attack: float = INF
var immortal: bool = false
var front_guard: float = 1.0  ## Share of the damage from the front that still counts.
var bullet_guard: float = 1.0  ## Share of the bullet damage that still gets through.
var car: Car
var wrecked_by: Car = null
var _attacker: Car
var _since_attacker: float = INF


func _init(data: CarData) -> void:
	max_hp = data.max_hp
	armor = data.armor
	hp = max_hp


func reset(protected_for: float = 0.0) -> void:
	hp = max_hp
	alive = true
	since_attack = INF
	_since_attacker = INF
	front_guard = 1.0
	bullet_guard = 1.0
	protection = protected_for


## Some modes give every car more HP.
func scale_to(factor: float, data: CarData) -> void:
	max_hp = data.max_hp * factor
	hp = max_hp


func update(delta: float) -> void:
	since_attack += delta
	_since_attacker += delta
	protection = maxf(protection - delta, 0.0)


func ratio() -> float:
	return hp / max_hp


func recently_attacked() -> bool:
	return since_attack < Rules.combat("recent_attack")


## Returns the damage that got through the armor.
func take(amount: float, attacker: Car) -> float:
	if not alive or protection > 0.0 or amount <= 0.0:
		return 0.0
	if front_guard < 1.0 and car and attacker and _is_in_front(attacker):
		amount *= front_guard
	var dealt := minf(amount * (1.0 - armor), hp)
	since_attack = 0.0
	if attacker:
		_attacker = attacker
		_since_attacker = 0.0
	if not immortal:
		hp -= dealt
	damaged.emit(dealt, attacker)
	if hp <= 0.001:
		hp = 0.0
		alive = false
		wrecked_by = attacker
		destroyed.emit(attacker)
	return dealt


func heal(amount: float) -> void:
	hp = minf(hp + amount, max_hp)


## The car that attacked shortly before, or null.
func last_attacker() -> Car:
	return _attacker if is_instance_valid(_attacker) and _since_attacker < Rules.combat("credit_time") else null


func _is_in_front(attacker: Car) -> bool:
	var offset := (attacker.global_position - car.global_position).normalized()
	return offset.dot(-car.global_transform.basis.z) > 0.5


## Damage of a crash, before armor. Speed is how fast the cars close in on each other.
static func ram_damage(closing_kmh: float, share: float, multiplier: float) -> float:
	var damage := (closing_kmh - Rules.combat("ram_min_speed_kmh")) * Rules.combat("ram_factor") * multiplier
	return clampf(damage, 0.0, Rules.combat("ram_max_damage")) * clampf(share, 0.0, 1.0)
