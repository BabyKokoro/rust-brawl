extends Node3D
## Takes the pictures of the cars for the HUD from the game models.
## Usage: godot --rendering-driver opengl3 --resolution 640x360 --path . res://tests/art/car_icons.tscn
## Bots whose car has another paint get a picture of their own.
## Then copy user://car_*.png and user://bot_*.png to assets/ui/ and import again.

const CARS: Array[String] = ["ember", "ironhorn", "stinger", "talon"]
const SIZE := 256
const FROM := Vector3(-4.4, 2.5, -6.4)
const ZOOM := {"ember": 4.5, "ironhorn": 5.4, "stinger": 4.2, "talon": 5.0}
const HEIGHT := {"ember": 1.05, "ironhorn": 1.45, "stinger": 1.15, "talon": 1.15}


func _ready() -> void:
	Graphics.apply("high")
	for id in CARS:
		await _take(id, "car_%s" % id, 0.0)
	for bot: String in Bots.ids():
		if Bots.picture(bot).begins_with("bot"):
			await _take(Bots.info(bot)["car"], Bots.picture(bot), Bots.info(bot)["paint_hue"])
	get_tree().quit()


func _take(id: String, file: String, hue: float) -> void:
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE)
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var car := Car.new()
	car.data = load("res://data/cars/%s.tres" % id)
	car.driver = Driver.new()
	car.paint_hue = hue
	car.freeze = true
	view.add_child(car)
	view.add_child(CarVisual.new(car))
	var sun := DirectionalLight3D.new()
	sun.light_energy = 0.9
	view.add_child(sun)
	sun.look_at_from_position(Vector3(-4.0, 6.0, -5.0), Vector3.ZERO)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = ZOOM[id]
	view.add_child(camera)
	var middle := Vector3(0.0, HEIGHT[id], 0.0)
	camera.look_at_from_position(FROM + middle, middle)
	for i in 6:
		await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png("user://%s.png" % file)
