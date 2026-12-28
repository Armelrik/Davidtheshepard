extends SceneTree

const Chapter := preload("res://scenes/world/chapter_one.tscn")
const Mobile := preload("res://scripts/ui/mobile_controls.gd")
const Router := preload("res://scripts/player/interaction.gd")
const Garden := preload("res://scripts/narrative/village_garden_service.gd")
const Basket := preload("res://scripts/narrative/village_service.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition: failures += 1

func frames(count: int) -> void:
	for i in count: await physics_frame

func run() -> void:
	root.size = Vector2i(640, 360)
	var chapter := Chapter.instantiate()
	root.add_child(chapter)
	await frames(3)
	var actor: Node3D = chapter.player
	var service: Node3D = chapter.garden_service
	var presenter: CanvasLayer = chapter.dialogue_presenter
	var touch := Mobile.new()
	chapter.add_child(touch)
	chapter.touch_controls = touch
	var stage: int = chapter.state.stage
	check(service.phase == Garden.Phase.OFFER and chapter.optional_goal_text().is_empty(), "Garden starts hidden in objective HUD")
	check(actor.interaction.nearest_target(actor) == null, "Flock call at pen unobstructed")
	actor.global_position = service.well.global_position + Vector3(-0.8, 0.1, 0)
	await frames(3)
	check(actor.interaction.nearest_target(actor) == service.well and touch._interaction_caption == "Puiser", "Well is selected and mobile action is contextual")
	Input.action_press("call_flock")
	await frames(2)
	Input.action_release("call_flock")
	await process_frame
	check(presenter.is_active() and presenter.current.dialogue_id == &"garden_water", "Actual PC action opens garden interaction")
	while presenter.is_active(): presenter.advance()
	await frames(25)
	check(service.phase == Garden.Phase.WATER and chapter.optional_goal_text().contains("arroser"), "HUD displays pending garden task")
	check(chapter.state.stage == stage and chapter.recruited_count() == 0, "Optional task did not advance story or recruit")
	chapter.village_service.phase = Basket.Phase.COLLECT
	check(chapter.optional_goal_text() == service.status_text(), "Concurrent optional tasks display a single active hint")
	actor.global_position = service.garden.global_position + Vector3(-0.9, 0.1, 0)
	await frames(3)
	check(actor.interaction.nearest_target(actor) == service.garden and touch._interaction_caption == "Arroser", "Garden interaction caption switches on touch")
	touch.begin_touch(5, touch.button_centers()["call_flock"])
	await frames(2)
	touch.end_touch(5)
	await process_frame
	check(presenter.is_active() and presenter.current.dialogue_id == &"garden_care", "Actual touch action opens watering interaction")
	while presenter.is_active(): presenter.advance()
	await frames(25)
	check(service.phase == Garden.Phase.COMPLETE, "Garden task finishes once both interactions completed")
	check(chapter.optional_goal_text() == chapter.village_service.status_text(), "Unfinished basket service gets priority after watering")
	chapter.village_service.phase = Basket.Phase.COMPLETE
	chapter.refresh_hud()
	await frames(4)
	check(chapter.optional_goal_text().contains("jardin arrosé"), "Completion visible while other service done")
	check(chapter.state.stage == stage and chapter.recruited_count() == 0 and not paused, "No change to chapter or pause")
	check(chapter.hud.top.size.y < chapter.hud.root.size.y * 0.65, "HUD stays compact at 640x360")
	chapter.queue_free()
	await process_frame
	print("SPRINT14 INTEGRATION RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
