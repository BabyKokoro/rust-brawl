class_name Drivers
extends RefCounted
## The people behind the wheel: who they are and why they race. The texts are in data/drivers.json.

const PLAYER := "PLAYER"
const LONGEST_NAME := 12


static func info(id: String) -> Dictionary:
	return Rules.read("drivers")[id]


## Every car belongs to one driver, and that is the bot that knows it best.
static func of_car(car: CarData) -> String:
	return MatchSetup.bot_for(car)


static func portrait(id: String) -> Texture2D:
	return UiStyle.icon("driver_%s" % id)


## The name that everybody sees in a match.
static func player_name() -> String:
	return Save.read("name", PLAYER)


static func has_name() -> bool:
	return Save.read("name", "") != ""


static func set_player_name(text: String) -> void:
	Save.write("name", clean_name(text))


## Only signs that the font of the game has. An empty name becomes PLAYER.
static func clean_name(text: String) -> String:
	var name := ""
	for letter in text.strip_edges().to_upper():
		if letter in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 _-.":
			name += letter
	name = name.strip_edges().left(LONGEST_NAME).strip_edges()
	return name if name != "" else PLAYER
