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
	&"pause": [KEY_P, KEY_ESCAPE],
}


static func register() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: Key in KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
