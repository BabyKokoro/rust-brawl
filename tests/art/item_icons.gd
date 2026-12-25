extends Node3D
## Takes the pictures of the items for the HUD from the game models.
## Usage: godot --rendering-driver opengl3 --resolution 640x360 --path . res://tests/art/item_icons.tscn
## Then copy user://item_*.png to assets/ui/ and import again.

const SIZE := 192
const FROM := Vector3(1.6, 1.0, 3.4)
const ZOOM := {"mine": 1.28, "turbo_cell": 1.3, "repair_kit": 1.25}


func _ready() -> void:
	Graphics.apply("high")
	for kind: String in Items.kinds():
		var view := SubViewport.new()
		view.size = Vector2i(SIZE, SIZE)
		view.transparent_bg = true
		view.own_world_3d = true
		view.msaa_3d = Viewport.MSAA_8X
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(view)
		var root := Node3D.new()
		view.add_child(root)
		for offset in Items.model_offsets(kind):
			var model := Items.build_model(kind)
			model.position = offset
			root.add_child(model)
		if kind != "mine" and kind != "repair_kit":
			root.rotation.z = -0.42
		var sun := DirectionalLight3D.new()
		sun.light_energy = 0.9
		view.add_child(sun)
		sun.look_at_from_position(Vector3(2.0, 4.0, 5.0), Vector3.ZERO)
		var camera := Camera3D.new()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 1.72 / float(ZOOM.get(kind, 1.0))
		view.add_child(camera)
		camera.look_at_from_position(FROM, Vector3.ZERO)
		for i in 4:
			await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("user://item_%s.png" % kind)
	get_tree().quit()
