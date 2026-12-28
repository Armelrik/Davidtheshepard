extends CanvasLayer
## Optional read-only reflections; the chapter remains the sole source of progress.
const State := preload("res://scripts/core/chapter_state.gd")
const PauseMenu := preload("res://scripts/ui/pause_menu.gd")
const JournalData := preload("res://resources/journal/journal_data.gd")
const DEFAULT_DATA := preload("res://resources/journal/journal_fr.tres")
const PLAY_ACTIONS := ["move_left", "move_right", "move_forward", "move_back", "call_flock", "restart"]
const TOUCH_GROUP := "chapter_mobile_controls"

var data: JournalData = DEFAULT_DATA
var root_control: Control
var open_button: Button
var overlay: ColorRect
var panel: PanelContainer
var title_label: Label
var reflection_label: Label
var reference_label: Label
var application_label: Label
var caption_label: Label
var previous_button: Button
var next_button: Button
var close_button: Button

var _panel_style: StyleBoxFlat
var _rows: VBoxContainer
var _stage := State.Stage.GATHER
var page_index := 0
var _owns_pause := false
var _touch_index := -1
var _touch_button: Button

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	root_control = Control.new()
	add_child(root_control)
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	open_button = _make_button("Carnet · J")
	open_button.focus_mode = Control.FOCUS_NONE
	root_control.add_child(open_button)
	open_button.pressed.connect(open_journal)
	overlay = ColorRect.new()
	overlay.color = Color("#071811d6")
	root_control.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel = PanelContainer.new()
	center.add_child(panel)
	var style := StyleBoxFlat.new()
	_panel_style = style
	style.bg_color = Color("#263b30")
	style.border_color = Color("#bca46e")
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		style.set_content_margin(side, 20.0)
	panel.add_theme_stylebox_override("panel", style)
	var rows := VBoxContainer.new()
	_rows = rows
	rows.add_theme_constant_override("separation", 9)
	panel.add_child(rows)
	rows.add_child(_label("CARNET DU BERGER", 14, Color("#f0d7a0")))
	caption_label = _label("Réflexion chrétienne · paraphrases, hors récit biblique", 14, Color("#cdd0bc"))
	rows.add_child(caption_label)
	title_label = _label("", 27)
	rows.add_child(title_label)
	reflection_label = _label("", 21)
	rows.add_child(reflection_label)
	var separator := HSeparator.new()
	rows.add_child(separator)
	reference_label = _label("", 16, Color("#f0d7a0"))
	rows.add_child(reference_label)
	application_label = _label("", 17, Color("#c8e5c7"))
	rows.add_child(application_label)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	rows.add_child(buttons)
	previous_button = _make_button("Précédent")
	next_button = _make_button("Suivant")
	close_button = _make_button("Fermer")
	for button in [previous_button, next_button, close_button]:
		buttons.add_child(button)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	previous_button.pressed.connect(previous_page)
	next_button.pressed.connect(next_page)
	close_button.pressed.connect(close_journal)
	root_control.resized.connect(_layout)
	_layout()
	overlay.hide()
	_sync_open_button()

static func button_rect(view_size: Vector2) -> Rect2:
	var pause_bounds := PauseMenu.pause_rect(view_size)
	var extent := Vector2(114.0 if view_size.x < 900 else 132.0, 44.0 if view_size.y < 500 else 46.0)
	return Rect2(Vector2(pause_bounds.end.x - extent.x, pause_bounds.end.y + 8.0), extent)

func _label(caption: String, font_size: int, color := Color("#fff4d8")) -> Label:
	var item := Label.new()
	item.text = caption
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", color)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return item

func _make_button(caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 48
	button.add_theme_font_size_override("font_size", 18)
	for mode in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#415f43") if mode == "normal" else Color("#5b794e")
		if mode == "disabled":
			style.bg_color = Color("#283c32")
		style.border_color = Color("#dcc38a") if mode != "disabled" else Color("#697467")
		style.set_border_width_all(2 if mode == "focus" else 1)
		style.set_corner_radius_all(8)
		button.add_theme_stylebox_override(mode, style)
	return button

func _layout() -> void:
	if not is_instance_valid(panel):
		return
	var extent := root_control.size
	var compact := extent.x < 800 or extent.y < 500
	var rect := button_rect(extent)
	open_button.custom_minimum_size.y = rect.size.y
	open_button.position = rect.position
	open_button.size = rect.size
	open_button.add_theme_font_size_override("font_size", 15 if compact else 18)
	panel.custom_minimum_size.x = minf(670.0, maxf(260.0, extent.x - 26.0))
	_panel_style.set_content_margin(SIDE_TOP, 12.0 if compact else 20.0)
	_panel_style.set_content_margin(SIDE_BOTTOM, 12.0 if compact else 20.0)
	_rows.add_theme_constant_override("separation", 6 if compact else 9)
	caption_label.add_theme_font_size_override("font_size", 12 if compact else 14)
	title_label.add_theme_font_size_override("font_size", 22 if compact else 27)
	reflection_label.add_theme_font_size_override("font_size", 17 if compact else 21)
	reference_label.add_theme_font_size_override("font_size", 14 if compact else 16)
	application_label.add_theme_font_size_override("font_size", 14 if compact else 17)
	for button in [previous_button, next_button, close_button]:
		button.custom_minimum_size.y = 44 if compact else 48
		button.add_theme_font_size_override("font_size", 16 if compact else 18)

func _sync_open_button() -> void:
	if is_instance_valid(open_button):
		open_button.visible = not get_tree().paused and not _owns_pause and _valid_data()

func _valid_data() -> bool:
	return data != null and data.is_valid(State.Stage.COMPLETE + 1)

## Reject invalid values; stage changes (including restoring an earlier save) replace availability.
## The stage is the only persistence mechanism; no page interactions modify it.
func update_stage(stage: int) -> void:
	if not State.is_valid_stage(stage) or stage == _stage:
		return
	_stage = stage
	page_index = mini(page_index, _stage)
	if is_active():
		_render_page()

func unlocked_page_count() -> int:
	return _stage + 1 if _valid_data() else 0

func is_active() -> bool:
	return _owns_pause

func open_journal() -> bool:
	if not is_inside_tree() or _owns_pause or get_tree().paused or not _valid_data():
		return false
	_clear_play_input()
	_owns_pause = true
	_touch_index = -1
	_touch_button = null
	get_tree().paused = true
	page_index = _stage
	_render_page()
	overlay.show()
	open_button.hide()
	close_button.grab_focus()
	return true

func _render_page() -> void:
	title_label.text = data.titles[page_index]
	reflection_label.text = data.reflections[page_index]
	reference_label.text = "À lire dans la Bible : " + data.references[page_index]
	application_label.text = "Et aujourd’hui ? " + data.applications[page_index]
	previous_button.disabled = page_index <= 0
	next_button.disabled = page_index >= _stage

func previous_page() -> void:
	if is_active() and page_index > 0:
		page_index -= 1
		_render_page()

func next_page() -> void:
	if is_active() and page_index < _stage:
		page_index += 1
		_render_page()

func _clear_play_input() -> void:
	get_tree().call_group(TOUCH_GROUP, "cancel_all")
	for action in PLAY_ACTIONS:
		if InputMap.has_action(action):
			Input.action_release(action)

func close_journal() -> void:
	if not _owns_pause:
		return
	_clear_play_input()
	var focused := get_viewport().gui_get_focus_owner()
	if is_instance_valid(focused) and overlay.is_ancestor_of(focused):
		focused.release_focus()
	overlay.hide()
	_touch_index = -1
	_touch_button = null
	_owns_pause = false
	get_tree().paused = false
	_sync_open_button()

func _process(_delta: float) -> void:
	_sync_open_button()

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if is_active():
			if event.keycode in [KEY_J, KEY_ESCAPE, KEY_P, KEY_R, KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_SPACE, KEY_LEFT, KEY_RIGHT]:
				get_viewport().set_input_as_handled()
				if event.pressed and not event.echo:
					match event.keycode:
						KEY_J, KEY_ESCAPE: close_journal()
						KEY_LEFT: previous_page()
						KEY_RIGHT: next_page()
						KEY_ENTER, KEY_KP_ENTER:
							var focused := get_viewport().gui_get_focus_owner()
							if focused is Button and overlay.is_ancestor_of(focused) and not focused.disabled:
								focused.pressed.emit()
			return
		if event.keycode == KEY_J and not get_tree().paused:
			get_viewport().set_input_as_handled()
			if event.pressed and not event.echo:
				open_journal()
		return
	if event is InputEventScreenTouch:
		if is_active():
			get_viewport().set_input_as_handled()
			if event.pressed and not event.canceled and _touch_index == -1:
				for button in [previous_button, next_button, close_button]:
					if not button.disabled and button.get_global_rect().has_point(event.position):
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
		if event.pressed and not event.canceled and not get_tree().paused and button_rect(root_control.size).has_point(event.position):
			get_viewport().set_input_as_handled()
			open_journal()
			return
	if is_active() and event is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
	elif is_active() and event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		get_viewport().set_input_as_handled()

func _exit_tree() -> void:
	if _owns_pause:
		_owns_pause = false
		get_tree().paused = false
