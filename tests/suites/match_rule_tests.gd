extends TestBase
## What a match is made of, without a running game: the setup, the count and the resolution that adapts.

const FLOOR_AT := Transform3D(Basis.IDENTITY, Vector3(3000.0, 0.5, 0.0))


func run() -> void:
	_test_setup()
	_test_tally()
	_test_auto_scale()


func _test_setup() -> void:
	var wrong := PackedStringArray()
	for round_now in 60:
		MatchSetup.car_id = ["ember", "ironhorn", "stinger", "talon"].pick_random()
		MatchSetup.car_count = randi_range(2, 4)
		if randi() % 3 == 0:
			MatchSetup.shuffle()
		else:
			MatchSetup.swap_rival(randi() % (MatchSetup.car_count - 1))
		var list := MatchSetup.opponents()
		var cars := {MatchSetup.car_id: true}
		for id: String in list:
			cars[Bots.info(id)["car"]] = true
		if list.size() != MatchSetup.car_count - 1 or cars.size() != MatchSetup.car_count:
			wrong.append("%s with %s, %d cars" % [list, MatchSetup.car_id, MatchSetup.car_count])
	_check("no car drives twice in a match, whatever is chosen", wrong.is_empty(), ", ".join(wrong.slice(0, 3)))
	MatchSetup.car_count = 2
	MatchSetup.car_id = "ember"
	var before: String = MatchSetup.opponents()[0]
	var seen := {}
	for i in 3:
		MatchSetup.swap_rival(0)
		seen[MatchSetup.opponents()[0]] = true
	_check("changing a driver brings every other bot in turn", seen.size() == 3 and MatchSetup.opponents()[0] == before, ", ".join(seen.keys()))
	MatchSetup.mode = "team_deathmatch"
	_check("teams may use the same car", MatchSetup.rivals_free().size() == Bots.ids().size())
	MatchSetup.mode = "last_car_standing"
	_test_people()
	MatchSetup.car_count = 4
	var missing := PackedStringArray()
	for id: String in Bots.ids():
		if not ResourceLoader.exists("res://assets/ui/%s.png" % Bots.picture(id)) or not Bots.info(id).has("trait"):
			missing.append(id)
		for kind: String in ["win", "lose"]:
			if (Bots.info(id)["lines"].get(kind, []) as Array).size() < 3:
				missing.append("%s %s" % [id, kind])
	for id in Maps.IDS:
		if not ResourceLoader.exists("res://assets/ui/map_%s.webp" % id) or (Maps.arenas().has(id) and not ResourceLoader.exists("res://assets/ui/map_%s_view.webp" % id)):
			missing.append(id)
	_check("every bot and map has its picture, and bots have something to say at the end", missing.is_empty(), ", ".join(missing))


## Names, stories and the list of changes.
func _test_people() -> void:
	var missing := PackedStringArray()
	for id: String in Bots.ids():
		for key: String in ["real_name", "age", "country", "job", "chapters"]:
			if not Drivers.info(id).has(key):
				missing.append("%s %s" % [id, key])
		for picture: String in ["driver", "stand", "face"]:
			if not ResourceLoader.exists("res://assets/ui/%s_%s.webp" % [picture, id]):
				missing.append("%s of %s" % [picture, id])
		for chapter: Dictionary in Drivers.info(id).get("chapters", []):
			if chapter["title"] == "" or (chapter["text"] as String).length() > 175:
				missing.append("%s: %s" % [id, chapter["title"]])
	_check("every driver has all pictures, a country and a story that fits", missing.is_empty(), ", ".join(missing))
	Save.forget_all()
	var names := [Drivers.player_name(), Drivers.clean_name("  baby <b>Kokoro!  "), Drivers.clean_name("A very long name indeed"), Drivers.clean_name("???")]
	_check("a name only has signs the game can draw, and is never empty", names == ["PLAYER", "BABY BKOKORO", "A VERY LONG", "PLAYER"], str(names))
	var newest: String = NewsScreen.versions()[0]["version"]
	var fresh := NewsScreen.has_news()
	Save.write("seen_version", "0.6.1")
	var after_update := NewsScreen.has_news()
	NewsScreen.mark_seen()
	_check("the changes are shown once after an update, and not to a new player", not fresh and after_update and not NewsScreen.has_news())
	_check("the newest entry is about this version", newest == ProjectSettings.get_setting("application/config/version"), newest)
	Save.write("name", "KOKORO")


## Only the numbers, without a map.
func _test_tally() -> void:
	var list: Array[Car] = []
	for i in 4:
		var car := _make_car(FLOOR_AT.translated(Vector3(i * 12.0, 0.0, 0.0)), Driver.new())
		car.title = "ABCD"[i]
		list.append(car)
	var a := list[0]
	var b := list[1]
	var c := list[2]
	var d := list[3]
	var tally := Tally.new()
	for car in list:
		tally.add(car)
	_check("an untouched Deathmatch is a draw", tally.winner() == null and tally.place_of(d) == 1)
	tally.time = 20.0
	tally.hurt(b, 30.0, c)
	tally.time = 22.0
	tally.hurt(b, 70.0, a)
	tally.hurt(b, 5.0, b)
	tally.wreck(b, a)
	_check("a wreck counts for the killer, the victim and the helper", tally.of(a).kills == 1 and tally.of(b).deaths == 1 and tally.of(c).assists == 1 and tally.of(a).assists == 0 and is_equal_approx(tally.of(a).damage, 70.0) and tally.of(b).damage == 0.0)
	tally.hurt(b, 10.0, c)
	tally.time = 40.0
	tally.wreck(b, b)
	_check("help from long ago and driving into the water give nothing", tally.of(c).assists == 1 and tally.of(b).kills == 0 and tally.of(b).deaths == 2)
	_check("the rival is the one who hurt you the most", tally.rival_of(b) == a and tally.rival_of(d) == null)
	tally.wreck(a, d)
	_check("equal kills: the one with fewer deaths wins", tally.winner() == d and tally.place_of(a) == 2, "place of A %d" % tally.place_of(a))
	tally.of(a).deaths = 0
	_check("equal kills and deaths are a draw", tally.winner() == null)
	var single := Tally.new()
	single.respawns = false
	for car in list:
		single.add(car)
	single.time = 10.0
	single.wreck(c, a)
	single.time = 30.0
	single.wreck(d, b)
	a.health.hp = a.health.max_hp * 0.5
	var order := single.ranking().map(func(line: Tally.Line) -> String: return line.car.title)
	_check("one life: most HP first, then who lasted longest", "".join(order) == "BADC" and single.winner() == b and single.alive().size() == 2, "".join(order))
	for car in list:
		car.free()


## Feeds the automatic resolution with a made-up frame rate. Returns the scales it went through.
func _scale_after(scaler: AutoScale, seconds: float, rate_of: Callable, start := 0) -> int:
	var now := start
	while now < start + int(seconds * 1e6):
		scaler.watch(now, 60)
		now += int(1e6 / float(rate_of.call(scaler.scale)))
	scaler.pause()
	return now


func _test_auto_scale() -> void:
	var scaler := AutoScale.new()
	scaler.rules = Graphics.levels["auto_scale"]
	scaler.start(0.85, 0.6)
	_scale_after(scaler, 20.0, func(_scale: float) -> float: return 60.0)
	_check("a smooth game keeps its full resolution", scaler.scale == 0.85)
	# The graphics card is too slow: a smaller picture helps.
	var now := _scale_after(scaler, 30.0, func(scale: float) -> float: return 30.0 / (scale * scale))
	_check("a slow graphics card gets a smaller picture", scaler.scale < 0.78 and scaler.scale >= 0.6, "%.2f" % scaler.scale)
	_scale_after(scaler, 120.0, func(_scale: float) -> float: return 60.0, now)
	_check("the picture gets sharp again when there is room", is_equal_approx(scaler.scale, 0.85), "%.2f" % scaler.scale)
	# The first look comes soon, goes to the right size at once, and the next match starts with it.
	scaler.start(0.85, 0.6)
	var changes := [0]
	var slow := func(scale: float) -> float: return 30.0 / (scale * scale)
	now = 0
	while now < 2_000_000:
		changes[0] += int(scaler.watch(now, 60))
		now += int(1e6 / float(slow.call(scaler.scale)))
	var found := scaler.scale
	scaler.start(0.85, 0.6)
	_check("the right size is found before the countdown ends, in one change, and remembered", changes[0] == 1 and found < 0.75 and scaler.scale == found, "%.2f after %d changes" % [found, changes[0]])
	scaler.show_full()
	_check("the FPS test always uses the full resolution", scaler.scale == 0.85)
	scaler.known = 1.0
	scaler.start(0.85, 0.6)
	_scale_after(scaler, 12.0, func(_scale: float) -> float: return 40.0)
	_check("when a smaller picture does not help it stays sharp", scaler.scale == 0.85, "%.2f" % scaler.scale)
	scaler.start(1.0, 1.0)
	_scale_after(scaler, 12.0, func(_scale: float) -> float: return 20.0)
	_check("Low and High never change their resolution", scaler.scale == 1.0 and not Graphics.levels["high"].has("lowest_scale") and not Graphics.levels["low"].has("lowest_scale"))
