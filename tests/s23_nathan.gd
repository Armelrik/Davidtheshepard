extends SceneTree
const Save := preload("res://scripts/core/save_service.gd")
const State := preload("res://scripts/core/chapter_state.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const Ten := preload("res://scenes/world/chapter_ten.tscn")
const CHECKPOINT := "user://test_s23_nathan_checkpoint.json"
const LEVELS := "user://test_s23_nathan_levels.json"
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func interact(game: Node3D,target: Node3D) -> void:
	game.player.global_position = target.global_position + Vector3(0,0.1,1.5)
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
	check(not progress.unlocked(10),"Fresh profile cannot access chapter ten")
	check(save.save_checkpoint(State.Stage.COMPLETE,range(10)), "Seed earlier checkpoint")
	check(progress.mark_two_complete() and progress.mark_three_complete() and progress.mark_four_complete() and progress.mark_five_complete() and progress.mark_six_complete() and progress.mark_seven_complete() and progress.mark_eight_complete(), "Seed previous chapters")
	check(not progress.unlocked(10) and not progress.mark_ten_complete(),"Chapter nine is required")
	check(progress.mark_nine_complete() and progress.unlocked(10),"Completion of chapter nine unlocks chapter ten")
	var game := Ten.instantiate()
	game.checkpoint_path = CHECKPOINT
	game.progress_path = LEVELS
	root.add_child(game)
	current_scene = game
	await process_frame
	check(is_instance_valid(game.get_node_or_null("ChapterIntro")),"Chapter ten intro exists")
	check(game.nathan.interaction_enabled and not game.panels[0].enabled and not game.recognize_choice.enabled and not game.recognize_choice.visible,"Initial gates")
	check(not game.nathan.interact(game.player),"Nathan requires proximity")
	check(not game.panels[0].interact(game.player),"Panels require opening conversation")
	# Walking through courtyard reaches the prophet without a stage teleport.
	Input.action_press("move_forward")
	for i in range(120):
		await physics_frame
		if game.player.global_position.distance_to(game.nathan.global_position) < 2.5: break
	Input.action_release("move_forward")
	check(game.player.global_position.distance_to(game.nathan.global_position)<3.0,"Walk physically reaches Nathan")
	check(game.nathan.interact(game.player),"Walk allows interaction")
	check("Bath-Shéba" in game.presenter.body_label.text and "Urie" in game.presenter.body_label.text,"Wrongdoing is explicit and narrated")
	game.presenter.close_dialogue(false)
	check(not paused and game.step == game.Stage.LISTEN,"Cancelled visit preserves stage")
	interact(game,game.nathan)
	finish_dialogue(game)
	check(game.step == game.Stage.EXAMINE and game.panels[0].enabled and game.panels[1].enabled and game.panels[2].enabled and not game.nathan.interaction_enabled,"All three independent exhibits available")
	check(game.marker.global_position.is_equal_approx(game.panels[0].global_position),"Marker points toward first unexamined panel")
	check(not game.recognize_choice.interact(game.player),"Choice can't skip discovery")
	interact(game,game.panels[2])
	check(paused and game.presenter.current.dialogue_id == game.PANEL_IDS[2],"Third exhibit opens first")
	game.presenter.close_dialogue(false)
	check(not game.panels[2].seen and not paused,"Cancelled exhibit isn't marked read")
	interact(game,game.panels[2])
	finish_dialogue(game)
	check(game.panels[2].seen and not game.panels[2].enabled and not game.panels[2].interact(game.player),"Completed exhibit is one-use")
	check(game.panels[2].prompt.text.ends_with("· lu"),"Visible text records completed reading")
	interact(game,game.panels[0])
	check(not game.panels[1].interact(game.player),"Pause guards interactions")
	finish_dialogue(game)
	check(game.marker.global_position.is_equal_approx(game.panels[1].global_position),"Marker follows remaining exhibit")
	interact(game,game.panels[1])
	finish_dialogue(game)
	check(game.step == game.Stage.CONFRONT and game.nathan.interaction_enabled and game._all_read(),"All readings unlock Nathan confrontation")
	check(not game.recognize_choice.visible,"Confrontation required before choices")
	interact(game,game.nathan)
	game.presenter.close_dialogue(false)
	check(game.step == game.Stage.CONFRONT and not game.recognize_choice.enabled,"Cancelled confrontation doesn't advance")
	interact(game,game.nathan)
	finish_dialogue(game)
	check(game.step == game.Stage.CHOOSE and game.recognize_choice.enabled and game.avoid_choice.enabled and game.recognize_choice.visible and game.avoid_choice.visible,"Both neutral options available")
	check(not progress.chapter_ten_complete(),"No checkpoint until conclusion")
	interact(game,game.avoid_choice)
	check(paused and game.presenter.current.dialogue_id == game.REFLECTION_ID,"Excuses open gentle reflection")
	finish_dialogue(game)
	check(game.step == game.Stage.CHOOSE and not paused and game.revisiting and game.recognize_choice.enabled,"Reflective retry without sanctions")
	interact(game,game.recognize_choice)
	check(game.step == game.Stage.CONCLUDE and not game.recognize_choice.visible and not game.avoid_choice.visible and game.nathan.interaction_enabled,"Recognition opens final conversation")
	check(not progress.chapter_ten_complete(),"Recognition is not a reward or automatic save")
	interact(game,game.nathan)
	game.presenter.close_dialogue(false)
	check(game.step == game.Stage.CONCLUDE and not progress.chapter_ten_complete(),"Cancelled final dialogue doesn't mark progression")
	# Invalid path forces persistence failure while remaining retryable.
	game.progress_path = "res://forbidden.json"
	interact(game,game.nathan)
	finish_dialogue(game)
	check(not game.complete and game.save_failed and game.step == game.Stage.CONCLUDE and not progress.chapter_ten_complete(),"Save failure retains retry path")
	game.progress_path = LEVELS
	interact(game,game.nathan)
	finish_dialogue(game)
	await process_frame
	await process_frame
	check(game.complete and game.step == game.Stage.COMPLETE and not game.marker.visible,"Biblical ending reached")
	check(progress.chapter_ten_complete() and progress.unlocked(11),"Completed chapter persisted and eleven unlocked")
	var transition := game.get_node_or_null("ChapterTransition")
	check(is_instance_valid(transition) and transition.next_button.visible,"Chapter achievement offers eleven")
	current_scene = null
	game.free()
	check(not paused,"Disposal releases modal pause")
	# Detached fixtures can progress but may never write or open the achievement modal.
	progress.clear()
	var fixture := Ten.instantiate()
	fixture.checkpoint_path = CHECKPOINT
	fixture.progress_path = LEVELS
	root.add_child(fixture)
	await process_frame
	interact(fixture,fixture.nathan)
	finish_dialogue(fixture)
	for panel in fixture.panels:
		interact(fixture,panel)
		finish_dialogue(fixture)
	interact(fixture,fixture.nathan)
	finish_dialogue(fixture)
	interact(fixture,fixture.recognize_choice)
	interact(fixture,fixture.nathan)
	finish_dialogue(fixture)
	check(fixture.complete and not FileAccess.file_exists(LEVELS),"Detached capture does not write")
	check(not fixture.has_node("ChapterTransition"),"Detached capture does not present achievement")
	fixture.free()
	save.clear()
	progress.clear()
	print("SPRINT23 NATHAN RESULT: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
