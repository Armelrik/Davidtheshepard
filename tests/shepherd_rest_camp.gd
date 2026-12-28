extends SceneTree

const World := preload("res://scenes/world/world_map.tscn")
const Chapter := preload("res://scenes/world/chapter_one.tscn")
const Camp := preload("res://scripts/narrative/shepherd_rest_camp.gd")
const Player := preload("res://scenes/player/player.tscn")
const Controls := preload("res://scripts/core/controls.gd")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Router := preload("res://scripts/player/interaction.gd")
const Touch := preload("res://scripts/ui/mobile_controls.gd")
const Other := preload("res://resources/dialogues/jesse_fr.tres")
var checks := 0
var failures := 0
var flock_calls := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok: failures += 1

func frames(count: int) -> void:
	for i in count: await physics_frame

func finish_dialogue(presenter: CanvasLayer) -> void:
	for i in range(8):
		if not presenter.is_active(): return
		presenter.advance()

func touch_tap(pos: Vector2, presenter: CanvasLayer) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 4
	event.position = pos
	event.pressed = true
	presenter._input(event)
	event.pressed = false
	presenter._input(event)

func has_body(node: Node) -> bool:
	if node is CollisionObject3D: return true
	for child in node.get_children():
		if has_body(child): return true
	return false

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
	var camp := Camp.new()
	camp.actor = actor
	camp.presenter = presenter
	world.add_child(camp)
	actor.flock_called.connect(func(_origin: Vector3): flock_calls += 1)
	var touch := Touch.new()
	root.add_child(touch)
	touch.set_anchors_preset(Control.PRESET_TOP_LEFT)
	touch.size = Vector2(1280,720)
	await frames(4)
	check(camp.global_position == Camp.CAMP_POSITION and camp.is_in_group(Router.TARGET_GROUP), "Camp is standalone and registered with the common router")
	check(camp.get_node("RestDecor").get_child_count() == 15 and not has_body(camp), "Original low-poly camp props do not add obstacles")
	check(camp.global_position.distance_to(Vector3(0,0,25)) > 12.0, "Camp lies outside main pen objective and flock radius")
	check(actor.interaction.nearest_target(actor) == null and not camp.interact(actor), "Flock action unaffected at the pen, no remote rest")
	var query := PhysicsRayQueryParameters3D.create(camp.global_position + Vector3(4,1,0), camp.global_position + Vector3.UP, 1)
	check(world.get_world_3d().direct_space_state.intersect_ray(query).is_empty(), "Clear approach from east at body height on real map")
	actor.global_position = camp.global_position + Vector3(4,0.1,0)
	await frames(4)
	check(camp._hint.visible and not camp._prompt.visible and not camp.can_interact(actor), "Hint visible at approach, no remote prompt")
	Input.action_press("move_left")
	for i in range(45):
		await physics_frame
		if actor.global_position.distance_to(camp.global_position) < 1.5: break
	Input.action_release("move_left")
	await frames(4)
	check(actor.global_position.distance_to(camp.global_position) < 2.0, "Player reaches camp with actual movement input")
	check(actor.interaction.nearest_target(actor) == camp and camp._prompt.visible, "Common router selects rest camp and displays action")
	var foreign := Node3D.new()
	world.add_child(foreign)
	foreign.global_position = actor.global_position
	check(not camp.can_interact(foreign) and not camp.interact(foreign), "Only authorized actor can rest")
	foreign.free()
	paused = true
	check(not camp.interact(actor), "Existing pause cannot be stolen")
	paused = false
	check(presenter.open_dialogue(Other) and not camp.interact(actor), "Other modal cannot be replaced")
	presenter.close_dialogue(false)
	var before: Vector3 = actor.global_position
	Input.action_press("call_flock")
	await frames(2)
	Input.action_release("call_flock")
	await process_frame
	check(presenter.is_active() and presenter.current.dialogue_id == &"rest_camp" and paused, "Actual desktop action opens optional contemplative pause")
	check(presenter.reference_label.visible and presenter.reference_label.text.begins_with("Repère biblique (hors dialogue)") and presenter.reference_label.text.contains("Jean 10:11–18"), "Biblical reflection distinct from narrative")
	Input.action_press("move_left")
	await frames(10)
	Input.action_release("move_left")
	check(actor.global_position.is_equal_approx(before) and flock_calls == 0, "Game time/actor suspended, no flock action")
	presenter.close_dialogue(false)
	check(not paused and not presenter.is_active(), "Cancellation preserves normal play")
	await frames(25)
	touch.set_talk_available(true, "Se reposer")
	touch.begin_touch(2, touch.button_centers().call_flock)
	await frames(2)
	touch.end_touch(2)
	check(presenter.is_active() and presenter.current.dialogue_id == &"rest_camp", "Actual touch action opens same rest experience")
	for extent in [Vector2(640,360), Vector2(568,320), Vector2(375,667)]:
		presenter.root_control.set_anchors_preset(Control.PRESET_TOP_LEFT)
		presenter.root_control.size = extent
		presenter._layout()
		await frames(4)
		check(Rect2(Vector2.ZERO, extent).encloses(presenter.panel.get_global_rect()), "Rest dialogue stays within compact viewport %s" % extent)
		check(not presenter.close_button.get_global_rect().intersects(presenter.continue_button.get_global_rect()), "Distinct action buttons at %s" % extent)
	for i in range(8):
		if not presenter.is_active(): break
		touch_tap(presenter.continue_button.get_global_rect().get_center(), presenter)
	check(not paused and not presenter.is_active(), "Touch finish exits rest")
	await frames(25)
	check(actor.interaction.request(actor) == Router.Result.TARGET and paused, "Rest is repeatable without rewards or state gating")
	finish_dialogue(presenter)
	check(not paused and flock_calls == 0, "Repeated rest leaves flock input untouched")
	actor.global_position = Vector3(0,0.1,25)
	await frames(25)
	check(not camp._prompt.visible and not camp._hint.visible and actor.interaction.nearest_target(actor) == null, "Away from camp, regular action restored")
	world.queue_free()
	touch.queue_free()
	await process_frame
	await check_chapter()
	print("SHEPHERD REST CAMP RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func check_chapter() -> void:
	# Actual composition, deliberately not current_scene to avoid save writes.
	var chapter := Chapter.instantiate()
	root.add_child(chapter)
	await frames(3)
	var actor: Node3D = chapter.player
	var camp: Node3D = chapter.rest_camp
	var stage: int = chapter.state.stage
	var goal: Vector3 = chapter.current_goal()
	var flock: int = chapter.recruited_count()
	var basket_phase: int = chapter.village_service.phase
	var garden_phase: int = chapter.garden_service.phase
	var touch := Touch.new()
	chapter.add_child(touch)
	chapter.touch_controls = touch
	check(camp.actor == actor and camp.presenter == chapter.dialogue_presenter, "Actual ChapterOne installs rest module")
	actor.global_position = camp.global_position + Vector3(1.0,0.1,0)
	await frames(4)
	check(actor.interaction.nearest_target(actor) == camp and touch._interaction_caption == "Repos", "Actual chapter routes contextual mobile rest caption")
	touch.begin_touch(7, touch.button_centers().call_flock)
	await frames(2)
	touch.end_touch(7)
	check(chapter.dialogue_presenter.is_active() and chapter.dialogue_presenter.current.dialogue_id == &"rest_camp" and paused, "Actual chapter touch opens same contemplative rest")
	var before: Vector3 = actor.global_position
	await frames(30)
	check(actor.global_position.is_equal_approx(before), "Actual chapter pause preserves player position")
	finish_dialogue(chapter.dialogue_presenter)
	check(not paused and chapter.state.stage == stage and chapter.current_goal() == goal and chapter.recruited_count() == flock, "Actual chapter rest leaves objective and flock unchanged")
	check(chapter.village_service.phase == basket_phase and chapter.garden_service.phase == garden_phase, "Actual chapter rest leaves independent side services unchanged")
	actor.global_position = Vector3(0,0.1,25)
	await frames(25)
	check(actor.interaction.nearest_target(actor) == null and not touch._talk_available, "Actual chapter restores Appeler at pen")
	chapter.queue_free()
	await process_frame
