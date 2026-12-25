class_name WebPage
extends RefCounted
## Talks to the loading screen of the web page, tools/web/shell.html. Does nothing elsewhere.


static func show_step(part: float, text: String) -> void:
	_run("step(%f, %s)" % [part, JSON.stringify(text)])


## Shows the loading screen again, with the picture of another map.
static func open_map(id: String) -> void:
	_run("open(%s)" % JSON.stringify(id))


static func finish() -> void:
	_run("finish()")


static func _run(call: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.rustBrawl && rustBrawl.%s" % call)
