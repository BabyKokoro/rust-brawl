class_name MouseLock
extends Node
## Keeps the mouse inside the game while someone drives, so it can never leave the window.
## Esc always frees it, because the browser wants it that way. Then the game has to pause.

signal lost  ## Esc or another window took the mouse away.

const ASK_AGAIN := 0.25  ## Seconds. Right after Esc the browser refuses for about a second.

var is_locked: bool = false

var _wanted: bool = false
var _wait: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"):
		WebPage.watch_mouse(_on_changed)


func hold() -> void:
	_wanted = true
	_ask()


func release() -> void:
	_wanted = false
	is_locked = false
	WebPage.hold_mouse(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Until the browser agrees the cursor is hidden, and the crosshair follows it.
func _ask() -> void:
	_wait = ASK_AGAIN
	if OS.has_feature("web"):
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		WebPage.hold_mouse(true)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		is_locked = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


func _on_changed(now: bool) -> void:
	var was := is_locked
	is_locked = now
	if was and not now and _wanted:
		_wanted = false
		lost.emit()


func _process(delta: float) -> void:
	if not _wanted or is_locked:
		return
	_wait -= delta
	if _wait <= 0.0:
		_ask()
