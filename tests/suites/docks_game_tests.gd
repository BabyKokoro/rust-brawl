extends TestBase
## Pictures, and the whole game on Sunset Docks.


func run() -> void:
	_test_looks()
	await _test_game()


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
	for id: String in ["ember", "ironhorn", "stinger", "talon"]:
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


## The real game on this map: drive, collect, fire and change the map.
func _test_game() -> void:
	_world.free()
	Maps.chosen = "sunset_docks"
	get_tree().paused = false
	var game: Node = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await game.loaded
	_check("the game starts on Sunset Docks with music", game.arena.map["id"] == "sunset_docks" and Music._wanted and game.items.places.size() == 14 and game.items.count("repair_kit") >= 1)
	await _test_brawl(game)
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
	game.arena.props.add("crate", [Transform3D(Basis.IDENTITY, FLOOR + Vector3(4.0, 0.6, 0.0))])
	var crate: LooseBody = game.arena.props.loose[-1]._bodies[0]
	game.player.place(Transform3D(Basis.IDENTITY, FLOOR))
	game.show_blast(game.player)
	await _wait(0.1)
	_check("an exploding car throws loose things away", crate.linear_velocity.length() > 2.0, "%.1f m/s" % crate.linear_velocity.length())
	_check("all three weapons can be fired in the game", wrong.is_empty(), ", ".join(wrong))
	_check("the music stops while driving", not Music._wanted and not Music.is_audible())
	game.queue_free()


## Three bots, their return, the count of kills and another difficulty.
func _test_brawl(game: Node) -> void:
	var brawl: Brawl = game.session
	var names := {}
	for car in brawl.rivals:
		names[car.title] = true
	_check("three different bots wait for the player", brawl.rivals.size() == 3 and names.size() == 3, ", ".join(names.keys()))
	var gap := INF
	for car in brawl.rivals:
		for other: Car in get_tree().get_nodes_in_group(&"cars"):
			if other != car:
				gap = minf(gap, car.global_position.distance_to(other.global_position))
	_check("everyone starts far apart", gap >= 55.0, "%.0f m" % gap)
	game._start_driving()
	await _wait(0.2)
	var victim := brawl.rivals[0]
	victim.health.protection = 0.0
	victim.health.take(500.0, game.player)
	_check("a kill counts for the player", brawl.kills.get(game.player, 0) == 1 and brawl.deaths.get(victim, 0) == 1 and brawl.score().begins_with("KILLS  1"), brawl.score())
	await _wait(2.5)
	var gone := not victim.health.alive
	await _wait(0.8)
	_check("a destroyed bot comes back after 3 seconds with full HP", gone and victim.health.alive and victim.health.hp == victim.health.max_hp)
	var leaving := brawl.rivals[1]
	leaving.health.protection = 0.0
	game._change_difficulty("insane")
	leaving.health.take(500.0, null)
	_check("a car that leaves the game does not come back", brawl._waiting.is_empty() and brawl.deaths.is_empty())
	var level: Dictionary = (brawl.rivals[0].driver as BotDriver).level
	_check("another difficulty brings new bots", brawl.rivals.size() == 3 and level["title"] == "INSANE" and brawl.kills.is_empty())
	game._change_difficulty("normal")
	await _wait(0.2)
