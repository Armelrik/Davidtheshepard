extends PanelContainer
## Read-only, session-local view of the existing optional service phases.
## No separate collection state: the services remain the source of truth.
const BasketService := preload("res://scripts/narrative/village_service.gd")
const GardenService := preload("res://scripts/narrative/village_garden_service.gd")
const MobileControls := preload("res://scripts/ui/mobile_controls.gd")

var basket: BasketService
var garden: GardenService
var hud: CanvasLayer
var label: Label

func configure(basket_service: BasketService, garden_service: GardenService, chapter_hud: CanvasLayer) -> void:
	_disconnect_sources()
	basket = basket_service
	garden = garden_service
	hud = chapter_hud
	if is_instance_valid(basket):
		basket.progress_changed.connect(_phase_changed)
	if is_instance_valid(garden):
		garden.progress_changed.connect(_phase_changed)
	_refresh()

func _ready() -> void:
	name = "ServiceInventory"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#213936ed")
	style.border_color = Color("#83b0a2")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		style.set_content_margin(side, 10.0)
	for side in [SIDE_TOP, SIDE_BOTTOM]:
		style.set_content_margin(side, 5.0)
	add_theme_stylebox_override("panel", style)
	label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", Color("#e9f2e7"))
	add_child(label)
	_refresh()

func _disconnect_sources() -> void:
	if is_instance_valid(basket) and basket.progress_changed.is_connected(_phase_changed):
		basket.progress_changed.disconnect(_phase_changed)
	if is_instance_valid(garden) and garden.progress_changed.is_connected(_phase_changed):
		garden.progress_changed.disconnect(_phase_changed)

func _phase_changed(_phase: int) -> void:
	_refresh()

func held_items() -> PackedStringArray:
	var items := PackedStringArray()
	if is_instance_valid(basket) and basket.phase == BasketService.Phase.RETURN:
		items.append("Panier")
	if is_instance_valid(garden) and garden.phase == GardenService.Phase.WATER:
		items.append("Cruche")
	return items

func _refresh() -> void:
	if not is_instance_valid(label) or not is_inside_tree():
		return
	var items := held_items()
	label.text = "Sac : " + " · ".join(items) if not items.is_empty() else ""
	visible = not items.is_empty() and _place()

func _process(_delta: float) -> void:
	# Re-evaluate only geometry/visibility; mission state remains signal driven.
	# HUD text may wrap a frame later, and overlays may pause between signals.
	if not is_instance_valid(label) or label.text.is_empty():
		return
	visible = _place()

func _place() -> bool:
	if not is_instance_valid(hud) or not is_instance_valid(hud.root) or not is_instance_valid(hud.top):
		return false
	if get_tree().paused or hud.ending.visible or not hud.top.is_visible_in_tree():
		return false
	var view_size: Vector2 = hud.root.size
	var text_size := 14 if view_size.x < 900 else 16
	if label.get_theme_font_size("font_size") != text_size:
		label.add_theme_font_size_override("font_size", text_size)
	var card_size := get_combined_minimum_size()
	size = card_size
	var top_bounds: Rect2 = hud.top.get_rect()
	position = Vector2(top_bounds.position.x, top_bounds.end.y + 6.0)
	var bottom_limit := view_size.y - 8.0
	if hud.controls.visible:
		bottom_limit = minf(bottom_limit, hud.controls.position.y - 6.0)
	# Reserve the full joystick hit region, including on desktop touch screens.
	var chapter := hud.get_parent()
	if MobileControls.enabled() or (is_instance_valid(chapter) and is_instance_valid(chapter.get("touch_controls"))):
		var touch_scale := clampf(minf(view_size.x / 1280.0, view_size.y / 720.0), 0.4, 1.0)
		bottom_limit = minf(bottom_limit, view_size.y - 196.0 * touch_scale - 6.0)
	# On very short or unusually constrained viewports, omit the badge instead
	# of obscuring movement controls or the primary objective.
	return position.y + card_size.y <= bottom_limit and position.x + card_size.x <= top_bounds.end.x

func _exit_tree() -> void:
	_disconnect_sources()
