extends RefCounted

static func install() -> void:
	var bindings := {
		"move_left": [KEY_A, KEY_Q, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_forward": [KEY_W, KEY_Z, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"call_flock": [KEY_E, KEY_SPACE],
		"restart": [KEY_R],
	}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for code in bindings[action]:
			var event := InputEventKey.new()
			event.keycode = code
			if not InputMap.action_has_event(action, event):
				InputMap.action_add_event(action, event)
