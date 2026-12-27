class_name BulletImpacts
extends MultiMeshInstance3D
## What a bullet does to the thing it hits. Metal gets a hole and throws sparks, concrete breaks
## into chips and dust, water splashes. Every weapon leaves its own size and kind of mark.

enum Mark { HOLE, CRATER, BURN }

const CAPACITY := 220  ## The oldest mark makes room for a new one.
const LIFE := 25.0  ## Seconds
const STONE := Color(0.42, 0.30, 0.56)
const WOOD := Color(0.72, 0.45, 0.24)
const STEEL := Color(0.62, 0.64, 0.80)
const FOAM := Color(0.80, 0.86, 1.0, 0.85)

var effects: Effects

var _next: int = 0
var _now: float = 0.0
var _births := PackedFloat32Array()
var _material := ShaderMaterial.new()


func _init(view: Effects) -> void:
	effects = view
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	_material.shader = preload("res://shaders/bullet_marks.gdshader")
	_material.render_priority = 1
	quad.material = _material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = CAPACITY
	custom_aabb = AABB(Vector3(-200.0, -20.0, -200.0), Vector3(400.0, 100.0, 400.0))
	_births.resize(CAPACITY)
	_births.fill(-INF)
	for i in CAPACITY:
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))


func _process(delta: float) -> void:
	_now += delta
	_material.set_shader_parameter(&"now", _now)


## How many marks are on the walls now.
func count() -> int:
	var total := 0
	for birth in _births:
		total += int(_now - birth < LIFE)
	return total


func clear() -> void:
	_births.fill(-INF)
	for i in CAPACITY:
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))


func strike(from: Vector3, hit: Dictionary, weapon: WeaponData) -> void:
	var at: Vector3 = hit.position
	var normal: Vector3 = hit.normal
	var thing: Object = hit.collider
	var surface: String = "car" if thing is Car else thing.get_meta(&"surface", "concrete")
	var bounce := (at - from).normalized().bounce(normal)
	var size := weapon.mark_size
	if weapon.burns:
		_energy(at, normal, weapon.shot_color, size)
	match surface:
		"metal", "barrel":
			_metal(at, normal, bounce, size, STEEL)
		"car":
			_metal(at, normal, bounce, size, (thing as Car).data.chip_color)
		"wood":
			_solid(at, normal, size, WOOD, 4)
		"rubber":
			_solid(at, normal, size, Color(0.16, 0.13, 0.24), 2)
		_:
			_solid(at, normal, size, STONE, 4)
	# Moving things and open frames cannot carry a mark.
	if thing is StaticBody3D and thing.get_meta(&"marks", false):
		_add_mark(at, normal, Mark.BURN if weapon.burns else (Mark.HOLE if surface == "metal" else Mark.CRATER), weapon)


## A bullet that ends in the sea.
func splash(at: Vector3, size: float) -> void:
	var power := size / 0.12
	effects.add(Effects.Kind.RING, at + Vector3.UP * 0.05, Vector3.ZERO, 0.55, Vector2(0.15, 0.95) * power, Color(0.75, 0.84, 1.0, 0.8))
	for i in 3:
		effects.add(Effects.Kind.SMOKE, at, Vector3(randf_range(-0.4, 0.4), randf_range(3.0, 6.5) * sqrt(power), randf_range(-0.4, 0.4)), randf_range(0.35, 0.6), Vector2(0.12, 0.26) * power, FOAM, 1.0, 1.0, 0.9)
	for i in 3:
		effects.add(Effects.Kind.SPARK, at, _scatter(1.6) + Vector3.UP * randf_range(3.0, 6.0), 0.55, Vector2(0.035, 0.015), Color(0.80, 0.90, 1.0), 2.0, 0.2, 1.0)


func _metal(at: Vector3, normal: Vector3, bounce: Vector3, size: float, paint: Color) -> void:
	var hot := Color(1.0, 0.70, 0.24)
	effects.add(Effects.Kind.FLASH, at + normal * 0.08, Vector3.ZERO, 0.07, Vector2(1.6, 3.2) * size, hot)
	# Sparks leave like light from a mirror, in a narrow fan.
	for i in 5:
		effects.add(Effects.Kind.SPARK, at + normal * 0.05, bounce * randf_range(5.0, 13.0) + _scatter(2.6) + normal * 1.5, randf_range(0.14, 0.36), Vector2(0.026, 0.008), hot, 8.0, 1.6, 1.0)
	for i in 2:
		effects.add(Effects.Kind.CHIP, at + normal * 0.06, normal * randf_range(1.5, 3.5) + _scatter(1.8) + Vector3.UP * 1.5, randf_range(0.45, 0.75), Vector2(0.050, 0.045), paint, 1.0, 0.6, 1.0)
	effects.add(Effects.Kind.SMOKE, at + normal * 0.1, normal * 0.7 + Vector3.UP * 0.8, 0.4, Vector2(0.05, 0.18), Color(0.46, 0.42, 0.60, 0.55), 1.0, 1.5)


func _solid(at: Vector3, normal: Vector3, size: float, color: Color, chips: int) -> void:
	var grow := size / 0.12
	# A jet of dust straight out of the hole, then a cloud that hangs for a moment.
	for i in 2:
		effects.add(Effects.Kind.SMOKE, at + normal * 0.06, normal * randf_range(3.0, 6.5) + _scatter(0.5), randf_range(0.28, 0.42), Vector2(0.06, 0.20 + i * 0.08) * grow, Color(color.lightened(0.15), 0.70), 1.0, 5.0)
	effects.add(Effects.Kind.SMOKE, at + normal * 0.18, normal * 0.5 + Vector3.UP * 0.5, 0.75, Vector2(0.12, 0.42) * grow, Color(color.lightened(0.08), 0.42), 1.0, 2.0)
	for i in chips:
		effects.add(Effects.Kind.CHIP, at + normal * 0.06, normal * randf_range(2.0, 5.0) + _scatter(2.0) + Vector3.UP * randf_range(0.5, 2.5), randf_range(0.5, 0.9), Vector2(0.055, 0.045) * sqrt(grow), color, 1.0, 0.3, 1.0)


func _energy(at: Vector3, normal: Vector3, color: Color, size: float) -> void:
	effects.add(Effects.Kind.FLASH, at + normal * 0.1, Vector3.ZERO, 0.1, Vector2(2.0, 3.4) * size, color)
	effects.add(Effects.Kind.HOOP, at + normal * 0.08, normal * 0.4, 0.2, Vector2(0.5, 3.2) * size, Color(color, 0.8))
	for i in 3:
		effects.add(Effects.Kind.SPARK, at + normal * 0.08, normal * randf_range(1.0, 4.0) + _scatter(5.0), randf_range(0.12, 0.26), Vector2(0.03, 0.01), color, 5.0, 2.0)


func _add_mark(at: Vector3, normal: Vector3, mark: Mark, weapon: WeaponData) -> void:
	var side := normal.cross(Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT).normalized()
	var up := side.cross(normal)
	var size := weapon.mark_size * randf_range(0.85, 1.2) * (1.35 if mark == Mark.CRATER else 1.0)
	multimesh.set_instance_transform(_next, Transform3D(Basis(side * size, up * size, normal), at + normal * 0.012))
	multimesh.set_instance_color(_next, weapon.shot_color)
	multimesh.set_instance_custom_data(_next, Color(mark, randf(), _now, LIFE))
	_births[_next] = _now
	_next = (_next + 1) % CAPACITY


func _scatter(amount: float) -> Vector3:
	return Vector3(randf_range(-amount, amount), randf_range(-amount, amount), randf_range(-amount, amount))
