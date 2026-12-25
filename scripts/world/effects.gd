class_name Effects
extends MultiMeshInstance3D
## A fixed pool of sparks, flames, smoke and rings. The oldest one is reused when the pool is full.
## See shaders/effects.gdshader for their movement.

enum Kind { SPARK, FIRE, SMOKE, FLASH, RING, SCORCH, HOOP }

const CAPACITY := 520

var _next: int = 0
var _now: float = 0.0
var _material := ShaderMaterial.new()


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	_material.shader = preload("res://shaders/effects.gdshader")
	_material.render_priority = 2
	quad.material = _material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = CAPACITY
	multimesh.visible_instance_count = CAPACITY
	custom_aabb = AABB(Vector3(-100.0, -10.0, -100.0), Vector3(200.0, 80.0, 200.0))
	for i in CAPACITY:
		multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO))


func _process(delta: float) -> void:
	_now += delta
	_material.set_shader_parameter(&"now", _now)


## Size grows from size.x to size.y during its life. Everything is written once here,
## and the graphics card moves it from then on. The numbers travel inside the transform.
func add(kind: Kind, at: Vector3, velocity: Vector3, life: float, size: Vector2, color: Color, stretch := 1.0, drag := 0.0, fall := 0.0) -> void:
	var packed := Basis(velocity, Vector3(size.x, size.y, _now), Vector3(life, drag, fall))
	multimesh.set_instance_transform(_next, Transform3D(packed, at))
	multimesh.set_instance_color(_next, color)
	multimesh.set_instance_custom_data(_next, Color(kind, 0.0, randf(), stretch))
	_next = (_next + 1) % CAPACITY


func _scatter(amount: float) -> Vector3:
	return Vector3(randf_range(-amount, amount), randf_range(-amount, amount), randf_range(-amount, amount))


# Ready-made effects.

func muzzle(at: Vector3, direction: Vector3, color: Color, size: float) -> void:
	add(Kind.FLASH, at + direction * 0.25, direction * 4.0, 0.06, Vector2(0.55, 0.75) * size, color, 1.0)


func tracer(from: Vector3, to: Vector3, color: Color, width: float) -> void:
	var path := to - from
	var length := path.length()
	if length < 4.0:
		return
	var speed := 190.0
	var stretch := minf(length * 0.22, 3.2) / width
	add(Kind.SPARK, from + path * 0.06, path / length * speed, length * 0.86 / speed, Vector2(width, width), color, stretch)


func sparks(at: Vector3, normal: Vector3, surface: String) -> void:
	var metal := surface in ["metal", "car", "barrel"]
	var color := Color(1.0, 0.66, 0.2) if metal else Color(0.86, 0.74, 0.92)
	add(Kind.FLASH, at + normal * 0.1, Vector3.ZERO, 0.08, Vector2(0.25, 0.4), color)
	for i in (5 if metal else 2):
		add(Kind.SPARK, at + normal * 0.08, normal * randf_range(3.0, 8.0) + _scatter(4.5), randf_range(0.16, 0.34), Vector2(0.03, 0.01), color, 7.0, 1.5, 1.0)
	if not metal:
		add(Kind.SMOKE, at + normal * 0.15, normal * 1.2 + Vector3.UP * 0.4, 0.45, Vector2(0.14, 0.5), Color(0.62, 0.52, 0.72, 0.75), 1.0, 2.0)


func crash(at: Vector3, power: float) -> void:
	for i in int(lerpf(5.0, 16.0, power)):
		add(Kind.SPARK, at + _scatter(0.4), _scatter(9.0) + Vector3.UP * 4.0, randf_range(0.25, 0.6), Vector2(0.045, 0.01), Color(1.0, 0.7, 0.22), 7.0, 1.0, 1.0)
	add(Kind.FLASH, at, Vector3.ZERO, 0.1, Vector2(0.6, 1.0) * (0.6 + power), Color(1.0, 0.75, 0.3))


func exhaust_smoke(at: Vector3, drift: Vector3, burning: bool) -> void:
	add(Kind.SMOKE, at + _scatter(0.15), drift * 0.35 + Vector3(randf_range(-0.4, 0.4), 2.4, randf_range(-0.4, 0.4)), 1.1, Vector2(0.22, 0.85), Color(0.24, 0.17, 0.34, 0.8), 1.0, 0.6)
	if burning:
		add(Kind.FIRE, at + _scatter(0.2), drift * 0.8 + Vector3(0.0, 2.6, 0.0), 0.42, Vector2(0.42, 0.16), Color.WHITE, 1.0, 1.0)


func explosion(at: Vector3) -> void:
	add(Kind.SCORCH, Vector3(at.x, 0.05, at.z), Vector3.ZERO, 14.0, Vector2(3.4, 3.4), Color(0.05, 0.02, 0.09, 0.8))
	add(Kind.RING, Vector3(at.x, 0.12, at.z), Vector3.ZERO, 0.55, Vector2(1.0, 10.0), Color(1.0, 0.72, 0.36, 0.9))
	add(Kind.FLASH, at + Vector3.UP * 0.8, Vector3.ZERO, 0.16, Vector2(4.5, 7.5), Color(1.0, 0.72, 0.28))
	for i in 9:
		var away := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 9.0 + randf())
		add(Kind.SMOKE, at + away * 0.8 + Vector3.UP * 0.7, away * randf_range(3.0, 6.0) + Vector3.UP * randf_range(2.0, 6.0), randf_range(1.5, 2.6), Vector2(0.9, 2.3), Color(0.27, 0.18, 0.37, 0.92), 1.0, 1.7)
	for i in 13:
		var push := _scatter(1.0).normalized()
		push.y = absf(push.y)
		add(Kind.FIRE, at + push * 0.7 + Vector3.UP * 0.6, push * randf_range(3.0, 9.0) + Vector3.UP * 2.0, randf_range(0.5, 0.95), Vector2(0.9, randf_range(1.6, 2.4)), Color.WHITE, 1.0, 2.6)
	for i in 26:
		add(Kind.SPARK, at + Vector3.UP * 0.8, _scatter(15.0) + Vector3.UP * 9.0, randf_range(0.6, 1.3), Vector2(0.07, 0.02), Color(1.0, 0.6, 0.16), 8.0, 0.6, 1.0)


## A crooked line of light between two points.
func lightning(from: Vector3, to: Vector3, color: Color, width: float, life: float, bend: float) -> void:
	var count := clampi(int(from.distance_to(to) / 1.5), 3, 14)
	var last := from
	for i in count:
		var part := float(i + 1) / count
		var next := from.lerp(to, part) + _scatter(bend) * sin(part * PI)
		var step := next - last
		add(Kind.SPARK, (last + next) * 0.5, step.normalized() * 0.05, life, Vector2(width, width), color, step.length() * 0.66 / width)
		last = next
