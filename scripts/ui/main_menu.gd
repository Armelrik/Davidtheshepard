extends Control
## Original local game menu; never clears an existing checkpoint without confirmation.
const Save := preload("res://scripts/core/save_service.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const State := preload("res://scripts/core/chapter_state.gd")
const PATHS := ["res://scenes/world/chapter_one.tscn", "res://scenes/world/chapter_two.tscn", "res://scenes/world/chapter_three.tscn", "res://scenes/world/chapter_four.tscn", "res://scenes/world/chapter_five.tscn"]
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
var confirm_button: Button
var cancel_button: Button
var status: Label
var heading: Label
var _confirming := false
var _panel: PanelContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#18372de9")
	style.border_color = Color("#d0b77a")
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	for side in [SIDE_TOP,SIDE_BOTTOM,SIDE_LEFT,SIDE_RIGHT]:
		style.set_content_margin(side, 20)
	_panel.add_theme_stylebox_override("panel", style)
	center.add_child(_panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 7)
	_panel.add_child(rows)
	rows.add_child(_label("MELRIK STUDIO", 15, Color("#dfc98c")))
	heading = _label("David le Berger", 40)
	rows.add_child(heading)
	rows.add_child(_label("Aventure biblique · explore, prends soin, sers", 17))
	continue_button = _button("Continuer · chapitre 1", rows, func(): select_level(1))
	new_button = _button("Nouvelle partie · chapitre 1", rows, request_new_game)
	level_two_button = _button("Chapitre 2 · L’appel de David", rows, func(): select_level(2))
	level_three_button = _button("Chapitre 3 · Les provisions", rows, func(): select_level(3))
	level_four_button = _button("Chapitre 4 · Auprès de Saül", rows, func(): select_level(4))
	level_five_button = _button("Chapitre 5 · David et Goliath", rows, func(): select_level(5))
	status = _label("", 15, Color("#dfc98c"))
	rows.add_child(status)
	confirm_button = _button("Oui, commencer une nouvelle partie", rows, confirm_new)
	cancel_button = _button("Annuler", rows, cancel_new)
	resized.connect(_layout)
	refresh_checkpoint()
	_layout()

func _label(caption: String, font_size: int, color := Color("#fff1d2")) -> Label:
	var item := Label.new()
	item.text = caption
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", color)
	return item

func _button(caption: String, rows: VBoxContainer, callback: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size.y = 48
	b.add_theme_font_size_override("font_size", 19)
	for mode in ["normal","hover","pressed","disabled","focus"]:
		var st := StyleBoxFlat.new()
		st.bg_color = Color("#314c3b") if mode == "normal" else Color("#51744c")
		if mode == "disabled": st.bg_color = Color("#273e36")
		st.border_color = Color("#cbb77c") if mode != "disabled" else Color("#6a7767")
		st.set_border_width_all(1)
		st.set_corner_radius_all(8)
		b.add_theme_stylebox_override(mode, st)
	rows.add_child(b)
	b.pressed.connect(callback)
	return b

func _layout() -> void:
	var compact := size.y < 540 or size.x < 800
	_panel.custom_minimum_size.x = minf(530, maxf(280, size.x - 24))
	heading.add_theme_font_size_override("font_size", 28 if compact else 40)
	for b in [continue_button,new_button,level_two_button,level_three_button,level_four_button,level_five_button,confirm_button,cancel_button]:
		b.custom_minimum_size.y = 34 if compact else 48
		b.add_theme_font_size_override("font_size", 15 if compact else 19)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#dcbd81"))
	var w := size.x
	var h := size.y
	draw_circle(Vector2(w*0.82,h*0.22),h*0.11,Color("#ffe9a8"))
	draw_colored_polygon(PackedVector2Array([Vector2(0,h*0.59),Vector2(w*.14,h*.28),Vector2(w*.33,h*.55),Vector2(w*.57,h*.30),Vector2(w*.82,h*.53),Vector2(w,h*.32),Vector2(w,h),Vector2(0,h)]),Color("#7b9567"))
	draw_colored_polygon(PackedVector2Array([Vector2(0,h*.75),Vector2(w*.16,h*.56),Vector2(w*.36,h*.77),Vector2(w*.68,h*.55),Vector2(w,h*.69),Vector2(w,h),Vector2(0,h)]),Color("#476849"))

func refresh_checkpoint() -> void:
	_confirming = false
	var save := Save.new(checkpoint_path).load_checkpoint()
	var levels := Progress.new(checkpoint_path,progress_path)
	continue_button.disabled = save.is_empty()
	level_two_button.disabled = not levels.unlocked(2)
	level_three_button.disabled = not levels.unlocked(3)
	level_four_button.disabled = not levels.unlocked(4)
	level_five_button.disabled = not levels.unlocked(5)
	for b in [continue_button,new_button,level_two_button,level_three_button,level_four_button,level_five_button]: b.show()
	confirm_button.hide()
	cancel_button.hide()
	status.text = "Termine les chapitres pour débloquer la suite." if not levels.unlocked(5) else ("Les cinq chapitres sont accessibles." if not levels.chapter_five_complete() else "Les cinq chapitres sont terminés !")
	(new_button if continue_button.disabled else continue_button).grab_focus()

func select_level(level: int) -> bool:
	if _confirming or level < 1 or level > PATHS.size(): return false
	if level == 1 and Save.new(checkpoint_path).load_checkpoint().is_empty(): return false
	if level > 1 and not Progress.new(checkpoint_path,progress_path).unlocked(level): return false
	return _go(PATHS[level-1])

func request_new_game() -> void:
	if _confirming: return
	if FileAccess.file_exists(checkpoint_path) or FileAccess.file_exists(progress_path):
		_confirming = true
		for b in [continue_button,new_button,level_two_button,level_three_button,level_four_button,level_five_button]: b.hide()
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
