extends SceneTree
# Exercise Sprint 6 on actual Chapter One, not its persisted current_scene.
const Chapter := preload("res://scenes/world/chapter_one.tscn")
const Interaction := preload("res://scripts/player/interaction.gd")
var checks := 0
var failures := 0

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
	for i in range(12):
		if not presenter.is_active():
			break
		presenter.advance()

func run() -> void:
	var chapter := Chapter.instantiate()
	root.add_child(chapter)
	await frames(3)
	var jesse: Node3D = chapter.villagers[0]
	var artisan: Node3D = chapter.villagers[1]
	var original_stage: int = chapter.state.stage
	var original_count: int = chapter.recruited_count()
	var original_position := jesse.global_position
	check(jesse.routine_is_valid() and artisan.routine_is_valid(), "Actual chapter NPC routes accepted")
	await frames(210)
	check(jesse.global_position.distance_to(original_position) > 0.3, "Isaï moves in real chapter")
	var service = chapter.village_service
	var presenter = chapter.dialogue_presenter
	var actor = chapter.player
	check(service.phase == 0 and service.status_text().is_empty(), "Optional service initially available, no objective imposed")
	var requester: Node3D = service.requester
	var neighbor: Node3D = service.neighbor
	actor.global_position = requester.global_position + Vector3(-1.0, 0.1, 0.0)
	await frames(2)
	check(actor.interaction.nearest_target(actor) == requester, "Actual interaction router selects potter")
	check(actor.interaction.request(actor) == Interaction.Result.TARGET and paused, "Actual router opens optional service dialogue")
	finish_dialogue(presenter)
	await frames(25)
	check(service.phase == 1 and not paused, "Completing request starts optional objective")
	check(chapter.hud.direction_label.text.contains(service.status_text()), "Optional objective displayed in HUD")
	actor.global_position = neighbor.global_position + Vector3(-1.0, 0.1, 0.0)
	await frames(2)
	check(actor.interaction.nearest_target(actor) == neighbor, "Neighbor is reachable from open plaza")
	check(actor.interaction.request(actor) == Interaction.Result.TARGET, "Actual router opens basket pickup")
	finish_dialogue(presenter)
	await frames(25)
	check(service.phase == 2, "Basket collected through dialogue")
	actor.global_position = requester.global_position + Vector3(-1.0, 0.1, 0.0)
	await frames(2)
	check(actor.interaction.request(actor) == Interaction.Result.TARGET, "Actual router returns basket")
	finish_dialogue(presenter)
	await frames(25)
	check(service.phase == 3 and not paused, "Optional service completed")
	check(chapter.state.stage == original_stage and chapter.recruited_count() == original_count, "Optional service leaves main objectives and flock unchanged")
	var sheep: Node3D = chapter.sheep[0]
	sheep.global_position = Vector3(0, 0.1, -25)
	sheep.visual.update_pose(0.1, 0.0, true)
	check(sheep.visual.care_pose() == &"graze", "Chapter supplies actual pasture landmark")
	sheep.global_position = Vector3(-27, 0.1, -4)
	sheep.visual.update_pose(0.1, 0.0, true)
	check(sheep.visual.care_pose() == &"drink", "Chapter supplies actual water landmark")
	sheep.global_position = Vector3(0, 0.1, 25)
	sheep.visual.update_pose(0.1, 0.0, true)
	check(sheep.visual.care_pose() == &"rest", "Chapter supplies actual resting landmark")
	sheep.visual.update_pose(0.1, 2.0, true)
	check(sheep.visual.care_pose() == &"walk", "Moving takes precedence over care poses")
	chapter.queue_free()
	await process_frame
	print("SPRINT6 INTEGRATION RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
