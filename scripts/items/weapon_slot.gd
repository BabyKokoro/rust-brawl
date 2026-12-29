class_name WeaponSlot
extends RefCounted
## The weapons a car has picked up. One of them is chosen, and the button fires that one.
## When every slot is taken, another weapon stays on its pad.

signal picked(kind: String)
signal launched(shot: Node3D)
signal switched
signal empty_click

const WALLS := 1

class Held:
	var kind: String
	var ammo: int

	func _init(item: String) -> void:
		kind = item
		ammo = int(Items.info(item)["gives"])

var car: Car
var held: Array[Held] = []  ## The chosen one comes first.
var target: Car = null  ## The car the missile seeker looks at.
var lock: float = 0.0  ## 0 to 1. At 1 the missile follows its target.

## The chosen weapon. An empty text when there is none.
var kind: String:
	get:
		return "" if held.is_empty() else held[0].kind
var ammo: int:
	get:
		return 0 if held.is_empty() else held[0].ammo

var _wait: float = 0.0
var _was_down: bool = false


func _init(owner_car: Car) -> void:
	car = owner_car


static func room() -> int:
	return int(Items.rule("slots"))


func is_empty() -> bool:
	return held.is_empty()


func is_full() -> bool:
	return held.size() >= room()


func has(item: String) -> bool:
	return held.any(func(one: Held) -> bool: return one.kind == item)


## The kind in a slot, or an empty text.
func kind_at(index: int) -> String:
	return held[index].kind if index < held.size() else ""


func clear() -> void:
	held.clear()
	_forget_target()


## Returns false when all slots are taken. Repair Kit and Turbo Cell always work at once.
func take(item: String) -> bool:
	if not Items.is_weapon(item):
		_use_now(item)
	elif is_full():
		return false
	else:
		held.append(Held.new(item))
	picked.emit(item)
	return true


## Chooses the next weapon. With one weapon nothing happens.
func switch_over() -> void:
	if held.size() < 2:
		return
	held.append(held.pop_front())
	_forget_target()
	switched.emit()


func update(delta: float) -> void:
	_wait = maxf(_wait - delta, 0.0)
	if car.input.next_item:
		switch_over()
	var pressed := car.input.fire_slot and not _was_down
	_was_down = car.input.fire_slot
	_seek(delta)
	if not pressed or _wait > 0.0:
		return
	if is_empty():
		empty_click.emit()
		return
	_launch()


func _use_now(item: String) -> void:
	var info := Items.info(item)
	if info.has("heals"):
		car.health.heal(info["heals"])
	if info.has("refills_turbo"):
		car.turbo.charge = maxf(car.turbo.charge, info["refills_turbo"])


func _launch() -> void:
	var shot: Node3D = Mine.new(car) if kind == "mine" else Missile.new(car, kind, target if lock >= 1.0 else null)
	held[0].ammo -= 1
	_wait = Items.rule("launch_gap")
	car.get_parent().add_child(shot)
	launched.emit(shot)
	if ammo <= 0:
		held.pop_front()
		_forget_target()


func _forget_target() -> void:
	target = null
	lock = 0.0


## The seeker needs a car near the crosshair, in sight, for a whole second.
func _seek(delta: float) -> void:
	if kind != "homing_missile" or car.shocked > 0.0:
		_forget_target()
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
