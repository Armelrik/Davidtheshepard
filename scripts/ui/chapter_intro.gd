extends CanvasLayer
## Local cinematic title card, purely presentational and never modal.
signal finished

const DURATION := 6.8
const FADE_IN := 0.65
const FADE_OUT := 0.85
const CHAPTERS := {
	1: ["Fidèle dans les petites choses", "1 Samuel 16–17 · Fiction pédagogique"],
	2: ["L’appel de David", "1 Samuel 16:11–13 · Adaptation pédagogique"],
	3: ["Les provisions", "1 Samuel 17:17–18 · Adaptation pédagogique"],
	4: ["Auprès de Saül", "1 Samuel 16:14–23 · Retour en arrière (adaptation)"],
	5: ["David et Goliath", "1 Samuel 17 · Adaptation pédagogique"],
	6: ["L’amitié avec Jonathan", "1 Samuel 18:1–4 ; 20:42 · Adaptation pédagogique"],
	7: ["David épargne Saül", "1 Samuel 24 · Plus tard (adaptation pédagogique)"],
	8: ["David devient roi", "2 Samuel 5:1–5 · Des années plus tard (adaptation)"],
	9: ["L’accueil de Mephibosheth", "2 Samuel 9 · Adaptation pédagogique"],
	10: ["Nathan et David", "2 Samuel 11–12 · Adaptation familiale"],
	11: ["Un cœur renouvelé", "Psaume 51 · Méditation pédagogique"],
	12: ["David transmet à Salomon", "1 Chroniques 28–29 · Des années plus tard"],
}

# Pedagogical reflections for the player, never presented as dialogue or verses.
const REFLECTIONS := {
	1: ["Fidélité", "Dieu prend soin de chacun. Veille sur toutes les brebis."],
	2: ["Humilité", "Dieu regarde au cœur. Accueille son appel avec humilité."],
	3: ["Service", "L’amour de Dieu se reflète dans les gestes simples. Porte les provisions."],
	4: ["Compassion", "Dieu est compatissant. Sers Saül avec douceur, sans chercher les honneurs."],
	5: ["Courage", "Dieu est digne de confiance. Avance avec courage, sans te fier à ta seule force."],
	6: ["Loyauté", "Dieu est fidèle. Reste loyal envers ton ami, même dans l’épreuve."],
	7: ["Miséricorde", "Dieu est miséricordieux. Choisis la paix plutôt que la vengeance."],
	8: ["Responsabilité", "Dieu prend soin de son peuple. Mets ta responsabilité au service des autres."],
	9: ["Bonté", "Dieu est bon et fidèle. Garde ta parole et accueille chacun avec dignité."],
	10: ["Vérité", "Dieu est juste. Reconnaître nos fautes est important, même quand cela coûte."],
	11: ["Grâce", "Dieu est miséricordieux. Sa grâce ne s’achète pas par nos actions."],
	12: ["Transmission", "Dieu reste fidèle. Encourage ceux qui te succèdent à marcher avec lui."],
}

var root: Control
var panel: PanelContainer
var chapter_label: Label
var title_label: Label
var reference_label: Label
var virtue_label: Label
var reflection_label: Label
var _divider: ColorRect
var _chapter := 0
var _elapsed := 0.0
var _finished := false
var _rows: VBoxContainer
var _style: StyleBoxFlat
var preview_button: Button
var _preview := Callable()
var _preview_touch := -1

func enable_preview(action: Callable) -> void:
	if not is_inside_tree():
		_preview = action

## Configure before insertion. Invalid chapter IDs do not display a title card.
func configure(chapter_number: int) -> bool:
	if is_inside_tree() or _finished:
		return false
	_chapter = chapter_number if CHAPTERS.has(chapter_number) else 0
	return _chapter != 0

func _ready() -> void:
	# Above standard HUD, below touch controls/pause/dialogue/journal.
	layer = 1
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not CHAPTERS.has(_chapter) or _finished:
		skip()
		queue_free()
		return
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.modulate.a = 0.0

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	# Lower-middle region: leaves objective on top and controls below.
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.anchor_top = 0.42
	center.anchor_bottom = 0.82

	panel = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style = StyleBoxFlat.new()
	_style.bg_color = Color("#203c3af0")
	_style.border_color = Color("#a6c3b9")
	_style.set_border_width_all(1)
	_style.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", _style)
	center.add_child(panel)
	_rows = VBoxContainer.new()
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_rows)

	chapter_label = _label("CHAPITRE %d" % _chapter, Color("#b9d1c9"))
	title_label = _label(CHAPTERS[_chapter][0], Color("#f1f5f2"))
	reference_label = _label(CHAPTERS[_chapter][1], Color("#d0e8df"))
	for item in [chapter_label, title_label, reference_label]:
		_rows.add_child(item)
	_divider = ColorRect.new()
	_divider.color = Color("#a6c3b966")
	_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_divider.custom_minimum_size = Vector2(70.0, 1.0)
	_divider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_rows.add_child(_divider)
	virtue_label = _label("RÉFLEXION · %s" % REFLECTIONS[_chapter][0], Color("#dbebc7"))
	reflection_label = _label(REFLECTIONS[_chapter][1], Color("#f1f5f2"))
	_rows.add_child(virtue_label)
	_rows.add_child(reflection_label)
	if _preview.is_valid():
		preview_button = Button.new()
		preview_button.text = "Découvrir le lieu  ·  V"
		preview_button.focus_mode = Control.FOCUS_NONE
		preview_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var button_style := StyleBoxFlat.new()
		button_style.bg_color = Color("#35574f")
		button_style.border_color = Color("#a6c3b9")
		button_style.set_border_width_all(1)
		button_style.set_corner_radius_all(8)
		for edge in [SIDE_LEFT, SIDE_RIGHT]:
			button_style.set_content_margin(edge, 12.0)
		preview_button.add_theme_stylebox_override("normal", button_style)
		_rows.add_child(preview_button)
		preview_button.pressed.connect(_request_preview)
	root.resized.connect(_layout)
	_layout()

func _label(caption: String, tint: Color) -> Label:
	var item := Label.new()
	item.text = caption
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.focus_mode = Control.FOCUS_NONE
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_theme_color_override("font_color", tint)
	return item

func _layout() -> void:
	var extent := root.size
	var compact := extent.x < 800.0 or extent.y < 500.0
	var short := extent.y < 360.0
	panel.custom_minimum_size.x = minf(560.0, maxf(1.0, extent.x - (20.0 if compact else 48.0)))
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		_style.set_content_margin(side, 10.0 if compact else 22.0)
	for side in [SIDE_TOP, SIDE_BOTTOM]:
		_style.set_content_margin(side, 7.0 if short else (10.0 if compact else 16.0))
	_rows.add_theme_constant_override("separation", 3 if short else (5 if compact else 6))
	chapter_label.add_theme_font_size_override("font_size", 11 if compact else 13)
	title_label.add_theme_font_size_override("font_size", 21 if short else (25 if compact else 34))
	reference_label.add_theme_font_size_override("font_size", 11 if short else (12 if compact else 16))
	virtue_label.add_theme_font_size_override("font_size", 11 if short else (12 if compact else 15))
	reflection_label.add_theme_font_size_override("font_size", 12 if short else (14 if compact else 18))
	if is_instance_valid(preview_button):
		preview_button.custom_minimum_size.y = 31 if short else 44
		preview_button.add_theme_font_size_override("font_size", 13 if compact else 16)

func _process(delta: float) -> void:
	_elapsed += maxf(0.0, delta)
	if _elapsed >= DURATION:
		skip()
		return
	var alpha_in := smoothstep(0.0, FADE_IN, _elapsed)
	var alpha_out := 1.0 - smoothstep(DURATION - FADE_OUT, DURATION, _elapsed)
	root.modulate.a = minf(alpha_in, alpha_out)

func _request_preview() -> void:
	if _finished or not _preview.is_valid() or not is_inside_tree() or get_tree().paused or _elapsed < 0.3:
		return
	if _preview.call() == true:
		skip()

func _input(event: InputEvent) -> void:
	if _finished or not is_instance_valid(preview_button) or _elapsed < 0.3 or get_tree().paused:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_V:
		get_viewport().set_input_as_handled()
		_request_preview()
	elif event is InputEventScreenTouch:
		if event.pressed and not event.canceled and _preview_touch == -1 and preview_button.get_global_rect().has_point(event.position):
			_preview_touch = event.index
			get_viewport().set_input_as_handled()
		elif event.index == _preview_touch and (not event.pressed or event.canceled):
			_preview_touch = -1
			get_viewport().set_input_as_handled()
			if not event.canceled and preview_button.get_global_rect().has_point(event.position):
				_request_preview()
	elif event is InputEventScreenDrag and event.index == _preview_touch:
		get_viewport().set_input_as_handled()

func is_showing() -> bool:
	return is_instance_valid(root) and root.visible and not _finished

## Skip instantly without consuming input or changing the tree's pause state.
func skip() -> void:
	if _finished:
		return
	_finished = true
	set_process(false)
	if is_instance_valid(root):
		root.hide()
	finished.emit()
	if is_inside_tree():
		queue_free()
