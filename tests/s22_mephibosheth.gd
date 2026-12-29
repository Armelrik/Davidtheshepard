extends SceneTree
const Save := preload("res://scripts/core/save_service.gd")
const State := preload("res://scripts/core/chapter_state.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const Nine := preload("res://scenes/world/chapter_nine.tscn")
const CHECKPOINT := "user://test_s22_meph_checkpoint.json"
const LEVELS := "user://test_s22_meph_levels.json"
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
	check(game.player.interaction.nearest_target(game.player) == target,"Router directs intended target")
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
	check(not progress.unlocked(9),"Fresh profile cannot access chapter nine")
	check(save.save_checkpoint(State.Stage.COMPLETE,range(10)), "Seed earlier checkpoint")
	check(progress.mark_two_complete() and progress.mark_three_complete() and progress.mark_four_complete() and progress.mark_five_complete() and progress.mark_six_complete() and progress.mark_seven_complete(), "Seed previous chapters")
	check(not progress.unlocked(9) and not progress.mark_nine_complete(),"Chapter eight is required")
	check(progress.mark_eight_complete() and progress.unlocked(9),"Completion of chapter eight unlocks chapter nine")
	var game := Nine.instantiate()
	game.checkpoint_path = CHECKPOINT
	game.progress_path = LEVELS
	root.add_child(game)
	current_scene = game
	await process_frame
	check(is_instance_valid(game.get_node_or_null("ChapterIntro")),"Chapter nine intro exists")
	check(game.guest.interaction_enabled and not game.path_target.enabled and not game.food_target.enabled and not game.water_target.enabled and not game.table_target.enabled,"Initial gates")
	check(not game.guest.interact(game.player),"Guest requires proximity")
	check(not game.court.cleared and not game.court.meal.visible,"Original arrangement awaits actions")
	# Show the collision is real while no mission token is enabled.
	game.player.global_position = Vector3(0,0.1,1)
	Input.action_press("move_forward")
	for i in range(50): await physics_frame
	Input.action_release("move_forward")
	check(game.player.global_position.z > -1.9,"Crates physically prevent walking straight through")
	check(not game.path_target.interact(game.player),"Path cannot be cleared before meeting the guest")
	var initial_guest_position: Vector3 = game.guest.global_position
	interact(game,game.guest)
	game.presenter.close_dialogue(false)
	check(not paused and game.step == game.Stage.MEET and not game.path_target.enabled,"Cancel visit preserves stage")
	interact(game,game.guest)
	finish_dialogue(game)
	check(game.step == game.Stage.CLEAR_PATH and game.path_target.enabled and not game.guest.interaction_enabled,"Meeting unlocks path")
	# Check the modal guard even on a direct interact call.
	game.player.global_position = game.path_target.global_position + Vector3(0,0.1,1.3)
	paused = true
	check(not game.path_target.interact(game.player),"Paused interaction ignored")
	paused = false
	interact(game,game.path_target)
	await physics_frame
	await physics_frame
	check(game.court.cleared and game.court.obstruction.position.x == 6 and game.court.obstruction_body.position.x == 6,"Clearing relocates visible crates and collision")
	check(game.step == game.Stage.COLLECT and game.food_target.enabled and game.water_target.enabled and not game.table_target.enabled,"Collect both before serving, any order")
	check(not game.path_target.interact(game.player),"Path target is one-use")
	game.player.global_position = Vector3(0,0.1,1)
	Input.action_press("move_forward")
	for i in range(65): await physics_frame
	Input.action_release("move_forward")
	check(game.player.global_position.z < -4.5,"Actual physics movement passes through cleared corridor")
	interact(game,game.water_target)
	check(game.water and not game.food and not game.water_target.enabled and not game.table_target.enabled,"Water collected first, serving still locked")
	check(not game.water_target.interact(game.player),"No duplicate water")
	check(game.marker.global_position.is_equal_approx(game.food_target.global_position),"Marker points to missing resource")
	interact(game,game.food_target)
	check(game.food and game.step == game.Stage.SET_TABLE and game.table_target.enabled and not game.food_target.enabled,"Both resources enable serving")
	check(not game.court.meal.visible and not game.guest.interaction_enabled and not progress.chapter_nine_complete(),"No welcome or save before serving")
	interact(game,game.table_target)
	check(game.court.meal.visible and game.step == game.Stage.WELCOME and game.guest.interaction_enabled,"Serving changes table and reopens guest")
	check(game.guest.global_position.is_equal_approx(initial_guest_position),"Guest remains seated with no simulated recovery")
	interact(game,game.guest)
	game.presenter.close_dialogue(false)
	check(not paused and not game.complete and not progress.chapter_nine_complete(),"Incomplete final dialogue never saves")
	interact(game,game.guest)
	finish_dialogue(game)
	await process_frame
	await process_frame
	check(game.complete and game.step == game.Stage.COMPLETE and not game.marker.visible,"Welcome completes chapter")
	check(progress.chapter_nine_complete(),"Final chapter completion persisted")
	var transition := game.get_node_or_null("ChapterTransition")
	check(is_instance_valid(transition) and not transition.next_button.visible,"Final achievement has no next chapter")
	current_scene = null
	game.free()
	check(not paused,"Disposal releases modal pause")
	# Non-current capture fixtures can be played to completion without writing progress.
	progress.clear()
	var fixture := Nine.instantiate()
	fixture.checkpoint_path = CHECKPOINT
	fixture.progress_path = LEVELS
	root.add_child(fixture)
	await process_frame
	interact(fixture,fixture.guest)
	finish_dialogue(fixture)
	interact(fixture,fixture.path_target)
	interact(fixture,fixture.food_target)
	check(fixture.marker.global_position.is_equal_approx(fixture.water_target.global_position),"Other collection order works")
	interact(fixture,fixture.water_target)
	interact(fixture,fixture.table_target)
	interact(fixture,fixture.guest)
	finish_dialogue(fixture)
	await process_frame
	check(fixture.complete and not FileAccess.file_exists(LEVELS),"Detached capture never writes save")
	check(not fixture.has_node("ChapterTransition"),"Detached capture does not open transition")
	fixture.free()
	save.clear()
	progress.clear()
	print("SPRINT22 MEPHIBOSHETH RESULT: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
