extends VBoxContainer
## Menu-only journey selector. Button callbacks and saved-level authority stay in MainMenu.

const CHAPTER_COUNT := 12
const TITLES := ["Le troupeau", "L’appel de David", "Les provisions", "Auprès de Saül", "David et Goliath", "L’amitié avec Jonathan", "David épargne Saül", "David devient roi", "L’accueil de Mephibosheth", "Nathan et David", "Un cœur renouvelé", "David transmet à Salomon"]
const THEMES := [
	"Fidélité · Prendre soin de chacun.",
	"Humilité · Accueillir un appel sans chercher les honneurs.",
	"Service · Aider avec simplicité.",
	"Compassion · Mettre son talent au service des autres.",
	"Courage · Choisir la confiance plutôt que sa seule force.",
	"Loyauté · Faire grandir une amitié fidèle.",
	"Miséricorde · Refuser la vengeance et choisir la paix.",
	"Responsabilité · Rendre service à ceux qui nous sont confiés.",
	"Bonté · Garder sa parole et accueillir avec dignité.",
	"Vérité · Reconnaître ses fautes et leurs conséquences.",
	"Grâce · Se tourner vers Dieu avec un cœur sincère.",
	"Transmission · Encourager ceux qui nous succèdent.",
]

var trail: Control
var title_label: Label
var theme_label: Label
var buttons: Array[Button] = []
var status_labels: Array[Label] = []
var unlocked: Array[bool] = [true, false, false, false, false, false, false, false, false, false, false, false]
var completed: Array[bool] = [false, false, false, false, false, false, false, false, false, false, false, false]
var selected := 1
var _compact := false
var _short := false
var _two_rows := false
var _elapsed := 0.0
const REVEAL_TIME := 0.72

func _ready() -> void:
	add_theme_constant_override("separation", 3)
	trail = Control.new()
	trail.name = "JourneyTrail"
	trail.custom_minimum_size.y = 95
	trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(trail)
	trail.resized.connect(_layout_trail)
	trail.draw.connect(_draw_trail)
	title_label = _label(23, Color("#f1f5f2"))
	add_child(title_label)
	theme_label = _label(16, Color("#c1d9cb"))
	add_child(theme_label)
	set_process(false)

func _label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func bind_nodes(nodes: Array[Button]) -> void:
	if not buttons.is_empty() or nodes.size() != CHAPTER_COUNT:
		return
	buttons = nodes
	for index in range(buttons.size()):
		var button := buttons[index]
		button.text = str(index+1)
		button.name = "Chapter%d" % (index+1)
		# Focus and hover reveal the chapter, but only the owner's press handler can launch it.
		button.focus_entered.connect(preview.bind(index+1))
		button.mouse_entered.connect(preview.bind(index+1))
		var label := _label(12, Color("#b6c8bf"))
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		trail.add_child(label)
		status_labels.append(label)
	_update_appearance()
	_layout_trail()

func set_layout(compact: bool, short: bool, _narrow: bool = false) -> void:
	_compact = compact
	_short = short
	_two_rows = true
	trail.custom_minimum_size.y = 112 if short else (158 if compact else 174)
	title_label.add_theme_font_size_override("font_size", 17 if short else (20 if compact else 23))
	theme_label.add_theme_font_size_override("font_size", 12 if short else (14 if compact else 16))
	_layout_trail()

func set_progress(available: Array[bool], finished: Array[bool]) -> void:
	if available.size() != CHAPTER_COUNT or finished.size() != CHAPTER_COUNT:
		return
	unlocked = available.duplicate()
	completed = finished.duplicate()
	# Show the next playable chapter by default; after the last chapter, show the finale.
	selected = 1
	for index in range(CHAPTER_COUNT):
		if unlocked[index]:
			selected = index+1
			if not completed[index]:
				break
	_update_appearance()
	_reveal()

func preview(chapter: int) -> void:
	if chapter < 1 or chapter > CHAPTER_COUNT or chapter == selected:
		return
	selected = chapter
	_update_appearance()
	_reveal()

func _reveal() -> void:
	_elapsed = 0.0
	set_process(true)
	trail.queue_redraw()

func _process(delta: float) -> void:
	_elapsed = minf(_elapsed + delta, REVEAL_TIME)
	trail.queue_redraw()
	if _elapsed >= REVEAL_TIME:
		set_process(false)

func _status(index: int) -> String:
	if not unlocked[index]:
		return "Bloqué"
	if completed[index]:
		return "Terminé"
	return "Disponible"

func _update_appearance() -> void:
	if buttons.is_empty():
		return
	for index in range(buttons.size()):
		var button := buttons[index]
		var label := status_labels[index]
		var current := index+1 == selected
		var tint := Color("#657970")
		var fill := Color("#304541")
		if unlocked[index]:
			tint = Color("#d3c09a")
			fill = Color("#5d583f")
		if completed[index] and unlocked[index]:
			tint = Color("#a9d0b1")
			fill = Color("#3d7559")
		if current:
			tint = Color("#f3dea8")
		for mode in ["normal", "hover", "pressed", "disabled", "focus"]:
			var style := StyleBoxFlat.new()
			style.bg_color = fill.lightened(0.10) if mode in ["hover", "pressed"] else fill
			style.border_color = Color("#f1f5f2") if mode == "focus" else tint
			style.set_corner_radius_all(100)
			style.set_border_width_all(3 if current or mode == "focus" else 1)
			if mode == "focus":
				style.draw_center = false
			# Circle styles have no inherited text margins.
			for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
				style.set_content_margin(side, 0)
			button.add_theme_stylebox_override(mode, style)
		button.add_theme_color_override("font_disabled_color", Color("#e0d2b7") if unlocked[index] else Color("#abb9b1"))
		button.tooltip_text = TITLES[index] + " · " + _status(index)
		label.text = "Fait" if completed[index] and unlocked[index] else ("Prêt" if unlocked[index] else "Bloqué")
		label.add_theme_color_override("font_color", tint)
	title_label.text = "%d · %s" % [selected, TITLES[selected-1]]
	theme_label.text = THEMES[selected-1]
	trail.queue_redraw()

func _node_center(index: int) -> Vector2:
	var lane_y := 23.0 if _short else (31.0 if _compact else 36.0)
	var bend := 2.0 if _short else 6.0
	if _two_rows:
		# Six nodes on top, then the path turns right and returns along the second row.
		var column := index if index < 6 else 11-index
		var row_y := lane_y if index < 6 else lane_y+(48.0 if _short else (67.0 if _compact else 82.0))
		return Vector2((float(column)+0.5)*trail.size.x/6.0, row_y + (bend if index % 2 == 1 else -bend))
	return Vector2((float(index)+0.5)*trail.size.x/float(CHAPTER_COUNT), lane_y + (bend if index % 2 == 1 else -bend))

func _layout_trail() -> void:
	if buttons.is_empty():
		return
	var lane_width := trail.size.x / (6.0 if _two_rows else float(CHAPTER_COUNT))
	var diameter := minf(38.0 if _short else (48.0 if _compact else 56.0), lane_width - 8.0)
	diameter = maxf(24, diameter)
	for index in range(buttons.size()):
		var center := _node_center(index)
		var button := buttons[index]
		button.custom_minimum_size = Vector2.ONE * diameter
		button.size = Vector2.ONE * diameter
		button.position = center - Vector2.ONE * diameter * 0.5
		button.add_theme_font_size_override("font_size", 17 if _short else 20)
		var label := status_labels[index]
		label.add_theme_font_size_override("font_size", 10 if _short or lane_width < 48.0 else 12)
		label.size = Vector2(maxf(1.0, lane_width - 4.0), 15)
		label.position = Vector2(center.x - label.size.x * 0.5, center.y + diameter*0.5 + 2.0)
	trail.queue_redraw()

func _draw_trail() -> void:
	if buttons.is_empty():
		return
	for index in range(CHAPTER_COUNT-1):
		var a := _node_center(index)
		var b := _node_center(index+1)
		var earned := completed[index] and unlocked[index+1]
		var tint := Color("#b8c5a5") if earned else Color("#5e776d")
		# Dots describe a journey rather than a geographical route.
		for point in range(1, 9):
			var t := float(point) / 9.0
			var p := a.lerp(b, t) + Vector2.UP * sin(t*PI)*3.0
			trail.draw_circle(p, 1.6 if _short else 2.1, tint)
	var center := _node_center(selected-1)
	var radius := buttons[selected-1].size.x*0.5 + 3.0
	var pulse := 1.0 - clampf(_elapsed / REVEAL_TIME, 0.0, 1.0)
	trail.draw_arc(center, radius+4.0*pulse, 0.0, TAU, 48, Color(0.95, 0.83, 0.58, 0.52+0.20*pulse), 1.5, true)
