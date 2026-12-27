extends Node3D
## Takes the pictures of the maps: straight from above for the minimap, and at an angle for the setup screen.
## Usage: godot --rendering-driver opengl3 --resolution 640x360 --path . res://tests/art/map_pictures.tscn
## Then save user://map_*.png as WebP in assets/ui/ and import again.

const ABOVE := 768
const VIEW := Vector2i(1280, 1080)


func _ready() -> void:
	Graphics.apply("high")
	get_viewport().scaling_3d_scale = 1.0
	for id in Maps.IDS:
		var view := SubViewport.new()
		view.own_world_3d = true
		view.msaa_3d = Viewport.MSAA_8X
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(view)
		var arena := Arena.new()
		view.add_child(arena)
		arena.load_map(Maps.file(id))
		(arena.find_children("*", "Scenery", true, false)[0] as Scenery)._backdrop.visible = false
		var lamp := DirectionalLight3D.new()  # The evening sun leaves everything seen from above too dark.
		lamp.light_energy = 0.8
		lamp.light_color = Color("ffd9c0")
		view.add_child(lamp)
		lamp.look_at_from_position(Vector3(20.0, 60.0, 35.0), Vector3.ZERO)
		var camera := Camera3D.new()
		camera.near = 60.0  # Far away, thin outlines need all the depth precision there is.
		camera.far = 900.0
		view.add_child(camera)
		camera.make_current()
		view.size = Vector2i(ABOVE, ABOVE)
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = arena.half_size * 2.0 * Minimap.MARGIN
		camera.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.UP * 150.0)
		await _save(view, "map_%s" % id)
		if not Maps.arenas().has(id):
			view.queue_free()
			continue
		view.size = VIEW
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = 25.0
		camera.look_at_from_position(Vector3(0.0, 4.5, 2.3) * arena.half_size, Vector3(0.0, 0.0, 0.03) * arena.half_size)
		await _save(view, "map_%s_view" % id)
		view.queue_free()
	get_tree().quit()


func _save(view: SubViewport, name: String) -> void:
	for i in 8:
		await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png("user://%s.png" % name)
