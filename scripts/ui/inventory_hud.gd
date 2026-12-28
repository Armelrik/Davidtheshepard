extends PanelContainer
## Read-only quest inventory indicator, reusable on mobile and desktop.
const MissionInventory := preload("res://scripts/core/mission_inventory.gd")
var inventory: MissionInventory
var shown_item: StringName = MissionInventory.PROVISIONS
var label: Label
var _collected_once := false

func configure(state: MissionInventory, item_id: StringName = MissionInventory.PROVISIONS) -> void:
	if inventory != null and inventory.changed.is_connected(_inventory_changed):
		inventory.changed.disconnect(_inventory_changed)
	inventory = state
	shown_item = item_id
	_collected_once = inventory != null and inventory.has_item(shown_item)
	if inventory != null:
		inventory.changed.connect(_inventory_changed)
	_refresh()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	position = Vector2(12, 62)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#18372de9")
	style.set_corner_radius_all(8)
	for side in [SIDE_TOP,SIDE_BOTTOM]:
		style.set_content_margin(side, 6)
	for side in [SIDE_LEFT,SIDE_RIGHT]:
		style.set_content_margin(side, 10)
	add_theme_stylebox_override("panel", style)
	label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color("#f8edce"))
	add_child(label)
	_refresh()

func _inventory_changed(item_id: StringName, quantity: int) -> void:
	if item_id != shown_item:
		return
	if quantity > 0:
		_collected_once = true
	_refresh()

func _refresh() -> void:
	if label == null:
		return
	visible = inventory != null and MissionInventory.is_known(shown_item)
	if not visible:
		return
	var item_name := "Provisions" if shown_item == MissionInventory.PROVISIONS else "Lyre"
	if inventory.has_item(shown_item):
		label.text = "Sac · %s × 1" % item_name
	elif _collected_once:
		label.text = "Sac · Provisions livrées" if shown_item == MissionInventory.PROVISIONS else "Sac · Lyre déposée"
	else:
		label.text = "Sac · %s à prendre" % item_name
