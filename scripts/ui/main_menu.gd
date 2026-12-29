extends Control
## Original local game menu; never clears an existing checkpoint without confirmation.
const Save := preload("res://scripts/core/save_service.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const State := preload("res://scripts/core/chapter_state.gd")
const MenuLandscape := preload("res://scripts/ui/menu_landscape.gd")
const ChapterMap := preload("res://scripts/ui/chapter_map.gd")
const PATHS := ["res://scenes/world/chapter_one.tscn", "res://scenes/world/chapter_two.tscn", "res://scenes/world/chapter_three.tscn", "res://scenes/world/chapter_four.tscn", "res://scenes/world/chapter_five.tscn", "res://scenes/world/chapter_six.tscn", "res://scenes/world/chapter_seven.tscn", "res://scenes/world/chapter_eight.tscn", "res://scenes/world/chapter_nine.tscn", "res://scenes/world/chapter_ten.tscn", "res://scenes/world/chapter_eleven.tscn", "res://scenes/world/chapter_twelve.tscn"]
@export var checkpoint_path := Save.DEFAULT_PATH
@export var progress_path := Progress.DEFAULT_PATH
@export var navigate_on_selection := true
signal chapter_requested(scene_path: String)
var continue_button: Button
var new_button: Button
var level_two_button: Button
var level_three_button: Button
var level_four_button: Button
var level_five_button: Button
var level_six_button: Button
var level_seven_button: Button
var level_eight_button: Button
var level_nine_button: Button
var level_ten_button: Button
var level_eleven_button: Button
var level_twelve_button: Button
var confirm_button: Button
var cancel_button: Button
var status: Label
var heading: Label
var _confirming := false
var _panel: PanelContainer
var _rows: VBoxContainer
var _studio: Label
var _subtitle: Label
var _panel_style: StyleBoxFlat
var landscape: TextureRect
var chapter_map: ChapterMap
var _center: CenterContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	landscape = MenuLandscape.new()
	add_child(landscape)
	landscape.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_center = CenterContainer.new()
	add_child(_center)
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#203c3af4")
	style.border_color = Color("#a6c3b9")
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	for side in [SIDE_TOP,SIDE_BOTTOM,SIDE_LEFT,SIDE_RIGHT]:
		style.set_content_margin(side, 20)
	_panel_style = style
	_panel.add_theme_stylebox_override("panel", style)
	_center.add_child(_panel)
	var rows := VBoxContainer.new()
	_rows = rows
	rows.add_theme_constant_override("separation", 7)
	_panel.add_child(rows)
	_studio = _label("MELRIK STUDIO", 15, Color("#b9d1c9"))
	rows.add_child(_studio)
	heading = _label("David le Berger", 40)
	rows.add_child(heading)
	_subtitle = _label("Aventure biblique · explore, prends soin, sers", 17)
	rows.add_child(_subtitle)
	chapter_map = ChapterMap.new()
	chapter_map.name = "ChapterMap"
	rows.add_child(chapter_map)
	continue_button = _button("1", chapter_map.trail, func(): select_level(1))
	level_two_button = _button("2", chapter_map.trail, func(): select_level(2))
	level_three_button = _button("3", chapter_map.trail, func(): select_level(3))
	level_four_button = _button("4", chapter_map.trail, func(): select_level(4))
	level_five_button = _button("5", chapter_map.trail, func(): select_level(5))
	level_six_button = _button("6", chapter_map.trail, func(): select_level(6))
	level_seven_button = _button("7", chapter_map.trail, func(): select_level(7))
	level_eight_button = _button("8", chapter_map.trail, func(): select_level(8))
	level_nine_button = _button("9", chapter_map.trail, func(): select_level(9))
	level_ten_button = _button("10", chapter_map.trail, func(): select_level(10))
	level_eleven_button = _button("11", chapter_map.trail, func(): select_level(11))
	level_twelve_button = _button("12", chapter_map.trail, func(): select_level(12))
	chapter_map.bind_nodes([continue_button, level_two_button, level_three_button, level_four_button, level_five_button, level_six_button, level_seven_button, level_eight_button, level_nine_button, level_ten_button, level_eleven_button, level_twelve_button])
	new_button = _button("Nouvelle partie · chapitre 1", rows, request_new_game)
	status = _label("", 15, Color("#b9d1c9"))
	rows.add_child(status)
	confirm_button = _button("Oui, commencer une nouvelle partie", rows, confirm_new)
	cancel_button = _button("Annuler", rows, cancel_new)
	resized.connect(_layout)
	refresh_checkpoint()
	_layout()

func _label(caption: String, font_size: int, color := Color("#f1f5f2")) -> Label:
	var item := Label.new()
	item.text = caption
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", color)
	return item

func _button(caption: String, rows: Control, callback: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size.y = 48
	b.add_theme_font_size_override("font_size", 19)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, Color("#f1f5f2"))
	b.add_theme_color_override("font_disabled_color", Color("#aabbb5"))
	for mode in ["normal","hover","pressed","disabled","focus"]:
		var st := StyleBoxFlat.new()
		st.bg_color = Color("#315652") if mode == "normal" else Color("#416b64")
		if mode == "pressed": st.bg_color = Color("#294c48")
		if mode == "disabled": st.bg_color = Color("#2a413f")
		st.border_color = Color("#a6c3b9") if mode != "disabled" else Color("#61736d")
		if mode == "focus":
			st.draw_center = false
			st.border_color = Color("#e0eee8")
		st.set_border_width_all(2 if mode == "focus" else 1)
		st.set_corner_radius_all(8)
		b.add_theme_stylebox_override(mode, st)
	rows.add_child(b)
	b.pressed.connect(callback)
	return b

func _layout() -> void:
	# Journey and actions must fit landscape phones as well as desktop.
	_center.anchor_left = 0.48 if size.x >= 1080 and size.y >= 540 else 0.0
	var short := size.y < 450
	var very_short := size.y < 340
	var compact := size.y < 540 or size.x < 800
	_panel.custom_minimum_size.x = minf(530.0, maxf(260.0, size.x - 24.0))
	_rows.add_theme_constant_override("separation", 3 if short else (5 if compact else 7))
	for side in [SIDE_TOP,SIDE_BOTTOM]:
		_panel_style.set_content_margin(side, 7.0 if short else (14.0 if compact else 20.0))
	for side in [SIDE_LEFT,SIDE_RIGHT]:
		_panel_style.set_content_margin(side, 12.0 if compact else 20.0)
	heading.add_theme_font_size_override("font_size", 23 if short else (28 if compact else 40))
	_studio.add_theme_font_size_override("font_size", 12 if short else 15)
	_subtitle.add_theme_font_size_override("font_size", 12 if short else (15 if compact else 17))
	status.add_theme_font_size_override("font_size", 12 if short else 15)
	chapter_map.set_layout(compact, short, size.x < 455.0)
	for b in [new_button,confirm_button,cancel_button]:
		b.custom_minimum_size.y = 30 if very_short else (34 if short else (44 if compact else 48))
		b.add_theme_font_size_override("font_size", 15 if compact else 19)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#ccdadd"))
	var w := size.x
	var h := size.y
	draw_circle(Vector2(w*0.82,h*0.22),h*0.11,Color("#f3f0e5"))
	draw_colored_polygon(PackedVector2Array([Vector2(0,h*0.59),Vector2(w*.14,h*.28),Vector2(w*.33,h*.55),Vector2(w*.57,h*.30),Vector2(w*.82,h*.53),Vector2(w,h*.32),Vector2(w,h),Vector2(0,h)]),Color("#8da79b"))
	draw_colored_polygon(PackedVector2Array([Vector2(0,h*.75),Vector2(w*.16,h*.56),Vector2(w*.36,h*.77),Vector2(w*.68,h*.55),Vector2(w,h*.69),Vector2(w,h),Vector2(0,h)]),Color("#536f63"))

func refresh_checkpoint() -> void:
	_confirming = false
	var save := Save.new(checkpoint_path).load_checkpoint()
	var levels := Progress.new(checkpoint_path,progress_path)
	continue_button.disabled = save.is_empty()
	level_two_button.disabled = not levels.unlocked(2)
	level_three_button.disabled = not levels.unlocked(3)
	level_four_button.disabled = not levels.unlocked(4)
	level_five_button.disabled = not levels.unlocked(5)
	level_six_button.disabled = not levels.unlocked(6)
	level_seven_button.disabled = not levels.unlocked(7)
	level_eight_button.disabled = not levels.unlocked(8)
	level_nine_button.disabled = not levels.unlocked(9)
	level_ten_button.disabled = not levels.unlocked(10)
	level_eleven_button.disabled = not levels.unlocked(11)
	level_twelve_button.disabled = not levels.unlocked(12)
	for b in chapter_map.buttons + [new_button]: b.show()
	chapter_map.show()
	chapter_map.set_progress(
		[true, not level_two_button.disabled, not level_three_button.disabled, not level_four_button.disabled, not level_five_button.disabled, not level_six_button.disabled, not level_seven_button.disabled, not level_eight_button.disabled, not level_nine_button.disabled, not level_ten_button.disabled, not level_eleven_button.disabled, not level_twelve_button.disabled],
		[not save.is_empty() and save.stage == State.Stage.COMPLETE, levels.chapter_two_complete(), levels.chapter_three_complete(), levels.chapter_four_complete(), levels.chapter_five_complete(), levels.chapter_six_complete(), levels.chapter_seven_complete(), levels.chapter_eight_complete(), levels.chapter_nine_complete(), levels.chapter_ten_complete(), levels.chapter_eleven_complete(), levels.chapter_twelve_complete()])
	confirm_button.hide()
	cancel_button.hide()
	status.text = "Termine les chapitres pour débloquer la suite." if not levels.unlocked(12) else ("Les douze chapitres sont accessibles." if not levels.chapter_twelve_complete() else "Les douze chapitres sont terminés !")
	if continue_button.disabled:
		status.text = "Commence avec Nouvelle partie."
		new_button.grab_focus()
	else:
		chapter_map.buttons[chapter_map.selected-1].grab_focus()

func select_level(level: int) -> bool:
	if _confirming or level < 1 or level > PATHS.size(): return false
	if level == 1 and Save.new(checkpoint_path).load_checkpoint().is_empty(): return false
	if level > 1 and not Progress.new(checkpoint_path,progress_path).unlocked(level): return false
	return _go(PATHS[level-1])

func request_new_game() -> void:
	if _confirming: return
	if FileAccess.file_exists(checkpoint_path) or FileAccess.file_exists(progress_path):
		_confirming = true
		for b in chapter_map.buttons + [new_button]: b.hide()
		chapter_map.hide()
		status.text = "Recommencer efface la progression locale des chapitres. Confirmer ?"
		confirm_button.show()
		cancel_button.show()
		cancel_button.grab_focus()
	else:
		_go(PATHS[0])

func confirm_new() -> bool:
	if not _confirming: return false
	# Explicit confirmation; leave the original save until progress clearing succeeds.
	if not Progress.new(checkpoint_path,progress_path).clear() or not Save.new(checkpoint_path).clear():
		status.text = "Impossible d’effacer la progression."
		return false
	_confirming = false
	return _go(PATHS[0])

func cancel_new() -> void:
	refresh_checkpoint()

func _go(path: String) -> bool:
	if not ResourceLoader.exists(path): return false
	chapter_requested.emit(path)
	if navigate_on_selection and get_tree().current_scene == self:
		return get_tree().change_scene_to_file(path) == OK
	return true
