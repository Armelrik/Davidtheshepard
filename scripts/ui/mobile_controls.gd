extends Control
## Separate touch fingers for movement, camera and action buttons.
const PauseMenu := preload("res://scripts/ui/pause_menu.gd")
const ACTIONS := ["move_left", "move_right", "move_forward", "move_back"]
const RADIUS := 66.0
const DEADZONE := 0.13
var camera: Camera3D
var move_finger := -1
var look_finger := -1
var pinch_finger := -1
var _look_position := Vector2.ZERO
var _pinch_position := Vector2.ZERO
var action_fingers: Dictionary = {}
var stick := Vector2.ZERO
var _talk_available := false
var _interaction_caption := "Parler"

static func enabled() -> bool:
	return OS.has_feature("web") or OS.has_feature("ios") or OS.has_feature("android") or DisplayServer.is_touchscreen_available()

func _ready() -> void:
	add_to_group(PauseMenu.TOUCH_GROUP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)

func control_scale() -> float:
	return clampf(minf(size.x / 1280.0, size.y / 720.0), 0.4, 1.0)

func joystick_center() -> Vector2:
	var scale_factor := control_scale()
	return Vector2(110 * scale_factor, size.y - 100 * scale_factor)

func button_centers() -> Dictionary:
	var s := control_scale()
	return {
		"call_flock": Vector2(size.x - 106 * s, size.y - 105 * s),
		"restart": Vector2(size.x - 235 * s, size.y - 48 * s),
		"reset_camera": Vector2(size.x - 235 * s, size.y - 135 * s),
		"zoom_in": Vector2(size.x - 48 * s, size.y - 211 * s),
		"zoom_out": Vector2(size.x - 145 * s, size.y - 211 * s),
	}

func radius_for(action: String) -> float:
	return (51.0 if action == "call_flock" else 38.0) * control_scale()

func set_talk_available(available: bool, caption := "Parler") -> void:
	if _talk_available == available and _interaction_caption == caption:
		return
	_talk_available = available
	_interaction_caption = caption
	queue_redraw()

func _draw() -> void:
	var center := joystick_center()
	var s := control_scale()
	draw_circle(center, (RADIUS + 13) * s, Color("#172a24bb"))
	draw_arc(center, (RADIUS + 13) * s, 0, TAU, 48, Color("#dce8dfbb"), 2, true)
	draw_circle(center + stick * RADIUS * s, 30 * s, Color("#b7d2c2e0"))
	var font := ThemeDB.fallback_font
	var names := {"call_flock":_interaction_caption if _talk_available else "Appeler", "restart":"Rejouer", "reset_camera":"Nord", "zoom_in":"+", "zoom_out":"−"}
	var centers := button_centers()
	for action in centers:
		var pos: Vector2 = centers[action]
		var r := radius_for(action)
		var held: bool = action in action_fingers.values()
		var fill := Color("#416b60e8") if action == "call_flock" else Color("#172a24cc")
		if held:
			fill = Color("#628b7a")
		draw_circle(pos, r, fill)
		draw_arc(pos, r, 0, TAU, 40, Color("#f8ecd0b0"), 2, true)
		var title: String = names[action]
		var fs := maxi(11, roundi((20.0 if action == "call_flock" else 17.0) * s))
		var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		while width > r * 1.75 and fs > 8:
			fs -= 1
			width = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, pos + Vector2(-width / 2, 6 * s), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#fff9e8"))

func _input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			begin_touch(event.index, event.position)
		else:
			end_touch(event.index)
	elif event is InputEventScreenDrag:
		if event.index == move_finger:
			set_stick(event.position)
		elif event.index == look_finger or event.index == pinch_finger:
			_drag_camera(event.index, event.position, event.relative)

func begin_touch(index: int, pos: Vector2) -> void:
	if get_tree().paused or PauseMenu.pause_rect(size).has_point(pos):
		return
	if index == move_finger or index == look_finger or index == pinch_finger or action_fingers.has(index):
		return
	if move_finger == -1 and pos.distance_to(joystick_center()) <= (RADIUS + 30) * control_scale():
		move_finger = index
		set_stick(pos)
		return
	var centers := button_centers()
	for action in centers:
		if pos.distance_to(centers[action]) <= radius_for(action):
			action_fingers[index] = action
			queue_redraw()
			match action:
				"call_flock":
					Input.action_press(action)
				"restart":
					# Existing standalone controls tests/fixtures can still exercise the action.
					# A live chapter asks for confirmation rather than erasing progress immediately.
					var menu := get_tree().get_first_node_in_group(PauseMenu.MENU_GROUP)
					if is_instance_valid(menu):
						menu.request_restart_from_game()
					else:
						Input.action_press(action)
				"reset_camera":
					if is_instance_valid(camera): camera.reset_view()
				"zoom_in":
					if is_instance_valid(camera): camera.zoom(1.0)
				"zoom_out":
					if is_instance_valid(camera): camera.zoom(-1.0)
			return
	if pos.x >= size.x * 0.5:
		if look_finger == -1:
			look_finger = index
			_look_position = pos
		elif pinch_finger == -1:
			pinch_finger = index
			_pinch_position = pos

func _drag_camera(index: int, pos: Vector2, relative: Vector2) -> void:
	if pinch_finger == -1:
		_look_position = pos
		if is_instance_valid(camera):
			camera.orbit(relative)
		return
	var before := _look_position.distance_to(_pinch_position)
	if index == look_finger:
		_look_position = pos
	else:
		_pinch_position = pos
	var after := _look_position.distance_to(_pinch_position)
	if is_instance_valid(camera):
		# Distance change, not absolute finger separation: no jump on second touch.
		camera.zoom(clampf((after - before) / (48.0 * control_scale()), -2.0, 2.0))

func end_touch(index: int) -> void:
	if index == move_finger:
		move_finger = -1
		clear_stick()
	if index == look_finger:
		look_finger = pinch_finger
		_look_position = _pinch_position
		pinch_finger = -1
	elif index == pinch_finger:
		pinch_finger = -1
	if action_fingers.has(index):
		var action: String = action_fingers[index]
		action_fingers.erase(index)
		queue_redraw()
		if action in ["call_flock", "restart"] and action not in action_fingers.values():
			Input.action_release(action)

func set_stick(pos: Vector2) -> void:
	stick = ((pos - joystick_center()) / (RADIUS * control_scale())).limit_length()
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
	pinch_finger = -1
	_look_position = Vector2.ZERO
	_pinch_position = Vector2.ZERO
	for action in action_fingers.values():
		if action in ["call_flock", "restart"]:
			Input.action_release(action)
	action_fingers.clear()
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_PAUSED:
		cancel_all()

func _exit_tree() -> void:
	cancel_all()
