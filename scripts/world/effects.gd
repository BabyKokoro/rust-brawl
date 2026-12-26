class_name Effects
extends MultiMeshInstance3D
## A fixed pool of sparks, flames, smoke and rings. The oldest one is reused when the pool is full.
## See shaders/effects.gdshader for their movement.

enum Kind { SPARK, FIRE, SMOKE, FLASH, RING, SCORCH, HOOP, CHIP }

const CAPACITY := 720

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
	custom_aabb = AABB(Vector3(-200.0, -20.0, -200.0), Vector3(400.0, 100.0, 400.0))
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


## The ground below a point. Marks on the floor must also work on the crane deck.
func floor_under(at: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.8, at + Vector3.DOWN * 14.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return at if hit.is_empty() else hit.position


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


## A brass case jumps out of the side of the gun.
func casing(at: Vector3, side: Vector3, move: Vector3) -> void:
	add(Kind.CHIP, at, move + side * randf_range(2.0, 3.6) + Vector3.UP * randf_range(2.0, 3.4), randf_range(0.6, 0.9), Vector2(0.055, 0.05), Color(1.0, 0.72, 0.24), 2.0, 0.2, 1.0)


func gun_smoke(at: Vector3, direction: Vector3, move: Vector3, size: float) -> void:
	add(Kind.SMOKE, at + direction * 0.2, move * 0.6 + direction * 2.2 + Vector3.UP * 0.5, 0.42, Vector2(0.07, 0.30) * size, Color(0.62, 0.56, 0.72, 0.5), 1.0, 3.0)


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


## A missile that hits something.
func small_blast(at: Vector3) -> void:
	add(Kind.FLASH, at, Vector3.ZERO, 0.13, Vector2(1.6, 3.0), Color(1.0, 0.66, 0.28))
	add(Kind.HOOP, at, Vector3.UP * 0.5, 0.3, Vector2(0.4, 2.8), Color(1.0, 0.55, 0.25, 0.8))
	for i in 6:
		var push := _scatter(1.0).normalized()
		add(Kind.FIRE, at + push * 0.3, push * randf_range(2.0, 6.0) + Vector3.UP, randf_range(0.3, 0.55), Vector2(0.5, 1.2), Color.WHITE, 1.0, 2.6)
		add(Kind.SMOKE, at + push * 0.4, push * randf_range(1.5, 3.5) + Vector3.UP * 2.0, randf_range(0.8, 1.3), Vector2(0.4, 1.2), Color(0.30, 0.21, 0.40, 0.85), 1.0, 1.7)
	for i in 12:
		add(Kind.SPARK, at, _scatter(11.0) + Vector3.UP * 4.0, randf_range(0.3, 0.7), Vector2(0.055, 0.01), Color(1.0, 0.62, 0.2), 7.0, 0.8, 1.0)


## A car falls into the sea.
func splash(at: Vector3, power: float) -> void:
	var foam := Color(0.80, 0.86, 1.0, 0.85)
	for i in 3:
		add(Kind.RING, at + Vector3.UP * (0.10 + i * 0.03), Vector3.ZERO, 0.8 + i * 0.45, Vector2(0.8, 5.0 + i * 2.5), Color(0.72, 0.80, 1.0, 0.7 - i * 0.15))
	for i in 16:
		var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 16.0 + randf() * 0.3)
		add(Kind.SMOKE, at + out * randf_range(0.6, 1.8), out * randf_range(1.5, 4.5) + Vector3.UP * randf_range(3.0, 15.0) * power, randf_range(0.8, 1.4), Vector2(0.4, 1.2), foam, 1.0, 1.0, 0.9)
	for i in 26:
		add(Kind.SPARK, at + _scatter(1.0) * Vector3(1.0, 0.0, 1.0), _scatter(6.0) + Vector3.UP * randf_range(6.0, 13.0) * power, randf_range(0.8, 1.4), Vector2(0.10, 0.05), Color(0.75, 0.90, 1.0), 2.5, 0.3, 1.0)


## Size 1 is a destroyed car.
func explosion(at: Vector3, size := 1.0) -> void:
	var ground := floor_under(at)
	if at.y - ground.y < 2.5:
		add(Kind.SCORCH, ground + Vector3.UP * 0.05, Vector3.ZERO, 14.0, Vector2(3.4, 3.4) * size, Color(0.05, 0.02, 0.09, 0.8))
	add(Kind.RING, ground + Vector3.UP * 0.12, Vector3.ZERO, 0.55, Vector2(1.0, 10.0) * size, Color(1.0, 0.72, 0.36, 0.9))
	add(Kind.FLASH, at + Vector3.UP * 0.8, Vector3.ZERO, 0.16, Vector2(4.5, 7.5) * size, Color(1.0, 0.72, 0.28))
	for i in int(9 * size):
		var away := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / (9.0 * size) + randf())
		add(Kind.SMOKE, at + away * 0.8 + Vector3.UP * 0.7, away * randf_range(3.0, 6.0) + Vector3.UP * randf_range(2.0, 6.0), randf_range(1.5, 2.6), Vector2(0.9, 2.3) * size, Color(0.27, 0.18, 0.37, 0.92), 1.0, 1.7)
	for i in int(13 * size):
		var push := _scatter(1.0).normalized()
		push.y = absf(push.y)
		add(Kind.FIRE, at + push * 0.7 + Vector3.UP * 0.6, push * randf_range(3.0, 9.0) + Vector3.UP * 2.0, randf_range(0.5, 0.95), Vector2(0.9, randf_range(1.6, 2.4)) * size, Color.WHITE, 1.0, 2.6)
	for i in int(26 * size):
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
