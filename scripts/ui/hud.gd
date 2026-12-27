extends CanvasLayer

const MobileControls = preload("res://scripts/ui/mobile_controls.gd")
const PauseMenu = preload("res://scripts/ui/pause_menu.gd")

var title_label: Label
var hint_label: Label
var counter_label: Label
var direction_label: Label
var ending: PanelContainer
var root: Control
var top: PanelContainer
var stats: PanelContainer
var controls: PanelContainer
var ending_title: Label
var control_labels: Array[Label] = []
var pause_menu: CanvasLayer
var _layout_frames := 0

func label(text: String, font_size: int, color: Color = Color("#f8f2dd")) -> Label:
	var item := Label.new()
	item.text = text
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", color)
	return item

func panel(bg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme_box := StyleBoxFlat.new()
	theme_box.bg_color = bg
	theme_box.set_corner_radius_all(12)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		theme_box.set_content_margin(side, 12.0)
	p.add_theme_stylebox_override("panel", theme_box)
	return p

func _ready() -> void:
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top = panel(Color("#1b2b25e8"))
	root.add_child(top)
	var rows := VBoxContainer.new()
	top.add_child(rows)
	rows.add_child(label("MELRIK STUDIO  /  DAVID LE BERGER", 13, Color("#d6be86")))
	title_label = label("", 27)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(title_label)
	hint_label = label("", 16)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(hint_label)
	direction_label = label("", 17, Color("#e4c981"))
	direction_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(direction_label)
	stats = panel(Color("#1b2b25e8"))
	root.add_child(stats)
	counter_label = label("", 22)
	stats.add_child(counter_label)
	controls = panel(Color("#1b2b25e8"))
	root.add_child(controls)
	var control_rows := VBoxContainer.new()
	controls.add_child(control_rows)
	control_labels.append(label("ZQSD / WASD / flèches : marcher   •   E / ESPACE : appeler   •   R : recommencer", 15))
	control_labels.append(label("Clic droit + souris : tourner   •   Molette : zoom   •   C : nord   •   P / Échap : pause", 15))
	for line in control_labels:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		control_rows.add_child(line)
	if MobileControls.enabled():
		controls.hide()
	ending = panel(Color("#203b2bf5"))
	root.add_child(ending)
	var endrows := VBoxContainer.new()
	ending.add_child(endrows)
	for item in [
		["Mission accomplie", 32],
		["Tu as ramené les dix brebis.", 21],
		["La fidélité se vit dans les petites choses.", 17],
		["Inspiré de 1 Samuel 16–17 et Luc 16:10.", 15],
		["Rejouer" if MobileControls.enabled() else "R pour recommencer", 17],
	]:
		var line := label(item[0], item[1])
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		endrows.add_child(line)
		if ending_title == null:
			ending_title = line
	ending.hide()
	pause_menu = PauseMenu.new()
	pause_menu.chapter = get_parent()
	add_child(pause_menu)
	root.resized.connect(_layout)
	_layout()

func _layout() -> void:
	var size := root.size
	var compact := size.x < 900
	var scale_factor := clampf(size.x / 1280.0, 0.62, 1.0)
	var margin := 16.0 * scale_factor
	var stats_width := 176.0 if compact else 206.0
	top.position = Vector2(margin, margin)
	top.size = Vector2(maxf(235.0, size.x - stats_width - 3.0 * margin), 0.0)
	title_label.add_theme_font_size_override("font_size", 20 if compact else 27)
	hint_label.add_theme_font_size_override("font_size", 14 if compact else 16)
	direction_label.add_theme_font_size_override("font_size", 14 if compact else 17)
	stats.position = Vector2(size.x - stats_width - margin, margin)
	stats.size = Vector2(stats_width, 0)
	counter_label.add_theme_font_size_override("font_size", 15 if compact else 22)
	var control_width := minf(840.0, size.x - 2.0 * margin)
	controls.size.x = control_width
	for line in control_labels:
		line.add_theme_font_size_override("font_size", 13 if compact else 15)
	# Wrapped Label minimum sizes are recomputed by containers after their width changes.
	# Settle over the next few frames rather than retaining the initial giant panel.
	_layout_frames = 4
	_settle_controls()
	var ending_width := minf(540.0, size.x - 2.0 * margin)
	ending_title.add_theme_font_size_override("font_size", 24 if compact else 32)
	ending.size = Vector2(ending_width, 0.0)
	ending.position = Vector2((size.x - ending_width) * 0.5, (size.y - ending.get_combined_minimum_size().y) * 0.5)

func _process(_delta: float) -> void:
	if _layout_frames > 0:
		_layout_frames -= 1
		_settle_controls()

func _settle_controls() -> void:
	if not is_instance_valid(controls):
		return
	var margin := 16.0 * clampf(root.size.x / 1280.0, 0.62, 1.0)
	controls.size.y = controls.get_combined_minimum_size().y
	controls.position = Vector2(margin, root.size.y - controls.size.y - margin)

func refresh(title: String, hint: String, recruited: int, direction: String, complete: bool) -> void:
	title_label.text = title
	hint_label.text = hint.replace("E ou ESPACE", "Appeler").replace("avec E.", "avec Appeler.").replace("R pour recommencer", "Rejouer") if MobileControls.enabled() else hint
	counter_label.text = "Brebis : %d / 10" % recruited
	direction_label.text = direction
	ending.visible = complete
