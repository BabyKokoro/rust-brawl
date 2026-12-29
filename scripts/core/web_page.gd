class_name WebPage
extends RefCounted
## Talks to the web page, tools/web/shell.html: its loading screen, fullscreen, and the lock of the mouse.
## Only fullscreen also works outside the browser.

static var _on_mouse: JavaScriptObject  ## The page only calls back as long as this is kept.


static func show_step(part: float, text: String) -> void:
	_run("step(%f, %s)" % [part, JSON.stringify(text)])


## Shows the loading screen again, with the picture of another map.
static func open_map(id: String) -> void:
	_run("open(%s)" % JSON.stringify(id))


static func finish() -> void:
	_run("finish()")


static func can_fill_screen() -> bool:
	return not OS.has_feature("web") or _ask("canFillScreen()")


static func fills_screen() -> bool:
	if OS.has_feature("web"):
		return _ask("fillsScreen()")
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


static func switch_fullscreen() -> void:
	_run("switchFullscreen()")
	if not OS.has_feature("web"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fills_screen() else DisplayServer.WINDOW_MODE_FULLSCREEN)


## Asks the browser for the mouse, or gives it back. The browser may refuse for a moment.
static func hold_mouse(on: bool) -> void:
	_run("holdMouse(%s)" % on)


## Calls the action with true or false whenever the browser locks or frees the mouse.
static func watch_mouse(action: Callable) -> void:
	_on_mouse = JavaScriptBridge.create_callback(func(values: Array) -> void: action.call(values[0]))
	JavaScriptBridge.get_interface("rustBrawl").watchMouse(_on_mouse)


static func _ask(question: String) -> bool:
	return JavaScriptBridge.eval("!!(window.rustBrawl && rustBrawl.%s)" % question)


static func _run(call: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.rustBrawl && rustBrawl.%s" % call)
