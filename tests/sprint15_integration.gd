extends SceneTree

const Chapter := preload("res://scenes/world/chapter_one.tscn")
const Mobile := preload("res://scripts/ui/mobile_controls.gd")
const Router := preload("res://scripts/player/interaction.gd")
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
	var discovery: Node3D = chapter.scenic_discovery
	var camp: Node3D = chapter.rest_camp
	var presenter: CanvasLayer = chapter.dialogue_presenter
	var touch := Mobile.new()
	chapter.add_child(touch)
	chapter.touch_controls = touch
	var stage: int = chapter.state.stage
	var goal: Vector3 = chapter.current_goal()
	check(actor.interaction.nearest_target(actor) == null and chapter.service_inventory.held_items().is_empty(), "Initial pen and bag unchanged")
	actor.global_position = discovery.global_position + Vector3(1.7, 0.1, 0)
	await frames(3)
	check(actor.interaction.nearest_target(actor) == discovery and touch._interaction_caption == "Découvrir", "Discovery is available via shared router")
	Input.action_press("call_flock")
	await frames(2)
	Input.action_release("call_flock")
	await process_frame
	check(presenter.is_active() and presenter.current.dialogue_id == &"scenic_olive_reflection", "PC action opens reflection")
	presenter.close_dialogue(false)
	await frames(25)
	check(not discovery.visited and actor.interaction.nearest_target(actor) == discovery, "Cancelled discovery can be retried")
	check(actor.interaction.request(actor) == Router.Result.TARGET, "Discovery retry routed correctly")
	while presenter.is_active(): presenter.advance()
	await frames(25)
	check(discovery.visited and actor.interaction.nearest_target(actor) == null, "Read discovery restores ordinary action")
	actor.global_position = camp.global_position + Vector3(1.5, 0.1, 0)
	await frames(3)
	check(actor.interaction.nearest_target(actor) == camp and touch._interaction_caption == "Repos", "Rest camp receives distinct caption")
	touch.begin_touch(5, touch.button_centers()["call_flock"])
	await frames(2)
	touch.end_touch(5)
	await process_frame
	check(presenter.is_active() and presenter.current.dialogue_id == &"rest_camp" and paused, "Touch action opens optional camp pause")
	for i in range(30): await process_frame
	while presenter.is_active(): presenter.advance()
	await frames(25)
	check(not paused and actor.interaction.nearest_target(actor) == camp, "Rest repeatable and returns to gameplay")
	check(chapter.state.stage == stage and chapter.current_goal() == goal and chapter.recruited_count() == 0, "Optional experiences do not advance quest or flock")
	check(chapter.service_inventory.held_items().is_empty() and chapter.optional_goal_text().is_empty(), "Rest and discovery cannot alter service inventory or objective")
	actor.global_position = Vector3(0, 0.1, 25)
	await frames(3)
	check(not touch._talk_available and actor.interaction.nearest_target(actor) == null, "Return to pen restores call")
	chapter.queue_free()
	await process_frame
	print("SPRINT15 INTEGRATION RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
