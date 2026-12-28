extends SceneTree

const Chapter := preload("res://scenes/world/chapter_one.tscn")
const ServiceHUD := preload("res://scripts/ui/service_inventory_hud.gd")
const Touch := preload("res://scripts/ui/mobile_controls.gd")
const Journal := preload("res://scripts/narrative/shepherd_journal.gd")
const Pause := preload("res://scripts/ui/pause_menu.gd")
const BasketService := preload("res://scripts/narrative/village_service.gd")
const GardenService := preload("res://scripts/narrative/village_garden_service.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + message)
	if not ok:
		failures += 1

func frames(count: int = 5) -> void:
	for i in range(count):
		await process_frame

func attach(chapter: Node3D) -> ServiceHUD:
	# The fixture can run independently before or after actual chapter integration.
	var existing: ServiceHUD = chapter.hud.root.get_node_or_null("ServiceInventory")
	if existing != null:
		return existing
	var badge := ServiceHUD.new()
	badge.configure(chapter.village_service, chapter.garden_service, chapter.hud)
	chapter.hud.root.add_child(badge)
	return badge

func interact(chapter: Node3D, target: Node3D, finish: bool = true) -> void:
	chapter.player.global_position = target.global_position + Vector3(-1, 0.1, 0)
	check(target.interact(chapter.player), "Interact with %s" % target.name)
	var presenter: CanvasLayer = chapter.dialogue_presenter
	if not presenter.is_active():
		return
	if finish:
		for i in range(10):
			if not presenter.is_active():
				break
			presenter.advance()
	else:
		presenter.close_dialogue(false)

func check_layout(chapter: Node3D, badge: ServiceHUD, touch: Control, dims: Vector2i) -> void:
	root.size = dims
	await frames(8)
	var view_size: Vector2 = chapter.hud.root.size
	var bounds := badge.get_global_rect()
	check(badge.is_visible_in_tree(), "Held items visible at %s" % str(dims))
	check(Rect2(Vector2.ZERO, view_size).encloses(bounds), "Badge stays inside %s" % str(dims))
	check(not bounds.intersects(chapter.hud.top.get_global_rect()) and not bounds.intersects(chapter.hud.stats.get_global_rect()), "Primary HUD unobscured at %s" % str(dims))
	check(not chapter.hud.controls.visible or not bounds.intersects(chapter.hud.controls.get_global_rect()), "Desktop instructions unobscured at %s" % str(dims))
	check(not bounds.intersects(Pause.pause_rect(view_size)) and not bounds.intersects(Journal.button_rect(view_size)), "Pause and journal targets unobscured at %s" % str(dims))
	# Input circle rectangles conservatively bound the hit regions, not just drawings.
	var stick_radius: float = 96.0 * touch.control_scale()
	var joystick := Rect2(touch.joystick_center() - Vector2.ONE * stick_radius, Vector2.ONE * stick_radius * 2.0)
	var safe := not bounds.intersects(joystick)
	var centers: Dictionary = touch.button_centers()
	for action in centers:
		var radius: float = touch.radius_for(action)
		safe = safe and not bounds.intersects(Rect2(centers[action] - Vector2.ONE * radius, Vector2.ONE * radius * 2.0))
	check(safe, "Touch targets unobscured at %s" % str(dims))

func run() -> void:
	root.size = Vector2i(640, 360)
	var chapter := Chapter.instantiate()
	root.add_child(chapter)
	await frames()
	var badge := attach(chapter)
	var touch := Touch.new()
	chapter.add_child(touch)
	chapter.touch_controls = touch
	var stage: int = chapter.state.stage
	var basket: Node3D = chapter.village_service
	var garden: Node3D = chapter.garden_service
	await frames()
	check(not badge.visible and badge.held_items().is_empty(), "Empty bag badge is hidden")
	check(badge.mouse_filter == Control.MOUSE_FILTER_IGNORE and badge.label.mouse_filter == Control.MOUSE_FILTER_IGNORE, "No input interception")
	interact(chapter, basket.requester)
	check(not badge.visible and basket.phase == BasketService.Phase.COLLECT, "Accepting the request does not acquire a basket")
	interact(chapter, basket.neighbor, false)
	check(not badge.visible and basket.phase == BasketService.Phase.COLLECT, "Cancelled basket pickup not acquired")
	interact(chapter, basket.neighbor)
	await frames()
	check(badge.visible and badge.held_items() == PackedStringArray(["Panier"]) and badge.label.text == "Sac : Panier", "Basket collected once and shown")
	interact(chapter, garden.well, false)
	await frames()
	check(badge.held_items() == PackedStringArray(["Panier"]) and garden.phase == GardenService.Phase.OFFER, "Cancelled well interaction retains existing basket")
	interact(chapter, garden.well)
	await frames()
	check(badge.visible and badge.held_items() == PackedStringArray(["Panier", "Cruche"]) and badge.label.text == "Sac : Panier · Cruche", "Concurrent services show both items")
	# Both realistic long objective statuses and checkpoint toast coexist with inventory.
	chapter.checkpoint_message = "Progression sauvegardée."
	chapter._checkpoint_message_remaining = 4.0
	chapter.refresh_hud()
	for dims in [Vector2i(640,360), Vector2i(852,393), Vector2i(1280,720)]:
		await check_layout(chapter, badge, touch, dims)
		# Mobile build hides desktop instructions.
		chapter.hud.controls.hide()
		await check_layout(chapter, badge, touch, dims)
		chapter.hud.controls.show()
	root.size = Vector2i(640,360)
	await frames()
	check(chapter.journal.open_journal(), "Journal opens with both items held")
	await frames()
	check(not badge.visible and badge.held_items().size() == 2, "Journal hides presentation without losing items")
	chapter.journal.close_journal()
	await frames()
	check(badge.visible, "Closing journal restores badge")
	chapter.hud.pause_menu.request_pause()
	await frames()
	check(paused and not badge.visible, "Pause hides badge")
	chapter.hud.pause_menu.resume()
	await frames()
	check(not paused and badge.visible, "Resume restores badge")
	# Completion overlay is presentation only; even held optional items cannot
	# overlap the end-of-chapter content or become a completion prerequisite.
	chapter.set_physics_process(false)
	chapter.hud.ending.show()
	await frames()
	check(not badge.visible and badge.held_items().size() == 2, "End overlay hides badge without mutating inventory")
	chapter.hud.ending.hide()
	chapter.set_physics_process(true)
	await frames()
	check(badge.visible, "When end overlay closes the intact badge reappears")
	interact(chapter, garden.garden, false)
	await frames()
	check(badge.held_items().size() == 2 and badge.visible, "Cancelled watering consumes nothing")
	interact(chapter, garden.garden)
	await frames()
	check(badge.held_items() == PackedStringArray(["Panier"]) and badge.label.text == "Sac : Panier", "Successful watering consumes only the jug")
	interact(chapter, basket.requester)
	await frames()
	check(badge.held_items().is_empty() and not badge.visible, "Successful delivery empties bag")
	check(chapter.state.stage == stage and chapter.recruited_count() == 0 and not paused, "No main quest or flock changes")
	chapter.free()
	var replay := Chapter.instantiate()
	root.add_child(replay)
	await frames()
	var fresh := attach(replay)
	await frames()
	check(fresh.held_items().is_empty() and not fresh.visible and replay.garden_service.phase == GardenService.Phase.OFFER and replay.village_service.phase == BasketService.Phase.OFFER, "New scene resets all optional items")
	interact(replay, replay.garden_service.well)
	await frames()
	check(fresh.held_items() == PackedStringArray(["Cruche"]) and fresh.visible, "Replay now carries water only")
	# Reload specifically while an item is still in the bag.
	replay.free()
	var reloaded := Chapter.instantiate()
	root.add_child(reloaded)
	await frames()
	var reloaded_badge := attach(reloaded)
	await frames()
	check(reloaded_badge.held_items().is_empty() and not reloaded_badge.visible, "Reload while holding water does not persist it")
	reloaded.free()
	print("SERVICE INVENTORY HUD: ", checks, " checks, ", failures, " failures")
	quit(0 if failures == 0 else 1)
