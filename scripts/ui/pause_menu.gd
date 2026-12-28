extends CanvasLayer
## Local pause overlay; gameplay remains paused while the menu processes input.
const TOUCH_GROUP := "chapter_mobile_controls"
const MENU_GROUP := "chapter_pause_menu"
const PLAY_ACTIONS := ["move_left", "move_right", "move_forward", "move_back", "call_flock", "restart"]
var chapter: Node
var root_control: Control
var open_button: Button
var overlay: ColorRect
var panel: PanelContainer
var title_label: Label
var message_label: Label
var resume_button: Button
var restart_button: Button
var main_menu_button: Button
var audio_button: Button
var _panel_style: StyleBoxFlat
var _rows: VBoxContainer
var _confirming_menu := false
var confirm_restart_button: Button
var cancel_restart_button: Button
var _owns_pause := false
var _confirming_restart := false
var _pause_touch := -1

static func pause_rect(view_size: Vector2) -> Rect2:
	var scale_factor := clampf(view_size.x / 1280.0, 0.62, 1.0)
	var extent := Vector2(130, 48) * scale_factor
	var margin := 16.0 * scale_factor
	return Rect2(Vector2(view_size.x - extent.x - margin, maxf(74.0, 84.0 * scale_factor)), extent)

func _ready() -> void:
	layer = 3
	add_to_group(MENU_GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS
	root_control = Control.new()
	add_child(root_control)
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	open_button = _make_button("Pause")
	open_button.focus_mode = Control.FOCUS_NONE
	root_control.add_child(open_button)
	open_button.pressed.connect(request_pause)
	overlay = ColorRect.new()
	overlay.color = Color("#122825bf")
	root_control.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel = PanelContainer.new()
	var theme_box := StyleBoxFlat.new()
	theme_box.bg_color = Color("#203c3a")
	theme_box.border_color = Color("#a6c3b9")
	theme_box.set_border_width_all(2)
	theme_box.set_corner_radius_all(16)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		theme_box.set_content_margin(side, 20.0)
	_panel_style = theme_box
	panel.add_theme_stylebox_override("panel", theme_box)
	center.add_child(panel)
	var rows := VBoxContainer.new()
	_rows = rows
	rows.add_theme_constant_override("separation", 10)
	panel.add_child(rows)
	title_label = Label.new()
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 28)
	rows.add_child(title_label)
	message_label = Label.new()
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.add_theme_font_size_override("font_size", 16)
	rows.add_child(message_label)
	resume_button = _make_button("Reprendre")
	restart_button = _make_button("Recommencer le chapitre")
	main_menu_button = _make_button("Menu principal")
	audio_button = _make_button("Son : activé")
	confirm_restart_button = _make_button("Oui, recommencer")
	cancel_restart_button = _make_button("Annuler")
	for button in [resume_button, restart_button, main_menu_button, audio_button, confirm_restart_button, cancel_restart_button]:
		rows.add_child(button)
	resume_button.pressed.connect(resume)
	restart_button.pressed.connect(request_restart)
	main_menu_button.pressed.connect(request_main_menu)
	audio_button.pressed.connect(_toggle_audio)
	confirm_restart_button.pressed.connect(confirm_restart)
	cancel_restart_button.pressed.connect(cancel_restart)
	root_control.resized.connect(_layout)
	_layout()
	_show_initial_choices()
	overlay.hide()

func _make_button(caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 48)
	button.add_theme_font_size_override("font_size", 19)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(key, Color("#f1f5f2"))
	for mode in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#315652") if mode == "normal" else Color("#416b64")
		style.border_color = Color("#d2e5df")
		if mode == "focus":
			style.draw_center = false
		style.set_border_width_all(2 if mode == "focus" else 1)
		style.set_corner_radius_all(9)
		button.add_theme_stylebox_override(mode, style)
	return button

func _layout() -> void:
	var size := root_control.size
	var button_rect := pause_rect(size)
	open_button.position = button_rect.position
	open_button.size = button_rect.size
	open_button.custom_minimum_size = Vector2(0, button_rect.size.y)
	open_button.add_theme_font_size_override("font_size", 17 if size.x < 900 else 19)
	var panel_width := minf(430.0, size.x - 30.0)
	panel.custom_minimum_size.x = maxf(260.0, panel_width)
	var compact := size.y < 500 or size.x < 800
	var short := size.y < 380
	_rows.add_theme_constant_override("separation", 4 if short else (6 if compact else 10))
	for side in [SIDE_TOP,SIDE_BOTTOM]:
		_panel_style.set_content_margin(side, 8.0 if short else (14.0 if compact else 20.0))
	title_label.add_theme_font_size_override("font_size", 23 if compact else 28)
	message_label.add_theme_font_size_override("font_size", 14 if compact else 16)
	for button in [resume_button, restart_button, main_menu_button, audio_button, confirm_restart_button, cancel_restart_button]:
		button.custom_minimum_size.y = 36 if short else (42 if compact else 48)
		button.add_theme_font_size_override("font_size", 16 if compact else 19)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		if not _owns_pause:
			request_restart_from_game()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_P]:
		if _owns_pause:
			if _confirming_restart:
				cancel_restart()
			else:
				resume()
		else:
			request_pause()
		get_viewport().set_input_as_handled()
	# Handle the physical pause touch independently of mouse emulation.
	# Menu choices remain normal GUI Buttons (mouse emulation or keyboard).
	elif event is InputEventScreenTouch:
		if event.pressed and not event.canceled and not _owns_pause and pause_rect(root_control.size).has_point(event.position):
			request_pause()
			_pause_touch = event.index
			get_viewport().set_input_as_handled()
		elif event.index == _pause_touch and (not event.pressed or event.canceled):
			_pause_touch = -1
			get_viewport().set_input_as_handled()

func _clear_play_input() -> void:
	get_tree().call_group(TOUCH_GROUP, "cancel_all")
	for action in PLAY_ACTIONS:
		if InputMap.has_action(action):
			Input.action_release(action)

func request_pause() -> void:
	if _owns_pause or get_tree().paused:
		return
	_clear_play_input()
	_owns_pause = true
	get_tree().paused = true
	open_button.hide()
	_show_initial_choices()
	overlay.show()
	resume_button.grab_focus()

func _show_initial_choices() -> void:
	_confirming_restart = false
	_confirming_menu = false
	confirm_restart_button.text = "Oui, recommencer"
	main_menu_button.visible = is_instance_valid(chapter) and chapter.has_method("return_to_main_menu")
	title_label.text = "Jeu en pause"
	message_label.text = "L’aventure reprend là où tu en étais."
	resume_button.show()
	restart_button.show()
	audio_button.show()
	_refresh_audio_button()
	confirm_restart_button.hide()
	cancel_restart_button.hide()

func _refresh_audio_button() -> void:
	audio_button.text = "Son : coupé" if AudioServer.is_bus_mute(0) else "Son : activé"

func _toggle_audio() -> void:
	if not _owns_pause or _confirming_restart:
		return
	AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
	_refresh_audio_button()

func resume() -> void:
	if not _owns_pause:
		return
	_clear_play_input()
	_owns_pause = false
	_pause_touch = -1
	var focused := get_viewport().gui_get_focus_owner()
	if is_instance_valid(focused) and overlay.is_ancestor_of(focused):
		focused.release_focus()
	overlay.hide()
	open_button.show()
	get_tree().paused = false

func request_restart_from_game() -> void:
	request_pause()
	request_restart()

func request_restart() -> void:
	if not _owns_pause:
		return
	_confirming_restart = true
	title_label.text = "Recommencer ?"
	message_label.text = "La progression de ce chapitre sera réinitialisée."
	resume_button.hide()
	restart_button.hide()
	main_menu_button.hide()
	audio_button.hide()
	confirm_restart_button.show()
	cancel_restart_button.show()
	cancel_restart_button.grab_focus()

func request_main_menu() -> void:
	if not _owns_pause:
		return
	request_restart()
	_confirming_menu = true
	title_label.text = "Retour au menu ?"
	message_label.text = "Les chapitres débloqués sont conservés. Une mission en cours peut être perdue."
	confirm_restart_button.text = "Oui, retourner au menu"

func cancel_restart() -> void:
	if not _owns_pause:
		return
	_show_initial_choices()
	resume_button.grab_focus()

func confirm_restart() -> void:
	if not _owns_pause or not _confirming_restart:
		return
	var go_to_menu := _confirming_menu
	resume()
	if go_to_menu:
		chapter.call_deferred("return_to_main_menu")
		return
	# New save integration owns the restart semantics; keep the original
	# reload behavior when that independent module is not installed yet.
	if is_instance_valid(chapter) and chapter.has_method("restart_chapter"):
		chapter.call_deferred("restart_chapter")
	elif get_tree().current_scene != null:
		get_tree().call_deferred("reload_current_scene")

func _exit_tree() -> void:
	if _owns_pause:
		_owns_pause = false
		get_tree().paused = false
