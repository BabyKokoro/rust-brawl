class_name CarData
extends Resource
## Every number that describes a car. See docs/SCHEMA.md, section 2.2.

@export var id: String = ""
@export var display_name: String = ""
@export var class_id: String = ""

## What the class of this car does better than the others, for the garage.
@export var perk_title: String = ""
@export var perk_text: String = ""

@export_group("Combat")
@export_range(1, 500) var max_hp: int = 100
@export_range(0.0, 0.5) var armor: float = 0.0
@export var ram_multiplier: float = 1.0
## Extra damage against the back of another car. 0.4 means 40 percent.
@export var rear_bonus: float = 0.0
@export var weapon: WeaponData
@export var ability_id: String = ""
@export var ability_charge_multiplier: float = 1.0

## Paint that flies off when the car is hit.
@export var chip_color: Color = Color(0.62, 0.64, 0.80)

@export_group("Speed in km/h")
@export var top_speed: float = 110.0
@export var turbo_speed: float = 145.0
@export var reverse_speed: float = 40.0

@export_group("Driving")
@export_range(1, 5) var handling: int = 3
@export var mass: float = 1400.0
## Metres per second squared at a standstill.
@export var acceleration: float = 13.0
@export var turbo_acceleration: float = 24.0
@export var brake_deceleration: float = 26.0
@export var coast_deceleration: float = 4.0
## The handbrake, straight ahead and while turning into a drift.
@export var handbrake_deceleration: float = 15.0
@export var drift_deceleration: float = 7.0
## Gas during a drift keeps more of the speed, but never adds any.
@export var drift_gas_deceleration: float = 3.5
## Turning speed in radians per second.
@export var turn_rate: float = 1.9
## How quickly sideways sliding stops. Higher means more grip.
@export var grip: float = 7.0
@export var drift_grip: float = 1.7
## How much of a slide turns into forward speed while the gas is held, 0 to 1.
@export var drift_carry: float = 0.8
@export var drift_turn_multiplier: float = 1.45

@export_group("Turbo in seconds")
@export var turbo_duration: float = 3.0
@export var turbo_recharge: float = 8.0
@export var turbo_drift_multiplier: float = 2.0

@export_group("Body")
@export var wheel_radius: float = 0.62
@export var wheel_base_half: float = 1.28
@export var track_half: float = 0.98
@export var collision_size: Vector3 = Vector3(1.9, 0.8, 4.1)
## The box that bullets hit, standing on the ground.
@export var hit_size: Vector3 = Vector3(2.4, 1.75, 4.6)
@export var body_scene: PackedScene
@export var wheel_scene: PackedScene
@export var body_texture: Texture2D
@export var wheel_texture: Texture2D
## The gun turns around this point on the roof.
@export var gun_pivot: Vector3 = Vector3(0.0, 1.6, 0.0)
@export var gun_scene: PackedScene
@export var gun_texture: Texture2D
## Where bullets leave the gun, seen from its pivot. X is used for both sides.
@export var gun_muzzle: Vector3 = Vector3(0.106, 0.30, -1.62)

@export_group("Exhaust")
@export var exhaust_scene: PackedScene
@export var exhaust_texture: Texture2D
## The openings of the pipes and where they point. Printed by tools/blender/cars.py.
@export var exhaust_tips: PackedVector3Array
@export var exhaust_aims: PackedVector3Array
@export var exhaust_radius: float = 0.1

@export_group("Different front wheels")
@export var front_wheel_scene: PackedScene
@export var front_wheel_texture: Texture2D
@export var front_wheel_radius: float = 0.0
@export var front_track_half: float = 0.0

@export_group("Tail")
@export var tail_scene: PackedScene
@export var tail_texture: Texture2D
@export var tail_pivot: Vector3 = Vector3.ZERO


func wheel_radius_at(index: int) -> float:
	return front_wheel_radius if index < 2 and front_wheel_radius > 0.0 else wheel_radius


## The middle of a wheel. 0 and 1 are in front, 0 and 2 are on the left.
func wheel_place(index: int) -> Vector3:
	var side := -1.0 if index % 2 == 0 else 1.0
	var track := front_track_half if index < 2 and front_track_half > 0.0 else track_half
	return Vector3(side * track, wheel_radius_at(index), -wheel_base_half if index < 2 else wheel_base_half)


## Returns a list of problems. An empty list means the data is valid.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if id.is_empty():
		problems.append("id is empty")
	if max_hp < 1 or max_hp > 500:
		problems.append("max_hp is out of range")
	if armor < 0.0 or armor > 0.5:
		problems.append("armor is out of range")
	if top_speed <= 0.0:
		problems.append("top_speed must be positive")
	if turbo_speed <= top_speed:
		problems.append("turbo_speed must be above top_speed")
	if handling < 1 or handling > 5:
		problems.append("handling is out of range")
	if turbo_duration <= 0.0 or turbo_recharge <= 0.0:
		problems.append("turbo times must be positive")
	if body_scene == null or wheel_scene == null:
		problems.append("models are missing")
	if exhaust_scene == null or exhaust_tips.is_empty() or exhaust_tips.size() != exhaust_aims.size():
		problems.append("exhaust is missing")
	if weapon == null or gun_scene == null:
		problems.append("weapon is missing")
	return problems
