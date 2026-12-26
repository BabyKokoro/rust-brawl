extends TestBase
## Tests of Sunset Docks and the items.
## Usage: godot --headless --path . --fixed-fps 60 res://tests/run_docks_tests.tscn

const MAP := "res://data/maps/sunset_docks.json"
## A flat private floor far away from the docks, for tests that need room.
const FLOOR := Vector3(3000.0, 0.0, 0.0)


func _ready() -> void:
	_map = MAP
	seed(20261226)
	_run.call_deferred()


func _run() -> void:
	Controls.register()
	_test_map_data()
	await _build_world()
	_add_floor()
	_test_routes()
	await _test_lanes()
	await _test_jump()
	await _test_fall()
	await _test_pushed_off()
	await _test_edge_pilot()
	await _test_fuel_drums()
	_test_item_luck()
	_test_looks()
	await _test_item_field()
	await _test_air_item()
	await _test_slots()
	await _test_missile()
	await _test_escape()
	await _test_rocket()
	await _test_mine()
	await _test_mine_on_slope()
	await _test_no_drop()
	await _test_marks()
	await _test_traffic()
	await _test_game()
	_finish()


func _add_floor() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1200.0, 2.0, 1200.0)
	shape.shape = box
	ground.add_child(shape)
	_world.add_child(ground)
	ground.global_position = FLOOR + Vector3.DOWN


func _test_map_data() -> void:
	var map := _read_map()
	var props: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/props.json"))
	var unknown := map["props"].filter(func(prop: Array) -> bool: return not props.has(prop[0])) as Array
	_check("Sunset Docks uses known props", unknown.is_empty(), "%d props" % map["props"].size())
	var spawns: Array = map["spawns"]
	_check("it has at least 8 spawns, clear of obstacles", spawns.size() >= 8 and _closest(spawns, map["props"]) > 3.0, "%.1f m" % _closest(spawns, map["props"]))
	# Wherever the first car starts, three more must fit at the minimum distance.
	var least: float = map["min_spawn_distance"]
	var worst := 99
	for first: Array in spawns:
		var used := [first]
		for other: Array in spawns:
			if used.all(func(spot: Array) -> bool: return Vector2(spot[0] - other[0], spot[1] - other[1]).length() >= least):
				used.append(other)
		worst = mini(worst, used.size())
	_check("four cars always start 60 m apart", worst >= int(map["max_cars"]), "%d places" % worst)
	_check("it has 14 item places", map["items"].size() == 14)
	_check("the test road is clear", _closest(map["loop_path"], map["props"]) > 2.5, "%.1f m" % _closest(map["loop_path"], map["props"]))


func _test_routes() -> void:
	var routes := _arena.routes
	_check("the canal is no floor, bridges and deck are", routes.is_void(Vector3(50, 0, 0)) and not routes.is_void(Vector3(92, 0, 0)) and not routes.is_void(Vector3(0, 0, 0)))
	var over := routes.find(Vector3(60, 0, -33), Vector3(60, 0, 33))
	var wet := 0
	for point in over:
		wet += int(routes.is_void(point))
	_check("a route to the other dock uses a crossing", over.size() > 60 and wet == 0, "%d m" % over.size())
	var blocked := 0
	for place: Array in _read_map()["items"]:
		blocked += int(routes.find(Vector3(0, 0, -50), Vector3(place[0], 0, place[1])).is_empty())
	_check("every item can be reached", blocked == 0)


func _test_jump() -> void:
	var results := PackedStringArray()
	var ok := true
	for id: String in ["ember", "ironhorn", "stinger"]:
		var driver := Script_.new()
		driver.throttle = 1.0
		driver.turbo = true
		var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(-29.0, 0.3, 82.0)), driver, id)
		var speed := 0.0
		for i in 60 * 8:
			await get_tree().physics_frame
			if car.global_position.z > 11.0:
				speed = car.speed_kmh()
			if car.global_position.z < -32.0:
				break
		ok = ok and car.global_position.z < -30.0 and car.global_position.y > -0.3 and car.health.hp == car.health.max_hp
		results.append("%s %.0f km/h" % [id, speed])
		car.free()
	_check("every car can jump over the canal with turbo", ok, ", ".join(results))


func _test_fall() -> void:
	var driver := Script_.new()
	driver.throttle = 1.0
	var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(78.0, 0.3, 26.0)), driver)
	var lowest := 0.0
	for i in 60 * 5:
		await get_tree().physics_frame
		lowest = minf(lowest, car.global_position.y)
		if lowest < -3.0 and car.global_position.y > -0.5:
			break
	driver.throttle = 0.0
	await _wait(1.0)
	_check("a car that falls into the canal loses 15 HP", absf(car.health.max_hp - car.health.hp - 15.0) < 0.1, "%.0f HP" % car.health.hp)
	_check("and comes back on the dock", car.grounded_wheels == 4 and not _arena.routes.is_void(car.global_position) and car.global_position.y > -0.2, str(car.global_position.round()))
	car.free()


func _test_pushed_off() -> void:
	var victim := _make_car(Transform3D(Basis.IDENTITY, Vector3(60.0, 0.3, 30.0)), Script_.new(), "ironhorn")
	var attacker := _make_car(Transform3D(Basis.IDENTITY, Vector3(20.0, 0.3, 30.0)), Script_.new())
	await _wait(0.5)
	victim.health.hp = 10.0
	attacker.deal_damage(victim, 1.0)
	var credit: Array[Car] = []
	victim.health.destroyed.connect(func(by: Car) -> void: credit.append(by))
	victim.teleport(Transform3D(Basis.IDENTITY, Vector3(60.0, 1.0, 0.0)))
	await _wait(1.5)
	_check("the attacker gets the credit when the water finishes a car", credit.size() == 1 and credit[0] == attacker)
	victim.free()
	attacker.free()


## A bot that wants something on the other side of the water must not drive into it.
func _test_edge_pilot() -> void:
	var path := PackedVector3Array([Vector3(66, 0, -30), Vector3(66, 0, 30)])
	var car := _make_car(Transform3D(Basis.IDENTITY.rotated(Vector3.UP, PI), Vector3(66.0, 0.3, -24.0)), LoopDriver.new(path, 1, _arena.routes))
	var lowest := 0.0
	var time := 0.0
	while time < 40.0 and car.global_position.distance_to(path[1]) > 13.0:
		await get_tree().physics_frame
		time += 1.0 / 60.0
		lowest = minf(lowest, car.global_position.y)
	_check("a bot drives around the canal instead of into it", time < 40.0 and lowest > -0.5, "%.0f s" % time)
	car.free()


func _test_fuel_drums() -> void:
	var seen: Array[Vector3] = []
	_arena.prop_exploded.connect(func(at: Vector3, _radius: float) -> void: seen.append(at))
	var spots: Array[Vector3] = []
	for prop: Array in _read_map()["props"]:
		if prop[0] == "fuel_drum":
			spots.append(Vector3(prop[1], 0.0, prop[3]))
	var group := spots.filter(func(at: Vector3) -> bool: return at.x < -98.0 and at.z > 60.0) as Array
	var spot: Vector3 = group[0]
	var sizes := {}
	for at in spots:
		var near_by := spots.filter(func(other: Vector3) -> bool: return other.distance_to(at) < 3.0).size()
		sizes[near_by] = sizes.get(near_by, 0) + 1
	_check("drums stand alone or in groups of three", sizes.keys().all(func(size: int) -> bool: return size in [1, 3]), str(sizes))
	var near := _make_car(Transform3D(Basis.IDENTITY, spot + Vector3(-3.4, 0.3, 0.0)), Script_.new())
	var driver := Script_.new()
	driver.aim = spot + Vector3.UP * 0.5
	var shooter := _make_car(Transform3D(Basis.IDENTITY, spot + Vector3(0.0, 0.3, 22.0)), driver)
	await _wait(0.5)
	driver.fire = true
	await _wait(1.2)
	var lost := near.health.max_hp - near.health.hp
	_check("shooting a drum blows up the whole group", seen.size() == group.size(), "%d drums" % seen.size())
	_check("a drum deals up to 15 damage to cars nearby", lost > 5.0 and lost <= 15.0 * group.size() and near.health.last_attacker() == shooter, "%.0f from %d drums" % [lost, group.size()])
	_check("the shooter far away is unhurt", shooter.health.hp == shooter.health.max_hp)
	near.free()
	shooter.free()
	await _test_drum_touch()
	await _wait(45.0)
	var back := 0
	for props: LooseProps in _arena._loose:
		for body: LooseBody in props._bodies:
			back += int(body.explodes and not body.gone)
	_check("exploded drums never come back", back == spots.size() - group.size(), "%d of %d left" % [back, spots.size()])


## Parking against a drum is safe. From 15 km/h it goes off.
func _test_drum_touch() -> void:
	var results := PackedStringArray()
	var ok := true
	for kmh: float in [10.0, 20.0, 60.0]:
		_arena._add_props("fuel_drum", [Transform3D(Basis.IDENTITY, FLOOR + Vector3(300.0, 0.0, 0.0))])
		var props: LooseProps = _arena._loose[-1]
		var car := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(300.0, 0.3, 8.0)), Script_.new())
		await _wait(0.3)
		for i in 60 * 3:
			car.linear_velocity = -car.global_transform.basis.z * kmh / Car.KMH + Vector3.UP * car.linear_velocity.y
			await get_tree().physics_frame
			if props._bodies[0].gone or car.global_position.z < FLOOR.z - 4.0:
				break
		var gone := props._bodies[0].gone
		ok = ok and gone == (kmh > 15.0)
		results.append("%.0f km/h %s" % [kmh, "explodes" if gone else "safe"])
		car.free()
		_arena._loose.erase(props)
		props.free()
	_check("a drum goes off from 15 km/h", ok, ", ".join(results))


func _test_looks() -> void:
	var floating := PackedStringArray()
	var space := _arena.get_world_3d().direct_space_state
	for spawn in _arena.spawns:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(spawn.origin + Vector3.UP, spawn.origin + Vector3.DOWN * 3.0, 1))
		if hit.is_empty() or absf(hit.position.y - spawn.origin.y) > 0.02:
			floating.append(str(spawn.origin))
	_check("cars in the lobby stand on the ground", floating.is_empty(), ", ".join(floating))
	var missing := PackedStringArray()
	var off := PackedStringArray()
	for id: String in ["ember", "ironhorn", "stinger"]:
		var data: CarData = load("res://data/cars/%s.tres" % id)
		for picture: String in ["car_%s" % id, "weapon_%s" % data.weapon.id, "ability_%s" % data.ability_id]:
			if not ResourceLoader.exists("res://assets/ui/%s.png" % picture):
				missing.append(picture)
		var tip := -ModelTools.body_mesh(data.gun_scene).get_aabb().position.z
		if absf(tip + data.gun_muzzle.z) > 0.12:
			off.append("%s %.2f" % [id, tip])
	for kind: String in Items.kinds():
		if not ResourceLoader.exists("res://assets/ui/item_%s.png" % kind):
			missing.append(kind)
	_check("every car, weapon, special move and item has a picture", missing.is_empty(), ", ".join(missing))
	_check("bullets leave at the end of the barrels", off.is_empty(), ", ".join(off))
	var blocks := [75.0, 100.0, 140.0, 1000.0].map(func(hp: float) -> float: return hp / CarPlate.block_size(hp))
	_check("the HP bar has readable blocks up to 1000 HP", blocks.all(func(count: float) -> bool: return count >= 5.0 and count <= 14.0), str(blocks))
	var nearest: float = _arena.map["boats"].map(func(boat: Array) -> float: return boat[1]).min()
	_check("the boats stay out of reach of the docks", nearest > _arena.half_size * sqrt(2.0) + 5.0, "%.0f m" % nearest)


func _test_item_luck() -> void:
	var field := ItemField.new(_read_map()["items"])
	field.luck.seed = 5
	var seen := {}
	var rounds := 1500
	var no_kit := 0
	var bad_rockets := 0
	for i in rounds:
		for place in field.places:
			place.kind = ""
		for place in field.places:
			place.kind = field.draw_kind()
			seen[place.kind] = seen.get(place.kind, 0) + 1
		no_kit += int(field.count("repair_kit") < 1)
		bad_rockets += int(field.count("heavy_rocket") < 1 or field.count("heavy_rocket") > 2)
	_check("there is always a Repair Kit, and one or two Heavy Rockets", no_kit == 0 and bad_rockets == 0)
	var total := float(rounds * field.places.size())
	var missiles: float = seen["homing_missile"] / total
	var mines: float = seen["mine"] / total
	_check("common items come more often", missiles > mines and mines > seen["heavy_rocket"] / total, "missile %.0f%%, mine %.0f%%, kit %.0f%%, turbo %.0f%%, rocket %.0f%%" % [
		missiles * 100.0, mines * 100.0, seen["repair_kit"] / total * 100.0, seen["turbo_cell"] / total * 100.0, seen["heavy_rocket"] / total * 100.0])
	field.free()


func _make_field(spots: Array) -> ItemField:
	var field := ItemField.new(spots)
	_world.add_child(field)
	return field


func _test_item_field() -> void:
	var field := _make_field([[FLOOR.x, FLOOR.z, 0.0], [FLOOR.x + 100.0, FLOOR.z, 0.0]])
	field.start()
	field.places[0].kind = "repair_kit"
	field.places[1].kind = "mine"
	var driver := Script_.new()
	var car := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(0.0, 0.3, 10.0)), driver)
	car.health.take(50.0, null)
	driver.throttle = 1.0
	await _wait(1.5)
	_check("driving over a Repair Kit heals 30 HP", absf(car.health.hp - 80.0) < 0.1 and field.places[0].kind.is_empty(), "%.0f HP" % car.health.hp)
	_check("another place gets a Repair Kit at once", field.places[1].kind == "repair_kit")
	car.free()
	await _wait(22.0)
	_check("a place stays empty for 25 seconds", field.places[0].kind.is_empty())
	await _wait(3.5)
	_check("and is filled again", not field.places[0].kind.is_empty())
	field.free()


func _test_air_item() -> void:
	var field := _make_field(_read_map()["items"])
	var place: ItemField.Place = null
	for candidate in field.places:
		if candidate.height > 0.0:
			place = candidate
	field.start()
	var below := _make_car(Transform3D(Basis.IDENTITY, place.at + Vector3.UP * 0.3), Script_.new())
	await _wait(1.0)
	_check("the item in the air cannot be taken from the ground", not place.kind.is_empty())
	below.free()
	var driver := Script_.new()
	driver.throttle = 1.0
	var car := _make_car(Transform3D(Basis.looking_at(Vector3.RIGHT), Vector3(24.0, 0.3, place.at.z)), driver)
	var taken := false
	for i in 60 * 6:
		await get_tree().physics_frame
		taken = taken or place.kind.is_empty()
	_check("a jump reaches it", taken)
	car.free()
	field.free()


func _test_slots() -> void:
	var driver := Script_.new()
	var car := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(0.0, 0.3, 0.0)), driver)
	var slot := car.slot
	_check("a Homing Missile item holds two missiles", slot.take("homing_missile") and slot.ammo == 2)
	_check("a car carries only one weapon", not slot.take("homing_missile") and not slot.take("mine") and slot.kind == "homing_missile" and slot.ammo == 2)
	car.health.take(50.0, null)
	car.turbo.charge = 0.1
	_check("Repair Kit and Turbo Cell work with a full slot", slot.take("repair_kit") and slot.take("turbo_cell") and absf(car.health.hp - 80.0) < 0.1 and car.turbo.charge == 1.0)
	var field := _make_field([[FLOOR.x, FLOOR.z, 0.0], [FLOOR.x + 90.0, FLOOR.z, 0.0], [FLOOR.x - 90.0, FLOOR.z, 0.0]])
	field.start()
	field.places[0].kind = "heavy_rocket"
	await _wait(0.3)
	_check("a weapon stays on its pad while the slot is full", field.places[0].kind == "heavy_rocket")
	slot.clear()
	await _wait(0.2)
	_check("and is taken when the slot is empty", slot.kind == "heavy_rocket" and slot.ammo == 1 and field.places[0].kind.is_empty())
	_check("another pad gets a Heavy Rocket at once", field.count("heavy_rocket") >= 1 and field.count("repair_kit") >= 1)
	field.free()
	car.free()


func _test_missile() -> void:
	var driver := Script_.new()
	var shooter := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(0.0, 0.3, 0.0)), driver)
	var target := _make_car(Transform3D(Basis.IDENTITY.rotated(Vector3.UP, PI / 2.0), FLOOR + Vector3(5.0, 0.3, -45.0)), Script_.new())
	shooter.slot.take("homing_missile")
	await _wait(0.7)
	_check("the lock needs a second", shooter.slot.target == target and shooter.slot.lock > 0.4 and shooter.slot.lock < 1.0)
	await _wait(0.6)
	(target.driver as Script_).throttle = 1.0
	await _wait(0.4)
	driver.fire_slot = true
	await _wait(2.5)
	_check("a locked missile hits a car that drives straight on", absf(target.health.max_hp - target.health.hp - 15.0) < 0.1, "%.0f HP" % target.health.hp)
	_check("one click fires one missile", shooter.slot.ammo == 1)
	shooter.free()
	target.free()


## A sharp turn at the right moment shakes off the missile.
func _test_escape() -> void:
	var driver := Script_.new()
	var dodger := Script_.new()
	var shooter := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(0.0, 0.3, 0.0)), driver)
	var target := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(0.0, 0.3, -30.0)), dodger, "stinger")
	shooter.slot.take("homing_missile")
	dodger.throttle = 1.0
	driver.throttle = 1.0
	await _wait(2.6)
	var locked := shooter.slot.lock >= 1.0
	driver.fire_slot = true
	var escaped := true
	for i in 60 * 4:
		await get_tree().physics_frame
		for missile: Missile in get_tree().get_nodes_in_group(&"missiles"):
			if missile.global_position.distance_to(target.global_position) < 18.0:
				dodger.steer = 1.0
	escaped = target.health.hp == target.health.max_hp
	_check("a sharp turn shakes off a missile", locked and escaped, "locked %s, %.0f HP" % [locked, target.health.hp])
	shooter.free()
	target.free()


func _test_rocket() -> void:
	var driver := Script_.new()
	var shooter := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(0.0, 0.3, 0.0)), driver)
	var target := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(0.0, 0.3, -35.0)), Script_.new())
	var beside := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(4.0, 0.3, -34.0)), Script_.new())
	var far := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(12.0, 0.3, -35.0)), Script_.new())
	shooter.slot.take("heavy_rocket")
	await _wait(0.4)
	driver.fire_slot = true
	await _wait(1.5)
	var side := beside.health.max_hp - beside.health.hp
	_check("a Heavy Rocket deals 35 damage", absf(target.health.max_hp - target.health.hp - 35.0) < 0.1, "%.0f HP" % target.health.hp)
	_check("and up to 20 to cars within 5 m", side >= 10.0 and side <= 20.0 and far.health.hp == far.health.max_hp, "%.0f damage" % side)
	_check("the slot is empty afterwards", shooter.slot.kind.is_empty())
	for car: Car in [shooter, target, beside, far]:
		car.free()


func _test_mine() -> void:
	var driver := Script_.new()
	var car := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(0.0, 0.3, 0.0)), driver)
	car.slot.take("mine")
	driver.throttle = 1.0
	await _wait(1.0)
	driver.fire_slot = true
	await _wait(0.5)
	var mines := get_tree().get_nodes_in_group(&"mines")
	_check("a mine lies on the ground behind the car", mines.size() == 1 and absf(mines[0].global_position.y - Mine.LIE_HEIGHT) < 0.05 and mines[0].global_position.z > car.global_position.z + 3.0)
	_check("a fresh mine is not armed", mines.size() == 1 and not mines[0].is_armed)
	await _wait(1.0)
	var chaser_driver := Script_.new()
	chaser_driver.throttle = 1.0
	var chaser := _make_car(Transform3D(Basis.IDENTITY, Vector3(mines[0].global_position.x, 0.3, mines[0].global_position.z + 14.0)), chaser_driver)
	await _wait(2.5)
	_check("the next car drives into it for 22 damage", absf(chaser.health.max_hp - chaser.health.hp - 22.0) < 0.1 and chaser.health.last_attacker() == car, "%.0f HP" % chaser.health.hp)
	chaser.free()
	driver.fire_slot = false
	await _wait(0.1)
	driver.fire_slot = true
	await _wait(0.2)
	driver.fire_slot = false
	await _wait(25.5)
	_check("a mine disappears after 25 seconds", get_tree().get_nodes_in_group(&"mines").is_empty())
	car.free()


func _test_mine_on_slope() -> void:
	var driver := Script_.new()
	var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(0.0, 5.0, 4.0)), driver)
	car.slot.take("mine")
	await _wait(0.6)
	driver.fire_slot = true
	await _wait(1.2)
	var mines := get_tree().get_nodes_in_group(&"mines")
	_check("a mine also lies on the crane deck", mines.size() == 1 and absf(mines[0].global_position.y - 4.5 - Mine.LIE_HEIGHT) < 0.1)
	for mine in mines:
		mine.free()
	car.free()


func _test_no_drop() -> void:
	var field := _make_field([[FLOOR.x + 60.0, FLOOR.z, 0.0], [FLOOR.x + 90.0, FLOOR.z, 0.0]])
	field.start()
	var car := _make_car(Transform3D(Basis.IDENTITY, FLOOR + Vector3(0.0, 0.3, 0.0)), Script_.new())
	car.slot.take("mine")
	await _wait(0.3)
	car.health.take(999.0, null)
	await _wait(0.5)
	_check("a destroyed car loses its weapon and leaves no item behind", field.places.size() == 2 and car.slot.is_empty())
	car.free()
	field.free()


func _test_marks() -> void:
	var effects := Effects.new()
	var impacts := BulletImpacts.new(effects)
	_world.add_child(effects)
	_world.add_child(impacts)
	var driver := Script_.new()
	var results := PackedStringArray()
	var ok := true
	for id: String in ["ember", "ironhorn", "stinger"]:
		var car := _make_car(Transform3D(Basis.looking_at(Vector3(0.0, 0.0, -1.0)), Vector3(48.0, 0.3, -28.0)), driver, id)
		car.gun.fired.connect(func(from: Vector3, _to: Vector3, hit: Dictionary) -> void:
			if not hit.is_empty():
				impacts.strike(from, hit, car.data.weapon))
		var before := impacts.count()
		driver.fire = true
		await _wait(0.6)
		driver.fire = false
		var added := impacts.count() - before
		ok = ok and added >= 3
		results.append("%s %d" % [id, added])
		car.free()
		await _wait(0.1)
	_check("bullets leave marks on the warehouse wall", ok, ", ".join(results))
	await _wait(BulletImpacts.LIFE + 0.5)
	_check("marks fade away", impacts.count() == 0)
	impacts.free()
	effects.free()


## The real game on this map: drive, collect, fire and change the map.
func _test_game() -> void:
	_world.free()
	Maps.chosen = "sunset_docks"
	get_tree().paused = false
	var game: Node = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await game.loaded
	_check("the game starts on Sunset Docks with music", game.arena.map["id"] == "sunset_docks" and Music._wanted and game.items.places.size() == 14 and game.items.count("repair_kit") >= 1)
	var driver := Script_.new()
	game._start_driving()
	game.player.driver = driver
	var wrong := PackedStringArray()
	for kind: String in ["homing_missile", "mine", "heavy_rocket"]:
		game.player.slot.clear()
		game.player.slot.take(kind)
		driver.fire_slot = true
		await _wait(0.2)
		driver.fire_slot = false
		await _wait(0.6)
		if game._view.item_view._shots.is_empty() and kind == "mine":
			wrong.append("the mine is not drawn")
	await _wait(4.0)
	_check("all three weapons can be fired in the game", wrong.is_empty(), ", ".join(wrong))
	_check("the music stops while driving", not Music._wanted and not Music.is_audible())
	game.queue_free()
