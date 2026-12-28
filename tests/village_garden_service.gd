extends SceneTree
# Actual map/player/router/presenter integration, with existing basket service concurrently.
const World := preload("res://scenes/world/world_map.tscn")
const Chapter := preload("res://scenes/world/chapter_one.tscn")
const Player := preload("res://scenes/player/player.tscn")
const Controls := preload("res://scripts/core/controls.gd")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Router := preload("res://scripts/player/interaction.gd")
const Garden := preload("res://scripts/narrative/village_garden_service.gd")
const Basket := preload("res://scripts/narrative/village_service.gd")
const Other := preload("res://resources/dialogues/jesse_fr.tres")
const Touch := preload("res://scripts/ui/mobile_controls.gd")

var checks := 0
var failures := 0
var progress_events: Array[int] = []
var flock_calls := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame

func finish_dialogue(presenter: CanvasLayer) -> void:
	for i in range(8):
		if not presenter.is_active():
			return
		presenter.advance()

func press_action() -> void:
	Input.action_press("call_flock")
	await frames(2)
	Input.action_release("call_flock")
	await process_frame

func make_service(world: Node3D, actor: Node3D, presenter: CanvasLayer) -> Node3D:
	var service := Garden.new()
	service.actor = actor
	service.presenter = presenter
	world.add_child(service)
	return service

func touch_tap(pos: Vector2, presenter: CanvasLayer) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 4
	event.position = pos
	event.pressed = true
	presenter._input(event)
	event.pressed = false
	presenter._input(event)

func run() -> void:
	Controls.install()
	root.size = Vector2i(1280,720)
	var world := Node3D.new()
	root.add_child(world)
	world.add_child(World.instantiate())
	var actor := Player.instantiate()
	actor.position = Vector3(0, 0.1, 25)
	world.add_child(actor)
	var presenter := Presenter.new()
	world.add_child(presenter)
	var basket := Basket.new()
	basket.actor = actor
	basket.presenter = presenter
	world.add_child(basket)
	var service := make_service(world, actor, presenter)
	service.progress_changed.connect(func(value: int): progress_events.append(value))
	actor.flock_called.connect(func(_origin: Vector3): flock_calls += 1)
	var touch := Touch.new()
	root.add_child(touch)
	touch.set_anchors_preset(Control.PRESET_TOP_LEFT)
	touch.size = Vector2(1280,720)
	await frames(3)
	var well: Node3D = service.well
	var garden: Node3D = service.garden
	var router: Node3D = actor.interaction
	var dry: Color = garden.soil.material_override.albedo_color
	check(service.phase == Garden.Phase.OFFER and service.status_text() == "", "Inactive mission does not add HUD text")
	check(well.is_in_group(Router.TARGET_GROUP) and garden.is_in_group(Router.TARGET_GROUP), "Existing router discovers both context targets")
	check(well.jug.visible and not garden.jug.visible, "One visible jug before collecting water")
	check(router.nearest_target(actor) == null, "Flock action untouched at initial spawn")
	check(not well.interact(actor), "Remote direct interaction refused")
	check(not garden.interact(actor), "Cannot water before collecting")
	var query := PhysicsRayQueryParameters3D.create(well.global_position + Vector3.UP, garden.global_position + Vector3.UP, 1)
	check(world.get_world_3d().direct_space_state.intersect_ray(query).is_empty(), "Clear walking route at body height")
	actor.global_position = well.global_position + Vector3(0, 0.1, -0.8)
	await frames(4)
	check(router.nearest_target(actor) == well and well._prompt.visible, "Well interactable and prompt visible")
	check(well._prompt.text.contains("puiser") or well._prompt.text.contains("Puiser"), "Prompt describes collecting water")
	paused = true
	check(not well.interact(actor), "Other modal pause blocks service")
	paused = false
	var foreign := Node3D.new()
	world.add_child(foreign)
	foreign.global_position = well.global_position
	check(not well.interact(foreign), "Wrong actor cannot interact")
	foreign.free()
	await press_action()
	check(presenter.is_active() and presenter.current.dialogue_id == &"garden_water" and paused, "Actual input opens fictional collection dialogue")
	check(service.phase == Garden.Phase.OFFER and flock_calls == 0, "Opening offer does not collect water or call flock")
	presenter.close_dialogue(false)
	check(not paused and service.phase == Garden.Phase.OFFER and progress_events.is_empty(), "Cancelling does not collect")
	await frames(25)
	touch.set_talk_available(true, "Puiser")
	touch.begin_touch(2, touch.button_centers().call_flock)
	await frames(2)
	touch.end_touch(2)
	check(touch._talk_available and presenter.is_active() and presenter.current.dialogue_id == &"garden_water", "Touch context opens water dialogue")
	await frames(3)
	for i in range(8):
		if not presenter.is_active():
			break
		touch_tap(presenter.continue_button.get_global_rect().get_center(), presenter)
	check(service.phase == Garden.Phase.WATER and progress_events == [Garden.Phase.WATER] and not paused, "Accept with touch collects exactly once")
	check(not well.jug.visible and not garden.jug.visible, "Collected jug no longer visible at well")
	check(service.status_text().contains("arroser") and service.status_text().length() < 45, "Short guidance to the garden")
	check(not well.interact(actor), "Cannot collect twice")
	check(presenter.open_dialogue(Other), "Unrelated conversation allowed")
	finish_dialogue(presenter)
	check(service.phase == Garden.Phase.WATER and progress_events.size() == 1, "Unrelated dialogue completion has no effect")
	# Walk with real action inputs across the authored route.
	var target := garden.global_position + Vector3(0, 0.1, -0.8)
	var movement := Vector2(target.x - actor.global_position.x, target.z - actor.global_position.z).normalized()
	Input.action_press("move_right", movement.x)
	Input.action_press("move_back", movement.y)
	for i in range(100):
		await physics_frame
		if actor.global_position.distance_to(target) < 0.35:
			break
	Input.action_release("move_right")
	Input.action_release("move_back")
	await frames(3)
	check(actor.global_position.distance_to(target) < 0.5, "Actual walking input reaches garden")
	check(router.nearest_target(actor) == garden and garden._prompt.visible, "Garden enabled only after collecting")
	check(router.request(actor) == Router.Result.TARGET and presenter.current.dialogue_id == &"garden_care", "Context interaction opens watering dialogue")
	check(presenter.reference_label.visible and presenter.reference_label.text.contains("Luc 16:10"), "Biblical reference appears outside imagined speech")
	check(presenter.reference_label.text.begins_with("Repère biblique (hors dialogue)"), "Reference distinctly labeled")
	presenter.close_dialogue(false)
	check(service.phase == Garden.Phase.WATER and garden.soil.material_override.albedo_color == dry and not garden.jug.visible, "Cancel before watering preserves soil and jug state")
	await frames(25)
	check(router.request(actor) == Router.Result.TARGET, "Watering can be retried")
	finish_dialogue(presenter)
	check(service.phase == Garden.Phase.COMPLETE, "Completing conversation waters garden")
	check(garden.soil.material_override.albedo_color != dry and garden.jug.visible and garden.watered, "Visible soil darkening and jug arrival confirm watering")
	check(progress_events == [Garden.Phase.WATER, Garden.Phase.COMPLETE], "Exactly two ordered transitions")
	check(not garden.interact(actor) and not well.interact(actor), "Completed targets are idempotent")
	check(not paused and flock_calls == 0 and basket.phase == Basket.Phase.OFFER, "No flock call, basket progression or retained pause")
	check(router.nearest_target(actor) == null, "Action returns to flock after completion")
	check(service.status_text().contains("arrosé"), "Completion guidance reflects status")
	service.queue_free()
	await frames(3)
	var replacement := make_service(world, actor, presenter)
	check(replacement.phase == Garden.Phase.OFFER and replacement.well.jug.visible and not replacement.garden.jug.visible, "New session resets garden without save mutation")
	world.queue_free()
	touch.queue_free()
	await process_frame
	await test_full_chapter()
	print("VILLAGE GARDEN RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func test_full_chapter() -> void:
	var chapter := Chapter.instantiate()
	root.add_child(chapter)
	await frames(3)
	var actor: Node3D = chapter.player
	var presenter: CanvasLayer = chapter.dialogue_presenter
	var router: Node3D = actor.interaction
	var service: Node3D = chapter.garden_service
	var stage: int = chapter.state.stage
	var goal: Vector3 = chapter.current_goal()
	var touch := Touch.new()
	chapter.add_child(touch)
	chapter.touch_controls = touch
	await frames(3)
	check(router.nearest_target(actor) == null and not touch._talk_available, "Chapter's initial Appeler is unchanged")
	check(chapter.optional_goal_text() == "", "Chapter HUD starts without garden objective")
	actor.global_position = service.well.global_position + Vector3(0, 0.1, -0.8)
	await frames(25)
	check(router.nearest_target(actor) == service.well, "Garden well coexists with moving village NPCs")
	check(touch._talk_available and touch._interaction_caption == "Puiser", "Chapter mobile button says Puiser")
	await press_action()
	check(presenter.is_active() and presenter.current.dialogue_id == &"garden_water", "Chapter's actual player routes water interaction")
	finish_dialogue(presenter)
	check(chapter.optional_goal_text() == service.status_text() and service.phase == Garden.Phase.WATER, "Chapter HUD shows active garden task")
	actor.global_position = service.garden.global_position + Vector3(0, 0.1, -0.8)
	await frames(25)
	check(router.nearest_target(actor) == service.garden and touch._talk_available and touch._interaction_caption == "Arroser", "Garden target coexists with moving NPCs and contextual mobile caption")
	await press_action()
	check(presenter.is_active() and presenter.current.dialogue_id == &"garden_care", "Chapter's actual player routes watering")
	finish_dialogue(presenter)
	check(service.phase == Garden.Phase.COMPLETE and chapter.optional_goal_text().contains("jardin arrosé"), "Chapter HUD reports completion")
	check(chapter.state.stage == stage and chapter.current_goal() == goal and chapter.recruited_count() == 0, "Main objective and flock are unchanged")
	check(chapter.village_service.phase == Basket.Phase.OFFER and not chapter._checkpoint_active, "Basket mission and checkpoint are unchanged")
	actor.global_position = Vector3(0, 0.1, 25)
	await frames(3)
	check(router.nearest_target(actor) == null and not touch._talk_available, "Pen action returns to Appeler on chapter touch layout")
	chapter.queue_free()
	await process_frame
