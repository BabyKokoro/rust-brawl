extends TestBase
## Items, the weapon slot, missiles and mines.


func run() -> void:
	_test_item_luck()
	await _test_item_field()
	await _test_air_item()
	await _test_slots()
	await _test_missile()
	await _test_escape()
	await _test_rocket()
	await _test_mine()
	await _test_mine_on_slope()
	await _test_no_drop()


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
	_check("a car carries two weapons and no more", slot.take("mine") and not slot.take("heavy_rocket") and slot.held.size() == 2 and slot.kind == "homing_missile" and slot.ammo == 2)
	driver.next_item = true
	await _wait(0.02)
	driver.next_item = false
	await _wait(0.1)
	_check("the wheel changes to the other weapon and keeps both", slot.kind == "mine" and slot.kind_at(1) == "homing_missile" and slot.held[1].ammo == 2)
	driver.fire_slot = true
	await _wait(0.1)
	driver.fire_slot = false
	_check("after the last shot the other weapon is chosen", slot.kind == "homing_missile" and slot.held.size() == 1)
	slot.take("homing_missile")
	get_tree().call_group(&"mines", &"free")
	car.health.take(50.0, null)
	car.turbo.charge = 0.1
	_check("Repair Kit and Turbo Cell work with full slots", slot.take("repair_kit") and slot.take("turbo_cell") and absf(car.health.hp - 80.0) < 0.1 and car.turbo.charge == 1.0)
	var field := _make_field([[FLOOR.x, FLOOR.z, 0.0], [FLOOR.x + 90.0, FLOOR.z, 0.0], [FLOOR.x - 90.0, FLOOR.z, 0.0]])
	field.start()
	field.places[0].kind = "heavy_rocket"
	await _wait(0.3)
	_check("a weapon stays on its pad while both slots are full", field.places[0].kind == "heavy_rocket")
	slot.clear()
	await _wait(0.2)
	_check("and is taken when a slot is free", slot.kind == "heavy_rocket" and slot.ammo == 1 and field.places[0].kind.is_empty())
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
