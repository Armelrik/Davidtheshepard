extends SceneTree
const Save := preload("res://scripts/core/save_service.gd")
const State := preload("res://scripts/core/chapter_state.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const Four := preload("res://scenes/world/chapter_four.tscn")
var checks := 0
var failures := 0
const CHECKPOINT := "user://test_s9_checkpoint.json"
const LEVELS := "user://test_s9_levels.json"

func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
func interact(game: Node3D, index: int) -> void:
	var target: Node3D = game.targets[index]
	game.player.global_position = target.global_position + Vector3(0,0.1,1)
	check(game.player.interaction.nearest_target(game.player) == target, "Router target %d" % index)
	check(target.interact(game.player), "Interaction %d" % index)
func complete_dialogue(game: Node3D) -> void:
	for i in range(10):
		if not game.presenter.is_active(): break
		game.presenter.advance()

func run() -> void:
	var save := Save.new(CHECKPOINT)
	var progress := Progress.new(CHECKPOINT, LEVELS)
	save.clear()
	progress.clear()
	check(not progress.unlocked(4) and not progress.mark_four_complete(), "Chapter four blocked")
	check(save.save_checkpoint(State.Stage.COMPLETE, range(10)), "Fixture checkpoint")
	var file := FileAccess.open(LEVELS, FileAccess.WRITE)
	file.store_string('{"version":1,"chapter_two_complete":true}')
	file.close()
	check(progress.unlocked(3) and not progress.unlocked(4), "Legacy save preserves chapter three")
	check(progress.mark_three_complete() and progress.unlocked(4), "Chapter three unlocks palace")
	check(not progress.chapter_four_complete(), "Not yet completed")
	var game := Four.instantiate()
	game.checkpoint_path = CHECKPOINT
	game.progress_path = LEVELS
	root.add_child(game)
	current_scene = game
	await process_frame
	check(not game.has_lyre and not game.pickup.enabled and not game.performance.enabled, "Initial objective gating")
	interact(game,0)
	game.presenter.close_dialogue(false)
	check(game.step == 0, "Cancel steward dialogue")
	interact(game,0)
	complete_dialogue(game)
	interact(game,1)
	check(game.has_lyre and game.step == 2 and game.carried_lyre.visible, "Lyre collected")
	check(not game.pickup.interact(game.player), "Cannot collect twice")
	interact(game,2)
	complete_dialogue(game)
	check(game.step == 3 and not game.complete, "Musical service unlocked")
	interact(game,3)
	check(game.performance_active and game.performance_timer.time_left > 0, "Performance running")
	game.presenter.close_dialogue(false)
	check(not game.performance_active and game.has_lyre and game.step == 3 and game.performance_timer.is_stopped(), "Cancel and retry")
	interact(game,3)
	game.finish_performance()
	check(game.complete and not game.has_lyre and not game.performance_active, "Service complete")
	check(progress.chapter_four_complete(), "Completion persisted")
	check(progress.mark_two_complete() and progress.chapter_four_complete(), "Replay preserves later completion")
	await process_frame
	await process_frame
	var card := game.get_node_or_null("ChapterTransition")
	check(is_instance_valid(card) and paused, "Chapter four opens completion modal")
	if is_instance_valid(card):
		check(card.can_continue and card.next_scene_path.ends_with("chapter_five.tscn"), "Palace offers valley chapter")
	current_scene = null
	game.free()
	check(not paused, "Completion modal releases pause on disposal")
	check(progress.clear() and not progress.unlocked(3), "Reset clears progression")
	save.clear()
	print("SAUL CHAPTER: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
