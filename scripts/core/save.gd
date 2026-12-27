class_name Save
extends RefCounted
## Small things the game remembers on this device: the name of the player and the last version that was seen.
## In the browser every game of the same address shares one storage, so the key carries the name of this game.

const KEY := "rust-brawl-save"
const FILE := "user://save.json"

static var is_temporary: bool = false  ## The tests must not touch what a player has saved.
static var _values: Variant = null


static func read(name: String, otherwise: Variant) -> Variant:
	return _all().get(name, otherwise)


static func write(name: String, value: Variant) -> void:
	_all()[name] = value
	if is_temporary:
		return
	var text := JSON.stringify(_values)
	if OS.has_feature("web"):
		# A private window can refuse to store anything. The game goes on without it.
		JavaScriptBridge.eval("try { localStorage.setItem(%s, %s) } catch (e) {}" % [JSON.stringify(KEY), JSON.stringify(text)])
		return
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	if file:
		file.store_string(text)


static func forget_all() -> void:
	_values = {}


static func _all() -> Dictionary:
	if _values == null:
		var text: Variant = ""
		if is_temporary:
			pass
		elif OS.has_feature("web"):
			text = JavaScriptBridge.eval("(function () { try { return localStorage.getItem(%s) || '' } catch (e) { return '' } })()" % JSON.stringify(KEY))
		elif FileAccess.file_exists(FILE):
			text = FileAccess.get_file_as_string(FILE)
		var parsed: Variant = JSON.parse_string(text) if text is String and text != "" else null
		_values = parsed if parsed is Dictionary else {}
	return _values
