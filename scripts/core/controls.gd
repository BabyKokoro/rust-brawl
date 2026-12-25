class_name Controls
extends RefCounted
## Default keys. See docs/DESIGN.md, section 9.

const KEYS := {
	&"accelerate": [KEY_W, KEY_UP],
	&"brake": [KEY_S, KEY_DOWN],
	&"steer_left": [KEY_A, KEY_LEFT],
	&"steer_right": [KEY_D, KEY_RIGHT],
	&"drift": [KEY_SPACE],
	&"turbo": [KEY_SHIFT],
	&"look_back": [KEY_C],
	&"unstick": [KEY_R],
	&"ability": [KEY_F],
	&"fire_auto": [KEY_J],
	&"pause": [KEY_P, KEY_ESCAPE],
}


static func register() -> void:
	if not InputMap.has_action(&"fire"):
		InputMap.add_action(&"fire")
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event(&"fire", click)
	for action: StringName in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: Key in KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
