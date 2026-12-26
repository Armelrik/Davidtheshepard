extends Control
## Separate touch fingers for movement, camera and action buttons.
const ACTIONS := ["move_left", "move_right", "move_forward", "move_back"]
const RADIUS := 66.0
const DEADZONE := 0.13
var camera: Camera3D
var move_finger := -1
var look_finger := -1
var action_fingers: Dictionary = {}
var stick := Vector2.ZERO

static func enabled() -> bool:
	return OS.has_feature("web") or OS.has_feature("ios") or OS.has_feature("android") or DisplayServer.is_touchscreen_available()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)

func joystick_center() -> Vector2:
	return Vector2(110, size.y - 100)

func button_centers() -> Dictionary:
	return {
		"call_flock": Vector2(size.x - 106, size.y - 105),
		"restart": Vector2(size.x - 235, size.y - 48),
		"reset_camera": Vector2(size.x - 235, size.y - 135),
		"zoom_in": Vector2(size.x - 48, size.y - 211),
		"zoom_out": Vector2(size.x - 145, size.y - 211),
	}

func radius_for(action: String) -> float:
	return 51.0 if action == "call_flock" else 38.0

func _draw() -> void:
	var center := joystick_center()
	draw_circle(center, RADIUS + 13, Color("#172a24bb"))
	draw_arc(center, RADIUS + 13, 0, TAU, 48, Color("#e6d6a5bb"), 2, true)
	draw_circle(center + stick * RADIUS, 30, Color("#d7c68be0"))
	var font := ThemeDB.fallback_font
	var names := {"call_flock":"Appeler", "restart":"Rejouer", "reset_camera":"Nord", "zoom_in":"+", "zoom_out":"−"}
	var centers := button_centers()
	for action in centers:
		var pos: Vector2 = centers[action]
		var r := radius_for(action)
		draw_circle(pos, r, Color("#b08a43e8") if action == "call_flock" else Color("#172a24cc"))
		draw_arc(pos, r, 0, TAU, 40, Color("#f8ecd0b0"), 2, true)
		var title: String = names[action]
		var fs := 20 if action == "call_flock" else 17
		var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, pos + Vector2(-width / 2, 6), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#fff9e8"))

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			begin_touch(event.index, event.position)
		else:
			end_touch(event.index)
	elif event is InputEventScreenDrag:
		if event.index == move_finger:
			set_stick(event.position)
		elif event.index == look_finger and is_instance_valid(camera):
			camera.orbit(event.relative)

func begin_touch(index: int, pos: Vector2) -> void:
	if index == move_finger or index == look_finger or action_fingers.has(index):
		return
	if move_finger == -1 and pos.distance_to(joystick_center()) <= RADIUS + 30:
		move_finger = index
		set_stick(pos)
		return
	var centers := button_centers()
	for action in centers:
		if pos.distance_to(centers[action]) <= radius_for(action):
			action_fingers[index] = action
			match action:
				"call_flock", "restart":
					Input.action_press(action)
				"reset_camera":
					if is_instance_valid(camera): camera.reset_view()
				"zoom_in":
					if is_instance_valid(camera): camera.zoom(1.0)
				"zoom_out":
					if is_instance_valid(camera): camera.zoom(-1.0)
			return
	if look_finger == -1 and pos.x >= size.x * 0.5:
		look_finger = index

func end_touch(index: int) -> void:
	if index == move_finger:
		move_finger = -1
		clear_stick()
	if index == look_finger:
		look_finger = -1
	if action_fingers.has(index):
		var action: String = action_fingers[index]
		action_fingers.erase(index)
		if action in ["call_flock", "restart"] and action not in action_fingers.values():
			Input.action_release(action)

func set_stick(pos: Vector2) -> void:
	stick = ((pos - joystick_center()) / RADIUS).limit_length()
	var amount := maxf(0.0, (stick.length() - DEADZONE) / (1.0 - DEADZONE))
	var v := stick.normalized() * amount
	var strengths := [maxf(0, -v.x), maxf(0, v.x), maxf(0, -v.y), maxf(0, v.y)]
	for i in ACTIONS.size():
		if strengths[i] > 0.0:
			Input.action_press(ACTIONS[i], strengths[i])
		else:
			Input.action_release(ACTIONS[i])
	queue_redraw()

func clear_stick() -> void:
	stick = Vector2.ZERO
	for action in ACTIONS:
		Input.action_release(action)
	queue_redraw()

func cancel_all() -> void:
	if move_finger != -1:
		clear_stick()
	move_finger = -1
	look_finger = -1
	for action in action_fingers.values():
		if action in ["call_flock", "restart"]:
			Input.action_release(action)
	action_fingers.clear()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		cancel_all()

func _exit_tree() -> void:
	cancel_all()
