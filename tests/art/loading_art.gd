extends Node
## Takes the pictures of the loading screen from the running game.
## Usage: godot --rendering-driver opengl3 --resolution 1920x1080 --fixed-fps 60 --path . res://tests/art/loading_art.tscn -- action aerial
## For Sunset Docks use "-- docks". Then save them as JPG in tools/web: loading_start, loading_test_arena, loading_sunset_docks.

class Still extends Driver:
	var steer := 0.0
	func drive(_c: Car, i: DriverInput, _d: float) -> void: i.steer = steer
var main: Node
var cam: Camera3D
var fx: Effects
func car(id: String, at: Vector3, yaw: float, steer := 0.0, pitch := 0.0, roll := 0.0, hue := 0.0) -> Car:
	var d := Still.new(); d.steer = steer
	var t := Transform3D(Basis.from_euler(Vector3(pitch, yaw, roll)), at)
	var c: Car = main.make_car(t, d, "", hue, false, load("res://data/cars/%s.tres" % id))
	c.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC; c.freeze = true; c.global_transform = t
	return c
func ticks(n: int) -> void:
	for i in n: await get_tree().physics_frame
func shoot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://loading_%s.png" % name)
func _ready() -> void:
	Graphics.apply("high"); get_viewport().msaa_3d = Viewport.MSAA_4X
	Maps.chosen = "sunset_docks" if "docks" in OS.get_cmdline_user_args() else "test_arena"
	main = load("res://scenes/main.tscn").instantiate(); add_child(main)
	await main.loaded
	main.practice.stop(); main._menu.hide_menu(); main._hud.visible = false; get_tree().paused = false
	main.player.place(Transform3D(Basis.IDENTITY, Vector3(-20, 0.3, 50)))
	fx = main._view.effects
	cam = Camera3D.new(); cam.far = 900; cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(cam); cam.make_current()
	for a in OS.get_cmdline_user_args():
		await call(a)
	get_tree().quit()
func action() -> void:
	var o := Vector3(27, 0, 37.5)
	cam.fov = 54; cam.look_at_from_position(o + Vector3(0.2, 0.62, 0), o + Vector3(0.1, 2.0, -10)); cam.rotate_object_local(Vector3.BACK, deg_to_rad(-4.0))
	var ember := car("ember", o + Vector3(0.2, 0.05, -6.3), PI - 0.45, -0.9, 0.0, 0.05)
	car("ironhorn", o + Vector3(-5.6, 0.0, -9.6), PI + 0.36, 0.3)
	car("talon", o + Vector3(5.5, 0.95, -9.8), PI - 0.42, 0.2, 0.17, -0.07)
	car("stinger", o + Vector3(3.7, 3.5, -16.0), PI - 0.75, 0.2, 0.22, -0.12)
	await ticks(40)
	for b in [Vector3(-3.5, 0, -22), Vector3(4.5, 0, -25), Vector3(0.5, 2.5, -24)]:
		fx.explosion(o + b); await ticks(3)
	await ticks(5)
	for i in 30:
		fx.add(Effects.Kind.SMOKE, o + Vector3(1.6 + randf_range(0, 3.4), randf_range(0.1, 0.4), -8.6 + randf_range(-1.8, 0.4)), Vector3(randf_range(1, 3), randf_range(0.4, 1.4), -1.0), 1.6, Vector2(0.3, 0.95), Color(0.82, 0.62, 0.80, 0.6), 1.0, 1.0)
	for i in 34:
		fx.add(Effects.Kind.SPARK, o + Vector3(randf_range(-9, 9), randf_range(0.5, 6.0), randf_range(-16, -8)), Vector3(randf_range(-3, 3), randf_range(1, 5), 3), 1.4, Vector2(0.03, 0.02), Color(1.0, 0.50, 0.12), 3.0, 0.3, 0.1)
	await ticks(7)
	fx.add(Effects.Kind.FLASH, ember.gun.pivot() + ember.gun.direction() * 2.6, Vector3.ZERO, 0.3, Vector2(0.75, 1.0), Color(1.0, 0.62, 0.2))
	await ticks(2)
	await shoot("action")
func aerial() -> void:
	cam.fov = 46; cam.look_at_from_position(Vector3(-42, 33, 82), Vector3(-6, 4.0, 0))
	for c in [["ember", Vector3(-28, 0, 26), -0.6], ["ironhorn", Vector3(-17, 0, 36), -1.0], ["stinger", Vector3(-2, 0, 42), -1.4], ["talon", Vector3(-9, 0, 26), -0.9]]:
		car(c[0], c[1], c[2])
	await ticks(40)
	fx.explosion(Vector3(6, 0, 33)); await ticks(14)
	await shoot("aerial")
func docks() -> void:
	main.player.place(Transform3D(Basis.IDENTITY, Vector3(110, 0.3, 110)))
	cam.fov = 50; cam.look_at_from_position(Vector3(43, 19, 67), Vector3(-1, 5.5, 4))
	for c in [["ember", Vector3(27, 0, 41), 0.1], ["ironhorn", Vector3(14, 0, 47), 0.5], ["stinger", Vector3(4, 4.55, 6), 0.9], ["talon", Vector3(20, 0, 34), 0.35]]:
		car(c[0], c[1], c[2])
	await ticks(40)
	fx.explosion(Vector3(-20, 0, 40)); await ticks(5)
	fx.explosion(Vector3(38, 0, 26)); await ticks(10)
	await shoot("docks")
