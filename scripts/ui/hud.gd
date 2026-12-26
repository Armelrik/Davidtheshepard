extends CanvasLayer

const MobileControls = preload("res://scripts/ui/mobile_controls.gd")

var title_label: Label
var hint_label: Label
var counter_label: Label
var direction_label: Label
var ending: PanelContainer

func label(text: String, size: int, color: Color = Color("#f8f2dd")) -> Label:
	var item := Label.new()
	item.text = text
	item.add_theme_font_size_override("font_size", size)
	item.add_theme_color_override("font_color", color)
	return item

func panel(bg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var theme_box := StyleBoxFlat.new()
	theme_box.bg_color = bg
	theme_box.set_corner_radius_all(12)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		theme_box.set_content_margin(side, 16.0)
	p.add_theme_stylebox_override("panel", theme_box)
	return p

func _ready() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var top := panel(Color("#1b2b25e8"))
	top.position = Vector2(22, 22)
	root.add_child(top)
	var rows := VBoxContainer.new()
	top.add_child(rows)
	rows.add_child(label("MELRIK STUDIO  /  DAVID LE BERGER", 13, Color("#d6be86")))
	title_label = label("", 27)
	rows.add_child(title_label)
	hint_label = label("", 16)
	rows.add_child(hint_label)
	direction_label = label("", 17, Color("#e4c981"))
	rows.add_child(direction_label)
	var stats := panel(Color("#1b2b25e8"))
	root.add_child(stats)
	stats.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	stats.offset_left = -238
	stats.offset_right = -22
	stats.offset_top = 22
	counter_label = label("", 22)
	stats.add_child(counter_label)
	var controls := panel(Color("#1b2b25e8"))
	root.add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	controls.offset_left = 22
	controls.offset_top = -98
	var control_rows := VBoxContainer.new()
	controls.add_child(control_rows)
	control_rows.add_child(label("ZQSD / WASD / flèches : marcher   •   E / ESPACE : appeler   •   R : recommencer", 15))
	control_rows.add_child(label("Clic droit + souris : tourner   •   Molette : zoom   •   C : recentrer au nord", 15))
	if MobileControls.enabled():
		controls.hide()
	ending = panel(Color("#203b2bf5"))
	root.add_child(ending)
	ending.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ending.offset_left = -260
	ending.offset_right = 260
	ending.offset_top = -120
	ending.offset_bottom = 120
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
		endrows.add_child(line)
	ending.hide()

func refresh(title: String, hint: String, recruited: int, direction: String, complete: bool) -> void:
	title_label.text = title
	hint_label.text = hint.replace("E ou ESPACE", "Appeler").replace("avec E.", "avec Appeler.").replace("R pour recommencer", "Rejouer") if MobileControls.enabled() else hint
	counter_label.text = "Brebis : %d / 10" % recruited
	direction_label.text = direction
	ending.visible = complete
