extends CanvasLayer
## Local, optional conversations. Only this presenter owns its own modal pause.
## Never advances quests, writes checkpoints or modifies the flock.
const DialogueData = preload("res://resources/dialogues/dialogue_data.gd")
const PLAY_ACTIONS := ["move_left", "move_right", "move_forward", "move_back", "call_flock", "restart"]
const OPEN_GUARD := 0.18
const TOUCH_GROUP := "chapter_mobile_controls"

signal dialogue_opened(dialogue_id: StringName)
signal dialogue_closed(dialogue_id: StringName, completed: bool)

var overlay: ColorRect
var panel: PanelContainer
var title_label: Label
var body_label: Label
var progress_label: Label
var reference_label: Label
var continue_button: Button
var close_button: Button
var root_control: Control
var mode_label: Label
var _panel_style: StyleBoxFlat
var _dock_margin: MarginContainer
var _rows: VBoxContainer

var current: DialogueData
var line_index := 0
var _owns_pause := false
var _guard := 0.0
var _touch_index := -1
var _touch_button: Button

func _ready() -> void:
	layer = 4
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Root stays transparent to gameplay while the modal is closed.
	root_control = Control.new()
	add_child(root_control)
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay = ColorRect.new()
	# Only a gentle veil: the actors and environment remain visible.
	overlay.color = Color("#10232919")
	root_control.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	# A lower dock rather than a centred modal. Container layout adapts
	# to the current (possibly wrapped) line, and never needs to know
	# the character or camera transform.
	_dock_margin = MarginContainer.new()
	overlay.add_child(_dock_margin)
	_dock_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dock := VBoxContainer.new()
	dock.alignment = BoxContainer.ALIGNMENT_END
	_dock_margin.add_child(dock)
	panel = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	dock.add_child(panel)
	_panel_style = StyleBoxFlat.new()
	_panel_style.bg_color = Color("#203c3af7")
	_panel_style.border_color = Color("#a6c3b9")
	_panel_style.set_border_width_all(1)
	_panel_style.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", _panel_style)
	_rows = VBoxContainer.new()
	panel.add_child(_rows)
	var meta := HBoxContainer.new()
	_rows.add_child(meta)
	mode_label = _label("DIALOGUE IMAGINÉ · FICTION PÉDAGOGIQUE", 13, Color("#c3d6ce"))
	mode_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mode_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.add_child(mode_label)
	progress_label = _label("", 13, Color("#c3d6ce"))
	meta.add_child(progress_label)
	title_label = _label("", 26)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rows.add_child(title_label)
	body_label = _label("", 21)
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.custom_minimum_size.y = 44
	_rows.add_child(body_label)
	reference_label = _label("", 14, Color("#c3d6ce"))
	reference_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rows.add_child(reference_label)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	_rows.add_child(buttons)
	close_button = _make_button("Fermer")
	continue_button = _make_button("Continuer")
	for button in [close_button, continue_button]:
		buttons.add_child(button)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_button.pressed.connect(func(): close_dialogue(false))
	continue_button.pressed.connect(advance)
	root_control.resized.connect(_layout)
	_layout()
	overlay.hide()

func _label(caption: String, font_size: int, color := Color("#f1f5f2")) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _make_button(caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 50
	button.add_theme_font_size_override("font_size", 18)
	for mode in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#315652") if mode == "normal" else Color("#416b64")
		style.border_color = Color("#a6c3b9")
		style.set_border_width_all(2 if mode == "focus" else 1)
		style.set_corner_radius_all(8)
		button.add_theme_stylebox_override(mode, style)
	return button

func _layout() -> void:
	if not is_instance_valid(panel):
		return
	var extent := root_control.size
	var compact := extent.x < 800 or extent.y < 500
	var short := extent.y < 360.0
	var edge := 8 if compact else 18
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		_dock_margin.add_theme_constant_override(side, edge)
	panel.custom_minimum_size.x = minf(760.0, maxf(1.0, extent.x - edge * 2.0))
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		_panel_style.set_content_margin(side, 12.0 if compact else 20.0)
	for side in [SIDE_TOP, SIDE_BOTTOM]:
		_panel_style.set_content_margin(side, 7.0 if short else (10.0 if compact else 14.0))
	_rows.add_theme_constant_override("separation", 3 if short else (5 if compact else 8))
	mode_label.add_theme_font_size_override("font_size", 11 if compact else 13)
	progress_label.add_theme_font_size_override("font_size", 11 if compact else 13)
	title_label.add_theme_font_size_override("font_size", 19 if short else (22 if compact else 26))
	body_label.custom_minimum_size.y = 20 if short else (32 if compact else 44)
	body_label.add_theme_font_size_override("font_size", 17 if compact else 21)
	reference_label.add_theme_font_size_override("font_size", 12 if compact else 14)
	for button in [close_button, continue_button]:
		button.custom_minimum_size.y = 44 if compact else 50
		button.add_theme_font_size_override("font_size", 16 if compact else 18)

func is_active() -> bool:
	return _owns_pause and current != null

func can_open(data: DialogueData) -> bool:
	return is_inside_tree() and not is_active() and not get_tree().paused and data != null and data.is_valid()

func open_dialogue(data: DialogueData) -> bool:
	if not can_open(data):
		return false
	_clear_play_input()
	current = data
	line_index = 0
	_touch_index = -1
	_touch_button = null
	_guard = OPEN_GUARD
	_owns_pause = true
	get_tree().paused = true
	_render_line()
	overlay.show()
	continue_button.grab_focus()
	dialogue_opened.emit(current.dialogue_id)
	return true

func _clear_play_input() -> void:
	if not is_inside_tree():
		return
	get_tree().call_group(TOUCH_GROUP, "cancel_all")
	for action in PLAY_ACTIONS:
		if InputMap.has_action(action):
			Input.action_release(action)

func _render_line() -> void:
	title_label.text = current.speaker_name
	body_label.text = current.line_text(line_index)
	# Existing author tags distinguish speech, narration and reflection.
	# Keep the body verbatim; change only the UI metadata so an explicit
	# Christian reflection is not visually attributed to David or Salomon.
	mode_label.text = "DIALOGUE IMAGINÉ · FICTION PÉDAGOGIQUE"
	if String(current.dialogue_id).begins_with("psalm_"):
		mode_label.text = "MÉDITATION · HORS RÉCIT"
	elif body_label.text.begins_with("[Réflexion chrétienne]"):
		mode_label.text = "RÉFLEXION CHRÉTIENNE · HORS RÉCIT"
		title_label.text = "Réflexion chrétienne"
	elif body_label.text.begins_with("[Réflexion]"):
		mode_label.text = "RÉFLEXION · PÉDAGOGIQUE"
		title_label.text = "Réflexion"
	elif body_label.text.begins_with("[Récit]"):
		mode_label.text = "RÉCIT · PARAPHRASE"
		title_label.text = "Récit"
	elif body_label.text.begins_with("[Mission imaginée]"):
		mode_label.text = "MISSION · FICTION PÉDAGOGIQUE"
		title_label.text = "Mission imaginée"
	elif body_label.text.begins_with("[Activité imaginée]"):
		mode_label.text = "ACTIVITÉ · FICTION PÉDAGOGIQUE"
		title_label.text = "Activité imaginée"
	progress_label.text = "%d / %d" % [line_index + 1, current.line_count()]
	reference_label.visible = not current.biblical_reference.strip_edges().is_empty()
	reference_label.text = "Repère biblique (hors dialogue) : " + current.biblical_reference
	continue_button.text = "Terminer" if line_index >= current.line_count() - 1 else "Continuer"

func advance() -> void:
	if not is_active():
		return
	if line_index + 1 >= current.line_count():
		close_dialogue(true)
		return
	line_index += 1
	_render_line()

func close_dialogue(completed := false) -> void:
	if not is_active():
		return
	var id := current.dialogue_id
	_clear_play_input()
	var focused := get_viewport().gui_get_focus_owner()
	if is_instance_valid(focused) and overlay.is_ancestor_of(focused):
		focused.release_focus()
	overlay.hide()
	current = null
	line_index = 0
	_touch_index = -1
	_touch_button = null
	_owns_pause = false
	get_tree().paused = false
	dialogue_closed.emit(id, completed)

func _process(delta: float) -> void:
	_guard = maxf(0.0, _guard - delta)

func _input(event: InputEvent) -> void:
	# The presenter is added after the pause menu; consume its modal input before
	# older always-on handlers see E, Esc, P, R or accidental pause touches.
	if not is_active():
		return
	if event is InputEventKey:
		if event.keycode in [KEY_ESCAPE, KEY_P, KEY_R, KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_SPACE]:
			get_viewport().set_input_as_handled()
			if event.pressed and not event.echo:
				if event.keycode == KEY_ESCAPE:
					close_dialogue(false)
				elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_SPACE] and _guard <= 0.0:
					advance()
		return
	if event is InputEventScreenTouch:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.canceled and _touch_index == -1:
			# The touch that opened dialogue has no tracked press while modal.
			for button in [continue_button, close_button]:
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
	# Explicit touch handling above means emulated mouse events cannot activate it a second time.
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		get_viewport().set_input_as_handled()

func _exit_tree() -> void:
	if _owns_pause:
		_owns_pause = false
		get_tree().paused = false
