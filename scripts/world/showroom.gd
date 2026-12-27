class_name Showroom
extends Node3D
## The stage behind the menus, high above the map. The picture around the car is painted once,
## for exactly this camera, so the lobby costs almost nothing.

enum Look { NEON, BLUEPRINT }

const PLACE := Vector3(0.0, 400.0, 0.0)
## The camera that tools/blender/lobby_stage.py used. Another value would move the car off its stage.
const EYE := Vector3(2.9, 2.55, -12.0)
const TARGET := Vector3(0.15, 1.12, 0.0)
const FOV := 26.5
const STAGE := Vector3(-0.05, 0.42, 1.0)
const NOSE := 15.0  ## Degrees that the car is turned on the painted stage.
const SWING := 0.30  ## Radians the car slowly turns to both sides.
const SWING_SPEED := 0.22
const DRAG_SPEED := 0.007
const WALL_DISTANCE := 60.0
const WIDEST := 2.4  ## The width of the painted picture for its height.
const GARAGE_SHIFT := -2.35  ## Metres the camera looks aside, so the car stands right of the story.
const GARAGE_EYE := Vector3(6.2, 4.0, -15.4)
const GARAGE_TARGET := Vector3(0.0, 1.72, 1.0)

var car: Car = null
var is_open: bool = false

var _camera := Camera3D.new()
var _wall := MeshInstance3D.new()
var _looks: Dictionary = {}
var _look := Look.NEON
var _time: float = 0.0
var _turned: float = 0.0  ## By dragging the mouse.


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	position = PLACE
	visible = false
	add_child(_camera)
	_camera.fov = FOV
	_camera.near = 1.0
	_camera.far = 90.0
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color("120d30")
	_camera.environment = air
	var height := 2.0 * WALL_DISTANCE * tan(deg_to_rad(FOV) * 0.5)
	var quad := QuadMesh.new()
	quad.size = Vector2(height * WIDEST, height)
	_wall.mesh = quad
	_wall.position.z = -WALL_DISTANCE
	_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_camera.add_child(_wall)
	var neon := StandardMaterial3D.new()
	neon.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	neon.albedo_texture = preload("res://assets/ui/stage_neon.webp")
	_looks[Look.NEON] = neon
	var plan := ShaderMaterial.new()
	plan.shader = preload("res://shaders/blueprint.gdshader")
	plan.set_shader_parameter(&"size", quad.size)
	_looks[Look.BLUEPRINT] = plan
	_add_light(Vector3(5.0, 6.0, -6.0), Color("ffeedd"), 5.0)
	_add_light(Vector3(-5.0, 4.0, -3.0), Color("ff4fa8"), 4.0)
	_add_light(Vector3(5.5, 3.5, 3.5), Color("28c8ff"), 4.0)
	# The shadow of the car looks for the ground.
	var floor := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(12.0, 0.4, 12.0)
	shape.position.y = STAGE.y - 0.2
	floor.add_child(shape)
	add_child(floor)


func _add_light(at: Vector3, color: Color, energy: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = 16.0
	light.omni_attenuation = 0.8
	add_child(light)


func open(new_car: Car, look: Look) -> void:
	car = new_car
	is_open = true
	visible = true
	if look != _look or _wall.material_override == null:
		_turned = 0.0
	_look = look
	_wall.material_override = _looks[look]
	_camera.position = GARAGE_EYE if look == Look.BLUEPRINT else EYE
	_camera.look_at(global_position + (GARAGE_TARGET if look == Look.BLUEPRINT else TARGET))
	_camera.h_offset = GARAGE_SHIFT if look == Look.BLUEPRINT else 0.0
	_camera.make_current()
	get_tree().call_group(&"sun", &"hide")
	Graphics.is_still = true
	_turn(0.0)


func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	car = null
	get_tree().call_group(&"sun", &"show")
	Graphics.is_still = false


## Dragging beside the buttons turns the car around.
func drag(pixels: float) -> void:
	_turned += pixels * DRAG_SPEED


func _process(delta: float) -> void:
	if is_open and is_instance_valid(car):
		_turn(delta)


func _turn(delta: float) -> void:
	_time += delta
	var angle := deg_to_rad(NOSE) + sin(_time * SWING_SPEED) * SWING + _turned
	car.teleport(Transform3D(Basis(Vector3.UP, angle), global_position + STAGE))
