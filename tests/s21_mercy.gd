extends SceneTree
const Save := preload("res://scripts/core/save_service.gd")
const State := preload("res://scripts/core/chapter_state.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const Seven := preload("res://scenes/world/chapter_seven.tscn")
const CHECKPOINT := "user://test_s21_mercy_checkpoint.json"
const LEVELS := "user://test_s21_mercy_levels.json"
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
func interact(game: Node3D,target: Node3D) -> void:
	game.player.global_position = target.global_position + Vector3(0,0.1,1)
	check(game.player.interaction.nearest_target(game.player) == target,"Router directs the intended target")
	check(target.interact(game.player),"Target interaction accepted")
func finish_dialogue(game: Node3D) -> void:
	for i in range(10):
		if not game.presenter.is_active(): break
		game.presenter.advance()

func run() -> void:
	var save := Save.new(CHECKPOINT)
	var progress := Progress.new(CHECKPOINT,LEVELS)
	save.clear()
	progress.clear()
	check(not progress.unlocked(7),"New profile cannot access chapter seven")
	check(save.save_checkpoint(State.Stage.COMPLETE,range(10)), "Seed earlier checkpoint")
	check(progress.mark_two_complete() and progress.mark_three_complete() and progress.mark_four_complete() and progress.mark_five_complete(), "Seed previous chapters")
	check(not progress.unlocked(7) and not progress.mark_seven_complete(),"Chapter six is required")
	check(progress.mark_six_complete() and progress.unlocked(7),"Chapter six unlocks mercy")
	var game := Seven.instantiate()
	game.checkpoint_path = CHECKPOINT
	game.progress_path = LEVELS
	root.add_child(game)
	current_scene = game
	await process_frame
	check(game.guide.interaction_enabled and not game.companion.interaction_enabled and not game.king.interaction_enabled and not game.mercy_choice.enabled,"Initial objective gates")
	check(is_instance_valid(game.get_node_or_null("ChapterIntro")),"Chapter seven has intro")
	interact(game,game.guide)
	game.presenter.close_dialogue(false)
	check(not paused and game.step == 0,"Cancelled guide dialogue doesn't advance")
	interact(game,game.guide)
	finish_dialogue(game)
	check(game.step == 1 and not game.companion.interaction_enabled,"Refuge walk gates companion")
	check(game.marker.global_position.is_equal_approx(game.REFUGE),"Marker directs refuge")
	check(not game.mercy_choice.interact(game.player),"Choice disabled until dialogue")
	# Actual character movement on the open path, not a phase-advancing teleport.
	Input.action_press("move_forward")
	for frame in range(240):
		await physics_frame
		if game.step == 2: break
	Input.action_release("move_forward")
	check(game.step == 2 and game.player.global_position.distance_to(game.REFUGE) <= game.REFUGE_RADIUS + 0.2,"Walking physically reaches refuge")
	check(game.companion.interaction_enabled and not game.mercy_choice.enabled,"Companion now available")
	interact(game,game.companion)
	game.presenter.close_dialogue(false)
	check(game.step == 2 and not game.mercy_choice.enabled,"Cancelled companion dialogue retains step")
	interact(game,game.companion)
	finish_dialogue(game)
	check(game.step == 3 and game.mercy_choice.enabled and game.anger_choice.enabled,"Two explicit choices available")
	check(not game.king.interaction_enabled,"Saul unavailable before mercy")
	interact(game,game.anger_choice)
	check(paused and game.presenter.current.dialogue_id == game.REFLECTION_ID,"Rancour opens gentle reflection")
	check(not progress.chapter_seven_complete() and not game.complete,"Reflection doesn't mark completion")
	finish_dialogue(game)
	check(not paused and game.step == 3 and game.anger_choice.enabled and game.mercy_choice.enabled,"Reflective retry without penalties")
	interact(game,game.mercy_choice)
	check(game.step == 4 and game.king.interaction_enabled and not game.mercy_choice.enabled and not game.anger_choice.enabled,"Mercy opens final conversation and disables choices")
	check(not game.mercy_choice.interact(game.player),"Choice cannot be repeated")
	check(not progress.chapter_seven_complete(),"No checkpoint until the final dialogue")
	interact(game,game.king)
	game.presenter.close_dialogue(false)
	check(not paused and game.step == 4 and not progress.chapter_seven_complete(),"Incomplete final conversation not saved")
	interact(game,game.king)
	finish_dialogue(game)
	await process_frame
	await process_frame
	check(game.step == 5 and game.complete and not game.marker.visible,"Biblical ending reached")
	check(progress.chapter_seven_complete(),"Completed chapter persisted")
	var transition := game.get_node_or_null("ChapterTransition")
	check(is_instance_valid(transition) and not transition.next_button.visible,"Final achievement card has no nonexistent next chapter")
	current_scene = null
	game.free()
	check(not paused,"Disposal releases modal pause")
	save.clear()
	progress.clear()
	print("SPRINT21 MERCY RESULT: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
