class_name Practice
extends Session
## Target practice on the map Training: cars to shoot at that never fight back.

const RULES := "practice"

var destroyed: int = 0


static func has_targets(map: String) -> bool:
	return Rules.read(RULES)["targets"].has(map)


func start() -> void:
	if not rivals.is_empty():
		return
	var rules := Rules.read(RULES)
	var index := 0
	for info: Dictionary in rules["targets"][_main.arena.map["id"]]:
		index += 1
		var at := Transform3D(Basis(Vector3.UP, deg_to_rad(info["at"][2])), Vector3(info["at"][0], 0.4, info["at"][1]))
		var driver := Driver.new()
		if info["drive"] == "patrol":
			var path: PackedVector3Array = _main.arena.loop_path
			driver = LoopDriver.new(path, _nearest(path, at.origin), _main.arena.routes)
			(driver as LoopDriver).pilot.speed_limit = rules["patrol_speed_kmh"]
		var car: Car = _main.make_car(at, driver, info["name"], 0.55 + 0.12 * index, true, load("res://data/cars/%s.tres" % info["car"]))
		car.collects_items = false
		_places[car] = at
		_add_rival(car)


func score() -> String:
	return "TARGETS DESTROYED  %d" % destroyed


func _on_destroyed(attacker: Car, car: Car) -> void:
	if car != _main.player:
		destroyed += 1
	super(attacker, car)


func _nearest(path: PackedVector3Array, at: Vector3) -> int:
	var best := 0
	for i in path.size():
		if path[i].distance_to(at) < path[best].distance_to(at):
			best = i
	return best
