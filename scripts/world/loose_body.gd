class_name LooseBody
extends RigidBody3D
## A light prop that can be knocked over. It sleeps until something touches it.
## A tall prop, such as a street lamp, stands firm like a wall until a fast car topples it.

signal toppled(speed: float)
signal exploded(attacker: Car)

const WALL_LAYER := 1
const LOOSE_LAYER := 4
const FALLEN_LAYER := 16  ## Cars push it aside but never get caught on it.

var standing: bool = false
var topple_speed: float = 0.0  ## metres per second
var speed_kept: float = 1.0
var explodes: bool = false
var gone: bool = false  ## Blown up. It never comes back.

var _crash_speed: float = INF
var _home: Transform3D
var _layer: int = LOOSE_LAYER


func _init(info: Dictionary, at: Transform3D) -> void:
	var rules: Dictionary = info["loose"]
	var box: Array = info["box"][0]
	set_meta(&"surface", info["surface"])
	transform = at
	_home = at
	mass = rules["mass"]
	collision_layer = LOOSE_LAYER
	collision_mask = 7
	linear_damp = 0.25
	angular_damp = 0.9
	var material := PhysicsMaterial.new()
	material.friction = 0.7
	material.bounce = rules["bounce"]
	physics_material_override = material
	var node := CollisionShape3D.new()
	if rules["round"]:
		var cylinder := CylinderShape3D.new()
		cylinder.radius = box[3] * 0.5
		cylinder.height = box[4]
		node.shape = cylinder
	else:
		var cube := BoxShape3D.new()
		cube.size = Vector3(box[3], box[4], box[5])
		node.shape = cube
	node.position = Vector3(box[0], box[1], box[2])
	add_child(node)
	sleeping = true
	if rules.has("explodes"):
		explodes = true
		_crash_speed = rules["explodes"]["crash_kmh"] / Car.KMH
	if rules.has("topple_kmh"):
		standing = true
		topple_speed = rules["topple_kmh"] / Car.KMH
		speed_kept = rules["speed_kept"]
		freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		freeze = true
		collision_layer = WALL_LAYER
		_layer = WALL_LAYER


## Breaks a standing prop off its foot, so it falls away from whatever hit it.
func topple(push: Vector3) -> void:
	if not standing:
		return
	standing = false
	collision_layer = FALLEN_LAYER
	collision_mask = WALL_LAYER
	freeze = false
	sleeping = false
	push.y = 0.0
	var speed := push.length()
	var direction := push / speed if speed > 0.1 else Vector3.RIGHT
	# The foot jumps forward a little and the top starts to turn over it.
	var turn := 1.1 + speed * 0.03
	angular_velocity = Vector3.UP.cross(direction) * turn + Vector3.UP * randf_range(-0.6, 0.6)
	linear_velocity = direction * (turn * global_transform.basis.y.y * center_height() + speed * 0.05) + Vector3.UP * 0.8
	toppled.emit(speed)


## Back to where the map put it, whole and asleep.
func restore() -> void:
	gone = false
	standing = topple_speed > 0.0
	collision_layer = _layer
	collision_mask = 7
	freeze = standing
	global_transform = _home
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	reset_physics_interpolation()
	sleeping = true


func center_height() -> float:
	return (get_child(0) as Node3D).position.y


## A fuel drum goes off when it is shot, or hit by a car.
func bump(speed: float, by: Car) -> void:
	if explodes and speed > _crash_speed:
		explode(by)


func explode(attacker: Car) -> void:
	if not explodes or gone:
		return
	gone = true
	collision_layer = 0
	collision_mask = 0
	_park.call_deferred()
	exploded.emit(attacker)


## A new match can start in the same moment, and then it must stay awake.
func _park() -> void:
	freeze = freeze or gone
