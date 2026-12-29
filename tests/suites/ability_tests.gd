extends TestBase
## The special moves of all cars.

## Runs every automated test without a screen.
## Usage: godot --headless --path . --fixed-fps 60 res://tests/run_tests.tscn

const EMBER := "res://data/cars/ember.tres"


func run() -> void:
	await _test_abilities()
	await _test_holding_the_button()


func _test_abilities() -> void:
	for id: String in ["ironhorn", "stinger", "talon"]:
		var data: CarData = load("res://data/cars/%s.tres" % id)
		_check("%s data is valid" % id, data.validate().is_empty() and data.weapon.validate().is_empty(), ", ".join(data.validate() + data.weapon.validate()))

	# EMBER: 36 damage in three seconds, without heat.
	var driver := Script_.new()
	var car := _make_car(Transform3D(Basis.IDENTITY, Vector3(6300.0, 0.2, 0.0)), driver)
	var target := _make_car(Transform3D(Basis.IDENTITY, Vector3(6300.0, 0.2, -20.0)), Script_.new())
	driver.aim = Vector3(6300.0, 1.0, -20.0)
	await _wait(0.5)
	driver.ability = true
	await _wait(0.2)
	_check("an ability needs a full meter", car.ability.state == Ability.State.CHARGING)
	driver.ability = false
	car.ability.charge = 1.0
	await _wait(0.1)
	driver.ability = true
	await _wait(0.3)
	_check("an ability warns before it starts", car.ability.state == Ability.State.WARNING and target.health.hp == 100.0)
	var near := _make_car(Transform3D(Basis.IDENTITY, Vector3(6304.5, 0.2, 1.0)), Script_.new())
	await _wait(0.4)
	var before := car.health.hp
	var hit := {"collider": car, "position": car.global_position}
	near.gun._strike(hit, near.global_position, Vector3.LEFT, 10.0)
	var guarded := before - car.health.hp
	await _wait(3.0)
	var dealt := 100.0 - target.health.hp
	_check("the whirlwind only cuts cars within 6 metres and stops half of the bullets", is_equal_approx(guarded, 5.0) and near.health.hp < 90.0 and near.health.hp > 80.0, "%.1f HP left nearby" % near.health.hp)
	near.free()
	_check("Bullet Storm deals at most 36 damage", dealt > 31.0 and dealt <= 36.5 and car.gun.heat == 0.0, "%.0f damage" % dealt)
	_check("the meter starts again after the ability", car.ability.state == Ability.State.CHARGING and car.ability.charge < 0.4, "%.2f" % car.ability.charge)
	car.free()
	target.free()

	# IRONHORN: 35 damage, a car thrown away and half damage from the front.
	driver = Script_.new()
	driver.throttle = 1.0
	car = _make_car(Transform3D(Basis.IDENTITY, Vector3(6400.0, 0.2, 0.0)), driver, "ironhorn")
	target = _make_car(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(6400.0, 0.2, -30.0)), Script_.new())
	var bystander := _make_car(Transform3D(Basis.IDENTITY, Vector3(6406.0, 0.2, -31.0)), Script_.new())
	await _wait(0.3)
	car.ability.charge = 1.0
	driver.ability = true
	await _wait(0.6)
	var own_hp := car.health.hp
	car.health.take(20.0, target)
	_check("Stampede halves damage from the front", absf(own_hp - car.health.hp - 8.5) < 0.1, "%.1f damage" % (own_hp - car.health.hp))
	var highest := 0.0
	for i in 100:
		await get_tree().physics_frame
		highest = maxf(highest, target.global_position.y)
	await _wait(0.5)
	_check("Stampede deals 35 damage", absf(target.health.hp - 65.0) < 0.5, "%.0f HP left" % target.health.hp)
	_check("Stampede throws the other car", highest > 1.0 and target.global_position.distance_to(Vector3(6400.0, 0.0, -30.0)) > 12.0, "%.1f m high, %.0f m away" % [highest, target.global_position.distance_to(Vector3(6400.0, 0.0, -30.0))])
	_check("the shock wave throws cars beside the crash", is_equal_approx(bystander.health.hp, 92.0) and bystander.global_position.distance_to(Vector3(6406.0, 0.0, -31.0)) > 4.0, "%.0f HP, %.0f m away" % [bystander.health.hp, bystander.global_position.distance_to(Vector3(6406.0, 0.0, -31.0))])
	bystander.free()
	_check("IRONHORN stays on its wheels", car.global_transform.basis.y.y > 0.9)
	car.free()
	target.free()

	# STINGER: turbo and weapons off for 2.5 seconds, and a cloud that poisons everyone else.
	driver = Script_.new()
	car = _make_car(Transform3D(Basis.IDENTITY, Vector3(6500.0, 0.2, 0.0)), driver, "stinger")
	var enemy := Script_.new()
	enemy.fire = true
	target = _make_car(Transform3D(Basis(Vector3.UP, 0.4), Vector3(6500.0, 0.2, -18.0)), enemy)
	bystander = _make_car(Transform3D(Basis.IDENTITY, Vector3(6503.8, 0.2, -18.0)), Script_.new())
	driver.aim = Vector3(6500.0, 1.0, -18.0)
	await _wait(0.5)
	car.ability.charge = 1.0
	driver.ability = true
	await _wait(0.6)
	_check("Venom Sting switches weapons off", target.health.hp > 86.0 and target.health.hp < 91.0 and target.shocked > 2.0 and not target.gun.firing, "%.0f HP, %.1f s" % [target.health.hp, target.shocked])
	_check("the cloud also poisons the car beside it", bystander.poison.time > 3.0 and bystander.shocked == 0.0)
	bystander.global_position.x += 40.0
	await _wait(2.6)
	_check("weapons work again after 2.5 seconds", target.shocked == 0.0 and target.gun.firing)
	await _wait(2.0)
	_check("leaving the cloud costs 16 HP in 4 seconds", absf(bystander.health.hp - 84.0) < 2.1 and bystander.poison.time == 0.0, "%.1f HP" % bystander.health.hp)
	await _wait(3.5)
	_check("staying in the cloud costs more", target.health.hp < 63.0 and target.health.hp > 55.0 and target.poison.time == 0.0, "%.1f HP" % target.health.hp)
	_check("the poison never hurts STINGER itself", car.poison.time == 0.0)
	bystander.free()
	target.place(Transform3D(Basis.IDENTITY, Vector3(6500.0, 0.2, -34.0)))
	target.health.reset()
	driver.aim = Vector3(6500.0, 1.0, -34.0)
	driver.ability = false
	car.ability.charge = 1.0
	await _wait(0.3)
	driver.ability = true
	await _wait(0.8)
	_check("Venom Sting does not reach beyond 25 metres", target.health.hp == 100.0)
	await _wait(4.0)
	target.health.reset()
	target.poison.clear()
	target.place(Transform3D(Basis.IDENTITY, Vector3(6500.0, 0.2, -10.0)))
	await _wait(0.1)
	_check("STINGER deals 40 percent more from behind", is_equal_approx(car.deal_damage(target, 8.0), 11.2))
	target.place(Transform3D(Basis(Vector3.UP, PI), Vector3(6500.0, 0.2, -10.0)))
	await _wait(0.1)
	_check("but not from the front", is_equal_approx(car.deal_damage(target, 8.0), 8.0))
	car.free()
	target.free()


func _key(action: StringName, down: bool) -> void:
	if down:
		Input.action_press(action)
	else:
		Input.action_release(action)


## The right mouse button aims while it is held and fires when it is let go. F cancels, and uses no item.
func _test_holding_the_button() -> void:
	var camera := ChaseCamera.new()
	_world.add_child(camera)
	camera.make_current()
	for id: String in ["stinger", "talon"]:
		var driver := PlayerDriver.new()
		var home := Vector3(6600.0, 0.2, 300.0)
		var car := _make_car(Transform3D(Basis.IDENTITY, home), driver, id)
		var move := car.ability as AimedAbility
		await _wait(0.2)
		move.charge = 1.0
		car.slot.take("mine")
		_key(&"ability", true)
		await _wait(0.5)
		var holds := move.is_ready() and car.input.is_aiming_skill
		_key(&"fire_slot", true)
		await _wait(0.1)
		var cancelled := not car.input.is_aiming_skill and not car.input.fire_slot
		_key(&"ability", false)
		await _wait(0.3)
		_check("%s: F cancels, and the meter and the item stay" % id, holds and cancelled and move.is_ready() and car.slot.kind == "mine")
		_key(&"fire_slot", false)
		await _wait(0.05)
		_key(&"fire_slot", true)
		await _wait(0.1)
		_key(&"fire_slot", false)
		_check("%s: pressed again, F uses the item" % id, car.slot.is_empty() and move.is_ready())
		_key(&"ability", true)
		await _wait(0.4)
		var still := move.is_ready()
		_key(&"ability", false)
		await _wait(0.1)
		_check("%s: holding the button aims, letting go fires" % id, still and move.state == Ability.State.WARNING and not car.input.is_aiming_skill)
		var at := car.global_position
		await _wait(0.5)
		var spot := move.chosen_spot()
		_check("%s: without a mouse it lands straight ahead, in reach" % id, absf(spot.x - at.x) < 0.5 and at.z - spot.z > 20.0 and at.z - spot.z < float(move.rules["range"]) + 0.5, str((spot - at).round()))
		await _wait(2.5)
		move.charge = 1.0
		_key(&"ability", true)
		await _wait(0.05)
		_key(&"ability", false)
		await _wait(0.1)
		_check("%s: a short press fires at once" % id, move.state == Ability.State.WARNING)
		car.free()
	# A car under the crosshair is followed until the venom leaves the tail.
	var script := Script_.new()
	var stinger := _make_car(Transform3D(Basis.IDENTITY, Vector3(6600.0, 0.2, 500.0)), script, "stinger")
	var prey := _make_car(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(6600.0, 0.2, 484.0)), Script_.new())
	await _wait(0.2)
	prey.linear_velocity = Vector3(-14.0, 0.0, 0.0)
	stinger.input.has_skill_point = true
	stinger.input.skill_point = prey.global_position
	stinger.input.skill_car = prey
	var venom := stinger.ability as VenomSting
	venom._on_triggered()
	venom._enter(Ability.State.WARNING)
	await _wait(0.6)
	_check("a car under the crosshair is still hit while it drives", prey.shocked > 1.5 and prey.global_position.distance_to(Vector3(6600.0, 0.2, 484.0)) > 3.0, "%.1f m away" % prey.global_position.distance_to(Vector3(6600.0, 0.2, 484.0)))
	stinger.free()
	prey.free()
	camera.queue_free()
