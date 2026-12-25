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
	&"fire_slot": [KEY_K],
	&"switch_slot": [KEY_Q],
	&"swap": [KEY_E],
	&"pause": [KEY_P, KEY_ESCAPE],
}


const MOUSE := {
	&"fire": [MOUSE_BUTTON_LEFT],
	&"fire_slot": [MOUSE_BUTTON_RIGHT],
	&"switch_slot": [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN],
}


static func register() -> void:
	if InputMap.has_action(&"fire"):
		return
	for action: StringName in KEYS:
		InputMap.add_action(action)
		for key: Key in KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
	for action: StringName in MOUSE:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for button: MouseButton in MOUSE[action]:
			var click := InputEventMouseButton.new()
			click.button_index = button
			InputMap.action_add_event(action, click)
