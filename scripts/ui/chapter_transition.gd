extends CanvasLayer
## Reusable modal, presented once following verified chapter completion.
## Reflects personal actions, never evaluates or scores the player's faith.
signal navigation_requested(path: String)

const MENU_PATH := "res://scenes/ui/main_menu.tscn"
const Intro := preload("res://scripts/ui/chapter_intro.gd")
const NAME := "ChapterTransition"
const CHAPTER_COUNT := 12
const OPEN_DELAY := 0.35
const PLAY_ACTIONS := ["move_left", "move_right", "move_forward", "move_back", "call_flock", "restart"]
const SUMMARIES := {
	1: "Tu as veillé sur le troupeau.",
	2: "Tu as accueilli l’appel de Dieu.",
	3: "Tu as apporté les provisions.",
	4: "Tu as servi Saül avec douceur.",
	5: "Tu as affronté Goliath avec courage.",
	6: "Tu as cultivé une amitié fidèle avec Jonathan.",
	7: "Tu as choisi la miséricorde envers Saül.",
	8: "Tu as pris soin du peuple qui t’est confié.",
	9: "Tu as accueilli Mephibosheth avec bonté.",
	10: "Tu as découvert l’importance de reconnaître ses fautes.",
	11: "Tu as médité sur la grâce et le cœur renouvelé.",
	12: "Tu as préparé la transmission à Salomon.",
}

class Medal extends Control:
	var reveal: float = 0.0:
		set(value):
			reveal = value
			queue_redraw()

	func _draw() -> void:
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.39
		var appear := ease(clampf(reveal, 0.0, 1.0), -2.0)
		radius *= lerpf(0.78, 1.0, appear)
		draw_circle(center, radius * 1.14, Color(0.65, 0.82, 0.72, 0.10 * appear), true, -1.0, true)
		draw_circle(center, radius, Color("#426b5c"), true, -1.0, true)
		draw_arc(center, radius, 0.0, TAU, 48, Color("#c2d7a4"), 2.0, true)
		draw_arc(center, radius * 0.83, -PI * 0.8, -PI * 0.2, 20, Color("#a8c9a5"), 1.5, true)
		var a := center + Vector2(-0.43, -0.02) * radius
		var b := center + Vector2(-0.11, 0.31) * radius
		var c := center + Vector2(0.47, -0.37) * radius
		var draw_progress := clampf((reveal - 0.22) / 0.78, 0.0, 1.0)
		if draw_progress > 0.0:
			draw_line(a, a.lerp(b, minf(draw_progress * 2.0, 1.0)), Color("#eff8d7"), radius * 0.13, true)
			if draw_progress > 0.5:
				draw_line(b, b.lerp(c, draw_progress * 2.0 - 1.0), Color("#eff8d7"), radius * 0.13, true)

var chapter_number := 0
var next_scene_path := ""
var can_continue := false
var root_control: Control
var panel: PanelContainer
var title_label: Label
var summary_label: Label
var reflection_label: Label
var progress_label: Label
var next_button: Button
var menu_button: Button
var stay_button: Button
var _chapter_label: Label
var _virtue_label: Label
var _medal: Medal
var _progress_steps: HBoxContainer
var _rows: VBoxContainer
var _style: StyleBoxFlat
var _elapsed := 0.0
var _active := false
var _committed := false
var _owns_pause := false
var _touch_index := -1
var _touch_button: Button

## A chapter must be the current scene and own an unpaused tree. False means not shown.
static func present(chapter: Node, number: int, scene_path: String, allowed: bool) -> bool:
	if not is_instance_valid(chapter) or not chapter.is_inside_tree() or chapter.has_node(NAME):
		return false
	var tree := chapter.get_tree()
	if tree.current_scene != chapter or tree.paused:
		return false
	var card: CanvasLayer = load("res://scripts/ui/chapter_transition.gd").new()
	if not card.configure(number, scene_path, allowed):
		card.free()
		return false
	card.name = NAME
	chapter.add_child(card)
	return true

func configure(number: int, scene_path: String, allowed: bool) -> bool:
	if is_inside_tree() or not SUMMARIES.has(number):
		return false
	chapter_number = number
	next_scene_path = scene_path
	can_continue = allowed and chapter_number < CHAPTER_COUNT and not next_scene_path.is_empty() and ResourceLoader.exists(next_scene_path, "PackedScene")
	return true

func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not SUMMARIES.has(chapter_number) or get_tree().paused:
		queue_free()
		return
	_active = true
	_clear_play_input()
	_owns_pause = true
	get_tree().paused = true
	root_control = Control.new()
	add_child(root_control)
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color("#132724d9")
	root_control.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	var center := CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel = PanelContainer.new()
	_style = StyleBoxFlat.new()
	_style.bg_color = Color("#233f3c")
	_style.border_color = Color("#91b4a1")
	_style.set_border_width_all(2)
	_style.set_corner_radius_all(18)
	_style.shadow_color = Color("#091c1980")
	_style.shadow_size = 12
	panel.add_theme_stylebox_override("panel", _style)
	center.add_child(panel)
	_rows = VBoxContainer.new()
	panel.add_child(_rows)

	_medal = Medal.new()
	_medal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_child(_medal)
	_chapter_label = _label("AVENTURE TERMINÉE" if chapter_number == CHAPTER_COUNT else "CHAPITRE TERMINÉ", Color("#c7dbb3"))
	title_label = _label(Intro.CHAPTERS[chapter_number][0], Color("#f1f5f2"))
	summary_label = _label(SUMMARIES[chapter_number], Color("#e0eae4"))
	progress_label = _label("Chapitre %d sur %d" % [chapter_number, CHAPTER_COUNT], Color("#c5dad2"))
	for item in [_chapter_label, title_label, summary_label, progress_label]:
		_rows.add_child(item)
	_progress_steps = HBoxContainer.new()
	_progress_steps.add_theme_constant_override("separation", 6)
	_progress_steps.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_rows.add_child(_progress_steps)
	for i in range(1, CHAPTER_COUNT + 1):
		var step := ColorRect.new()
		step.color = Color("#b5d1a3") if i <= chapter_number else Color("#54716b")
		step.custom_minimum_size = Vector2(32, 4)
		step.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_progress_steps.add_child(step)
	_virtue_label = _label("RÉFLEXION · %s" % Intro.REFLECTIONS[chapter_number][0], Color("#d6e5bb"))
	reflection_label = _label(Intro.REFLECTIONS[chapter_number][1], Color("#f1f5f2"))
	_rows.add_child(_virtue_label)
	_rows.add_child(reflection_label)
	if chapter_number < CHAPTER_COUNT and not can_continue:
		var notice := _label("Le chapitre suivant n’est pas encore accessible.", Color("#c6d6c6"))
		notice.add_theme_font_size_override("font_size", 13)
		_rows.add_child(notice)
	next_button = _make_button("Chapitre suivant", true)
	menu_button = _make_button("Retour au menu", not can_continue)
	stay_button = _make_button("Rester ici", false)
	for button in [next_button, menu_button, stay_button]:
		_rows.add_child(button)
	next_button.visible = can_continue
	next_button.pressed.connect(func(): _choose(next_button))
	menu_button.pressed.connect(func(): _choose(menu_button))
	stay_button.pressed.connect(func(): _choose(stay_button))
	root_control.resized.connect(_layout)
	_layout()
	_primary_button().grab_focus()
	panel.modulate.a = 0.0

func _label(caption: String, tint: Color) -> Label:
	var item := Label.new()
	item.text = caption
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_theme_color_override("font_color", tint)
	return item

func _make_button(caption: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = caption
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(key, Color("#172e28") if primary else Color("#edf4ed"))
	for mode in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#c4dcb3") if primary else Color("#365750")
		if mode in ["hover", "pressed"]:
			style.bg_color = Color("#d8eac8") if primary else Color("#52736a")
		style.border_color = Color("#e6f4d5") if mode == "focus" else Color("#77968a")
		style.set_border_width_all(3 if mode == "focus" else 1)
		style.set_corner_radius_all(9)
		if mode == "focus":
			style.draw_center = false
		button.add_theme_stylebox_override(mode, style)
	return button

func _layout() -> void:
	var extent := root_control.size
	var short := extent.y < 430
	var compact := extent.x < 800 or extent.y < 570
	panel.custom_minimum_size.x = minf(530.0, maxf(0.0, extent.x - 24.0))
	_rows.add_theme_constant_override("separation", 3 if short else (6 if compact else 9))
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		_style.set_content_margin(side, 10.0 if compact else 24.0)
	for side in [SIDE_TOP, SIDE_BOTTOM]:
		_style.set_content_margin(side, 7.0 if short else (14.0 if compact else 22.0))
	_medal.custom_minimum_size = Vector2.ONE * (42.0 if short else (60.0 if compact else 90.0))
	_chapter_label.add_theme_font_size_override("font_size", 11 if short else 15)
	title_label.add_theme_font_size_override("font_size", 19 if short else (24 if compact else 32))
	summary_label.add_theme_font_size_override("font_size", 14 if short else 18)
	progress_label.add_theme_font_size_override("font_size", 12 if short else 15)
	_virtue_label.add_theme_font_size_override("font_size", 12 if short else 16)
	reflection_label.add_theme_font_size_override("font_size", 13 if short else (16 if compact else 19))
	for step in _progress_steps.get_children():
		step.custom_minimum_size.x = 20.0 if extent.x < 455.0 else 29.0
	for button in [next_button, menu_button, stay_button]:
		button.custom_minimum_size.y = 31 if short else (48 if compact else 52)
		button.add_theme_font_size_override("font_size", 14 if short else (17 if compact else 19))

func _process(delta: float) -> void:
	if not _active:
		return
	_elapsed += delta
	panel.modulate.a = smoothstep(0.0, OPEN_DELAY, _elapsed)
	_medal.reveal = clampf((_elapsed - 0.1) / 0.8, 0.0, 1.0)
	if _elapsed > 1.0:
		set_process(false)

func _primary_button() -> Button:
	return next_button if next_button.visible else menu_button

func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventKey:
		if event.keycode in [KEY_TAB, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
			return
		if event.pressed and not event.echo:
			match event.keycode:
				KEY_ESCAPE:
					_choose(stay_button)
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
					var item := get_viewport().gui_get_focus_owner()
					_choose(item if item in [next_button, menu_button, stay_button] else _primary_button())
		# No pause/restart, dialogue or movement shortcuts reach the old scene.
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		if event.pressed and not event.canceled and _touch_index == -1:
			_touch_index = event.index
			_touch_button = null
			if _elapsed >= OPEN_DELAY:
				for button in [next_button, menu_button, stay_button]:
					if button.visible and button.get_global_rect().has_point(event.position):
						_touch_button = button
						break
		elif event.index == _touch_index and (not event.pressed or event.canceled):
			var item := _touch_button
			_touch_index = -1
			_touch_button = null
			if is_instance_valid(item) and not event.canceled and item.get_global_rect().has_point(event.position):
				_choose(item)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		get_viewport().set_input_as_handled()

func _clear_play_input() -> void:
	get_tree().call_group("chapter_mobile_controls", "cancel_all")
	for action in PLAY_ACTIONS:
		if InputMap.has_action(action):
			Input.action_release(action)

func _choose(button: Button) -> void:
	if not _active or _committed or _elapsed < OPEN_DELAY or not is_instance_valid(button) or not button.visible:
		return
	if button == stay_button:
		_committed = true
		_close()
		return
	var path := next_scene_path if button == next_button else MENU_PATH
	if button == next_button and not can_continue:
		return
	_committed = true
	navigation_requested.emit(path)
	# Delay scene change until the input dispatch finishes.
	_navigate.call_deferred(path)

func _navigate(path: String) -> void:
	if not is_inside_tree() or not _active:
		return
	var tree := get_tree()
	_close()
	var result := tree.change_scene_to_file(path)
	if result != OK:
		# Retain a way out if a resource is damaged/missing.
		push_warning("Impossible d’ouvrir %s : %s" % [path, result])
		_committed = false
		_active = true
		_owns_pause = true
		tree.paused = true
		root_control.show()
		_primary_button().grab_focus()

func _close() -> void:
	_active = false
	_touch_index = -1
	_touch_button = null
	_clear_play_input()
	for button in [next_button, menu_button, stay_button]:
		button.release_focus()
	root_control.hide()
	if _owns_pause:
		_owns_pause = false
		get_tree().paused = false

func _exit_tree() -> void:
	if _owns_pause and get_tree() != null:
		get_tree().paused = false
		_owns_pause = false
