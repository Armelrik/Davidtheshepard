extends CanvasLayer
## Fictional arcade strength meter. No projectile physics, body targeting or faith score.
## Owns its modal pause only; chapter controller handles narrative progression.
signal completed(success: bool)
signal cancelled
signal throw_requested(success: bool, strength: float)

const MAX_ATTEMPTS := 3
const WINDOW_START := 0.30
const WINDOW_END := 0.70
const OPEN_GUARD := 0.20
const TOUCH_GROUP := "chapter_mobile_controls"
const PLAY_ACTIONS := ["move_left", "move_right", "move_forward", "move_back", "call_flock", "restart"]

class TimingGauge extends Control:
	var phase := 0.0
	func _draw() -> void:
		var area := Rect2(Vector2(4, 8), Vector2(maxf(1.0, size.x - 8), maxf(1.0, size.y - 16)))
		draw_rect(area, Color("#122820"))
		var zone := Rect2(area.position + Vector2(area.size.x * WINDOW_START, 0), Vector2(area.size.x * (WINDOW_END - WINDOW_START), area.size.y))
		draw_rect(zone, Color("#7d9d65"))
		draw_rect(zone, Color("#e8f4ce"), false, 2)
		draw_rect(area, Color("#d9c391"), false, 2)
		var cursor_x := area.position.x + area.size.x * phase
		draw_line(Vector2(cursor_x, area.position.y - 5), Vector2(cursor_x, area.end.y + 5), Color("#fff2c2"), 5, true)
		draw_circle(Vector2(cursor_x, area.position.y - 4), 4, Color("#fff2c2"))

var active := false
## Chapter can supply a visual presentation; standalone challenge stays immediate.
var playback_enabled := false
var playing_throw := false
var _pending_success := false
var _last_feedback := ""
var attempts_used := 0
var phase := 0.0
var _owns_pause := false
var _elapsed := 0.0
var _guard := 0.0
var _touch_index := -1
var _touch_button: Button
var root_control: Control
var overlay: ColorRect
var panel: PanelContainer
var title_label: Label
var hint_label: Label
var status_label: Label
var gauge: TimingGauge
var attempt_button: Button
var cancel_button: Button
var slow_button: Button
var slow_mode := false

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	root_control = Control.new()
	add_child(root_control)
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay = ColorRect.new()
	overlay.color = Color("#07181160")
	root_control.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var bottom := VBoxContainer.new()
	overlay.add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bottom.offset_bottom = -8
	bottom.alignment = BoxContainer.ALIGNMENT_END
	var center := CenterContainer.new()
	bottom.add_child(center)
	panel = PanelContainer.new()
	center.add_child(panel)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#20352d")
	style.border_color = Color("#d2b778")
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		style.set_content_margin(side, 14)
	panel.add_theme_stylebox_override("panel", style)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	panel.add_child(rows)
	title_label = _label("Le défi de la fronde", 24)
	rows.add_child(title_label)
	hint_label = _label("Jauge de force · Choisis la zone claire.
Espace, Entrée ou touche le bouton.", 17)
	rows.add_child(hint_label)
	status_label = _label("", 16)
	status_label.add_theme_color_override("font_color", Color("#e5d09c"))
	rows.add_child(status_label)
	gauge = TimingGauge.new()
	gauge.custom_minimum_size.y = 40
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(gauge)
	attempt_button = _make_button("Lancer la pierre")
	rows.add_child(attempt_button)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	rows.add_child(actions)
	slow_button = _make_button("Rythme doux")
	actions.add_child(slow_button)
	cancel_button = _make_button("Revenir")
	actions.add_child(cancel_button)
	for button in [cancel_button, slow_button]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	attempt_button.pressed.connect(_press_attempt)
	cancel_button.pressed.connect(cancel)
	slow_button.pressed.connect(_toggle_slow)
	root_control.resized.connect(_layout)
	_layout()
	overlay.hide()

func _label(caption: String, size: int) -> Label:
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color("#fff4d8"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _make_button(caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 48
	button.add_theme_font_size_override("font_size", 18)
	for mode in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#426747") if mode == "normal" else Color("#5d7954")
		style.border_color = Color("#dcc38a")
		style.set_border_width_all(2 if mode == "focus" else 1)
		style.set_corner_radius_all(8)
		button.add_theme_stylebox_override(mode, style)
	return button

func _layout() -> void:
	if not is_instance_valid(panel):
		return
	var extent := root_control.size
	var compact := extent.x < 800 or extent.y < 500
	panel.custom_minimum_size.x = minf(520.0, maxf(260.0, extent.x - 24.0))
	title_label.add_theme_font_size_override("font_size", 21 if compact else 24)
	for label in [hint_label, status_label]:
		label.add_theme_font_size_override("font_size", 14 if compact else 17)
	for button in [attempt_button, cancel_button, slow_button]:
		button.custom_minimum_size.y = 44 if compact else 48
		button.add_theme_font_size_override("font_size", 16 if compact else 18)
	gauge.custom_minimum_size.y = 32 if compact else 40

func is_active() -> bool:
	return active

func open_challenge() -> bool:
	if not is_inside_tree() or active or get_tree().paused:
		return false
	_clear_play_input()
	attempts_used = 0
	playing_throw = false
	_last_feedback = ""
	_elapsed = 0.0
	phase = 0.0
	_guard = OPEN_GUARD
	_touch_index = -1
	_touch_button = null
	active = true
	_owns_pause = true
	get_tree().paused = true
	_update_meter()
	_update_status(false)
	overlay.show()
	attempt_button.grab_focus()
	return true

## Returns whether the attempt was accepted (not whether it was successful).
func attempt() -> bool:
	if not active or playing_throw:
		return false
	attempts_used += 1
	_pending_success = phase >= WINDOW_START and phase <= WINDOW_END
	_last_feedback = "" if _pending_success else ("Trop faible · " if phase < WINDOW_START else "Trop forte · ")
	if playback_enabled:
		playing_throw = true
		_touch_button = null
		_touch_index = -1
		attempt_button.release_focus()
		overlay.hide()
		throw_requested.emit(_pending_success, phase)
	else:
		_finish_attempt()
	return true

## Called by the chapter after the authored visual sequence, not by player input.
func finish_throw() -> void:
	if active and playing_throw:
		playing_throw = false
		_finish_attempt()

func _finish_attempt() -> void:
	if _pending_success or attempts_used >= MAX_ATTEMPTS:
		var result := _pending_success
		_close()
		completed.emit(result)
	else:
		_guard = OPEN_GUARD
		_update_status(true)
		overlay.show()
		attempt_button.grab_focus()

func cancel() -> void:
	if not active:
		return
	_close()
	cancelled.emit()

func _press_attempt() -> void:
	if _guard <= 0.0:
		attempt()

func _toggle_slow() -> void:
	if not active:
		return
	slow_mode = not slow_mode
	slow_button.text = "Rythme normal" if slow_mode else "Rythme doux"
	attempt_button.grab_focus()

func _update_status(missed: bool) -> void:
	var prefix := _last_feedback if missed or not _last_feedback.is_empty() else ""
	status_label.text = prefix + "Force : %d%% · Essais : %d/%d" % [roundi(phase * 100), MAX_ATTEMPTS - attempts_used, MAX_ATTEMPTS]

func _update_meter() -> void:
	gauge.phase = phase
	gauge.queue_redraw()

func _process(delta: float) -> void:
	if not active or playing_throw:
		return
	_guard = maxf(0.0, _guard - delta)
	_elapsed += delta * (0.32 if slow_mode else 0.64)
	# Oscillatory purely visual meter, independent of world geometry.
	phase = 1.0 - absf(fposmod(_elapsed, 2.0) - 1.0)
	_update_meter()
	_update_status(false)

func _clear_play_input() -> void:
	if not is_inside_tree():
		return
	get_tree().call_group(TOUCH_GROUP, "cancel_all")
	for action in PLAY_ACTIONS:
		if InputMap.has_action(action):
			Input.action_release(action)

func _close() -> void:
	_clear_play_input()
	var focused := get_viewport().gui_get_focus_owner()
	if is_instance_valid(focused) and overlay.is_ancestor_of(focused):
		focused.release_focus()
	overlay.hide()
	_touch_index = -1
	_touch_button = null
	active = false
	playing_throw = false
	if _owns_pause:
		_owns_pause = false
		get_tree().paused = false

func _input(event: InputEvent) -> void:
	if not active:
		return
	if playing_throw:
		# No input can skip the authored result or spend multiple attempts.
		if event is InputEventKey or event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouseButton:
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		if event.keycode in [KEY_ESCAPE, KEY_P, KEY_R, KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_SPACE]:
			get_viewport().set_input_as_handled()
			if event.pressed and not event.echo:
				if event.keycode == KEY_ESCAPE:
					cancel()
				elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and _guard <= 0.0:
					var focused := get_viewport().gui_get_focus_owner()
					if focused == cancel_button:
						cancel()
					elif focused == slow_button:
						_toggle_slow()
					else:
						attempt()
		return
	if event is InputEventScreenTouch:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.canceled and _touch_index == -1:
			for button in [attempt_button, cancel_button, slow_button]:
				if button.get_global_rect().has_point(event.position):
					_touch_index = event.index
					_touch_button = button
					break
		elif event.index == _touch_index and (not event.pressed or event.canceled):
			var button := _touch_button
			_touch_index = -1
			_touch_button = null
			if not event.canceled and is_instance_valid(button) and button.get_global_rect().has_point(event.position):
				button.pressed.emit()
		return
	if event is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		get_viewport().set_input_as_handled()

func _exit_tree() -> void:
	if _owns_pause:
		_owns_pause = false
		get_tree().paused = false
