class_name FullscreenSwitch
extends Node
## Makes its button turn fullscreen on and off. The text always tells what a press does, also after
## the player left fullscreen with a key of the browser.

const LOOK_EVERY := 0.25  ## Seconds

var _button: Button
var _wait: float = 0.0


func _init(button: Button) -> void:
	_button = button
	_button.visible = WebPage.can_fill_screen()
	_button.pressed.connect(WebPage.switch_fullscreen)
	_button.add_child(self)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or not _button.is_visible_in_tree():
		return
	_wait = LOOK_EVERY
	_button.text = "WINDOWED" if WebPage.fills_screen() else "FULLSCREEN"
