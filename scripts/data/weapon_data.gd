class_name WeaponData
extends Resource
## Every number that describes a weapon. See docs/SCHEMA.md, section 2.3.

const NEAR_BLEND := 8.0

@export var id: String = ""
@export var display_name: String = ""

@export_group("Damage")
@export var damage: float = 2.0
@export_range(1, 20) var pellets: int = 1
@export var fire_rate: float = 8.0
@export var max_range: float = 60.0
## Damage starts to drop at this distance, down to falloff_min at max_range.
@export var falloff_start: float = 60.0
@export_range(0.0, 1.0) var falloff_min: float = 1.0
## Closer than this a long weapon only does near_share of its damage. 8 metres further it does all of it.
@export var near_range: float = 0.0
@export_range(0.0, 1.0) var near_share: float = 1.0
@export var spread_degrees: float = 0.7

@export_group("Look and sound")
## A name from data/combat_sounds.json.
@export var sound: String = "shot"
@export var shot_color: Color = Color(1.0, 0.70, 0.18)
@export var tracer_width: float = 0.05
## A line of light that stays in the air for a moment, instead of a flying bullet.
@export var beam: bool = false
@export var flash_size: float = 1.0
## Radius of the mark a bullet leaves, in metres.
@export var mark_size: float = 0.12
@export var burns: bool = false  ## Energy leaves burns instead of holes.
@export var throws_casings: bool = true

@export_group("Heat in seconds")
## How long the gun fires without a break before it overheats. Every shot adds its part.
@export var heat_limit: float = 4.0
@export var cooldown: float = 2.0

@export_group("Aiming in degrees")
## How far the gun turns away from the front of the car, to each side.
@export var aim_limit: float = 30.0
@export var pitch_limit: float = 20.0
@export var turn_speed: float = 260.0


func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if id.is_empty():
		problems.append("id is empty")
	if damage <= 0.0 or fire_rate <= 0.0 or max_range <= 0.0:
		problems.append("damage, fire_rate and max_range must be positive")
	if falloff_start > max_range:
		problems.append("falloff_start is beyond max_range")
	if near_range > 0.0 and near_range + NEAR_BLEND > falloff_start:
		problems.append("near_range is too close to falloff_start")
	if heat_limit <= 0.0 or cooldown <= 0.0:
		problems.append("heat times must be positive")
	if aim_limit <= 0.0 or aim_limit > 180.0:
		problems.append("aim_limit is out of range")
	return problems


func heat_per_shot() -> float:
	return 1.0 / (fire_rate * heat_limit)


func damage_at(distance: float) -> float:
	if distance < near_range + NEAR_BLEND and near_range > 0.0:
		return damage * lerpf(near_share, 1.0, clampf((distance - near_range) / NEAR_BLEND, 0.0, 1.0))
	if distance <= falloff_start or max_range <= falloff_start:
		return damage
	return damage * lerpf(1.0, falloff_min, clampf((distance - falloff_start) / (max_range - falloff_start), 0.0, 1.0))
