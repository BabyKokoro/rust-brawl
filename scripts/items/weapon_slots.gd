class_name WeaponSlots
extends RefCounted
## The two weapon slots of a car. One slot holds one kind of weapon with its ammunition.

signal picked(kind: String)
signal launched(shot: Node3D)
signal empty_click

class Slot:
	var kind: String = ""
	var ammo: int = 0

const WALLS := 1

var car: Car
var slots: Array[Slot] = []
var active: int = 0
var target: Car = null  ## The car the missile seeker looks at.
var lock: float = 0.0  ## 0 to 1. At 1 the missile follows its target.

var _wait: float = 0.0
var _held: Dictionary = {}


func _init(owner_car: Car) -> void:
	car = owner_car
	for i in int(Items.rule("slots")):
		slots.append(Slot.new())


func current() -> Slot:
	return slots[active]


func clear() -> void:
	for slot in slots:
		slot.kind = ""
		slot.ammo = 0
	active = 0
	target = null
	lock = 0.0


## Returns false when there is no room for this weapon.
func take(kind: String, ammo: int = 0) -> bool:
	if not Items.is_weapon(kind):
		_use_now(kind)
		picked.emit(kind)
		return true
	var info := Items.info(kind)
	var extra: int = ammo if ammo > 0 else int(info["gives"])
	var chosen: Slot = null
	for slot in slots:
		if slot.kind == kind:
			if slot.ammo >= int(info["most"]):
				return false
			chosen = slot
	if chosen == null:
		for slot in slots:
			if slot.kind.is_empty():
				chosen = slot
				break
	if chosen == null:
		return false
	if current().kind.is_empty():
		active = slots.find(chosen)
	chosen.kind = kind
	chosen.ammo = mini(chosen.ammo + extra, int(info["most"]))
	picked.emit(kind)
	return true


## True when picking this up needs the swap key.
func needs_swap(kind: String) -> bool:
	return Items.is_weapon(kind) and slots.all(func(slot: Slot) -> bool: return not slot.kind.is_empty() and slot.kind != kind)


## Puts the new weapon into the active slot and returns the old kind and its ammunition.
func swap(kind: String, ammo: int = 0) -> Array:
	var slot := current()
	var old := [slot.kind, slot.ammo]
	slot.kind = kind
	slot.ammo = ammo if ammo > 0 else int(Items.info(kind)["gives"])
	lock = 0.0
	picked.emit(kind)
	return old


func update(delta: float) -> void:
	_wait = maxf(_wait - delta, 0.0)
	if _pressed(&"switch", car.input.switch_slot):
		_switch()
	var wants := _pressed(&"fire", car.input.fire_slot)
	_seek(delta)
	if not wants or _wait > 0.0:
		return
	if current().kind.is_empty():
		empty_click.emit()
		return
	_launch()


func _use_now(kind: String) -> void:
	var info := Items.info(kind)
	if info.has("heals"):
		car.health.heal(info["heals"])
	if info.has("refills_turbo"):
		car.turbo.charge = maxf(car.turbo.charge, info["refills_turbo"])


func _pressed(key: StringName, down: bool) -> bool:
	var before: bool = _held.get(key, false)
	_held[key] = down
	return down and not before


func _switch() -> void:
	for i in range(1, slots.size()):
		var next := (active + i) % slots.size()
		if not slots[next].kind.is_empty():
			active = next
			lock = 0.0
			return


func _launch() -> void:
	var slot := current()
	var shot: Node3D = Mine.new(car) if slot.kind == "mine" else Missile.new(car, slot.kind, target if lock >= 1.0 else null)
	slot.ammo -= 1
	_wait = Items.rule("launch_gap")
	car.get_parent().add_child(shot)
	launched.emit(shot)
	if slot.ammo <= 0:
		slot.kind = ""
		slot.ammo = 0
		lock = 0.0
		_switch()


## The seeker needs a car near the crosshair, in sight, for a whole second.
func _seek(delta: float) -> void:
	if current().kind != "homing_missile" or car.shocked > 0.0:
		target = null
		lock = 0.0
		return
	var info := Items.info("homing_missile")
	var found := _find_target(info)
	if found != target:
		target = found
		lock = 0.0
	if target:
		lock = minf(lock + delta / float(info["lock_time"]), 1.0)


func _find_target(info: Dictionary) -> Car:
	var from := car.gun.pivot()
	var aim := car.gun.direction()
	var limit := deg_to_rad(info["lock_angle"])
	var best: Car = null
	var best_angle := limit
	for other: Car in car.get_tree().get_nodes_in_group(&"cars"):
		if other == car or not other.health.alive:
			continue
		var offset := other.global_position + Vector3.UP - from
		if offset.length() > float(info["lock_range"]):
			continue
		# The present target is kept a little longer, so the lock does not jump between two cars.
		var angle := aim.angle_to(offset) * (0.7 if other == target else 1.0)
		if angle < best_angle and _can_see(from, other):
			best = other
			best_angle = angle
	return best


func _can_see(from: Vector3, other: Car) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, other.global_position + Vector3.UP * 1.2, WALLS)
	return car.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
