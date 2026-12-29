extends SceneTree
const Save := preload("res://scripts/core/save_service.gd")
const State := preload("res://scripts/core/chapter_state.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const Twelve := preload("res://scenes/world/chapter_twelve.tscn")
const Target := preload("res://scripts/world/solomon_material_target.gd")
const Interaction := preload("res://scripts/player/interaction.gd")
const CHECKPOINT := "user://test_s23_solomon_checkpoint.json"
const LEVELS := "user://test_s23_solomon_levels.json"
const MOVEMENT := ["move_left","move_right","move_forward","move_back"]
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func interact(game: Node3D,target: Node3D) -> void:
	game.player.global_position = target.global_position + Vector3(0,0.1,1.8)
	check(game.player.interaction.nearest_target(game.player) == target,"Router directs intended target: %s" % target.name)
	check(target.interact(game.player),"Interaction accepted: %s" % target.name)

func finish_dialogue(game: Node3D) -> void:
	for i in range(12):
		if not game.presenter.is_active(): break
		game.presenter.advance()

func walk_to(game: Node3D,target: Node3D) -> bool:
	for frame in range(360):
		var difference: Vector3 = target.global_position-game.player.global_position
		if Vector2(difference.x,difference.z).length() < 2.45:
			break
		_set_action("move_left",difference.x < -0.75)
		_set_action("move_right",difference.x > 0.75)
		_set_action("move_forward",difference.z < -0.75)
		_set_action("move_back",difference.z > 0.75)
		await physics_frame
	for action in MOVEMENT:
		Input.action_release(action)
	return game.player.global_position.distance_to(target.global_position) <= Interaction.TARGET_RADIUS

func _set_action(action: String,on: bool) -> void:
	if on: Input.action_press(action)
	else: Input.action_release(action)

func conserved(game: Node3D) -> bool:
	for i in range(3):
		var at_source: int = int(game.material_targets[i].sample.visible)
		var carried: int = int(game.carry_kind == i)
		var deposited: int = int(game.delivered[i])
		if at_source+carried+deposited != 1 or game.delivered_visuals[i].visible != game.delivered[i]:
			return false
	return true

func run() -> void:
	var save := Save.new(CHECKPOINT)
	var progress := Progress.new(CHECKPOINT,LEVELS)
	save.clear()
	progress.clear()
	check(not progress.unlocked(12) and not progress.mark_twelve_complete(),"Fresh profile cannot skip to the last chapter")
	check(save.save_checkpoint(State.Stage.COMPLETE,range(10)), "Seed earlier checkpoint")
	check(progress.mark_two_complete() and progress.mark_three_complete() and progress.mark_four_complete() and progress.mark_five_complete() and progress.mark_six_complete() and progress.mark_seven_complete() and progress.mark_eight_complete() and progress.mark_nine_complete() and progress.mark_ten_complete(),"Seed chapters to ten")
	check(not progress.unlocked(12) and not progress.mark_twelve_complete(),"Chapter eleven required")
	check(progress.mark_eleven_complete() and progress.unlocked(12),"Eleven unlocks transmission")
	var game := Twelve.instantiate()
	game.checkpoint_path = CHECKPOINT
	game.progress_path = LEVELS
	root.add_child(game)
	current_scene = game
	await process_frame
	check(game.solomon.interaction_enabled and game.step == game.Stage.MEET,"Meet Solomon first")
	check(not game.depot.enabled and not game.plan_target.enabled and not game.material_targets[0].enabled,"No preparation before meeting")
	check(conserved(game) and game.carry_kind == -1,"Exactly one of each sample initially")
	check(await walk_to(game,game.solomon),"Physical walk from entrance to Solomon")
	check(game.player.interaction.nearest_target(game.player) == game.solomon and game.solomon.interact(game.player),"Initial conversation through proximity router")
	game.presenter.close_dialogue(false)
	check(not paused and game.step == game.Stage.MEET,"Cancel meeting preserves phase")
	interact(game,game.solomon)
	finish_dialogue(game)
	check(game.step == game.Stage.MATERIALS and game.material_targets[0].enabled and game.material_targets[1].enabled and game.material_targets[2].enabled,"Any of three materials may be collected")
	check(not game.depot.enabled and not game.plan_target.enabled,"No deposits or plan before materials")
	check(not game.material_targets[2].interact(game.player),"Remote pick-up rejected")
	game.player.global_position = game.material_targets[0].global_position+Vector3(0,0.1,1.8)
	game.pause_menu.request_pause()
	check(paused and not game.material_targets[0].interact(game.player),"Paused pickup rejected")
	game.pause_menu.resume()
	interact(game,game.material_targets[0])
	check(game.carry_kind == 0 and not game.material_targets[0].sample.visible and game.carry_visuals[0].visible and conserved(game),"Physical sample moves to carry position")
	check(not game.material_targets[1].enabled and not game.material_targets[2].enabled,"Only one sample may be transported")
	check(not game.plan_target.enabled and game.depot.enabled,"Deliver, not collect plan yet")
	check(await walk_to(game,game.depot),"Physical walk carrying stone to depot")
	check(game.player.interaction.nearest_target(game.player) == game.depot and game.depot.interact(game.player),"Deposit through proximity")
	check(game.delivered == [true,false,false] and game.carry_kind == -1 and conserved(game),"Visible stone deposited")
	check(not game.depot.enabled and not game.plan_target.enabled and not game.material_targets[0].enabled,"No empty deposit or duplicate stone")
	interact(game,game.material_targets[2])
	interact(game,game.depot)
	check(game.delivered == [true,false,true] and conserved(game),"Bronze may precede cedar")
	check(not game.plan_target.enabled and not game.solomon.interaction_enabled,"All materials required")
	interact(game,game.material_targets[1])
	interact(game,game.depot)
	check(game.delivered == [true,true,true] and game.step == game.Stage.TAKE_PLAN and conserved(game),"All samples displayed")
	check(game.plan_target.enabled and not game.depot.enabled and not game.solomon.interaction_enabled,"Plan can now be collected")
	check(not progress.chapter_twelve_complete(),"Materials alone never complete chapter")
	interact(game,game.plan_target)
	check(game.step == game.Stage.HANDOVER and game.carry_kind == Target.PLAN and game.carry_visuals[Target.PLAN].visible and not game.plan_target.sample.visible,"Rolled plan moves into player's possession")
	check(game.solomon.interaction_enabled and not game.plan_target.enabled and not game.received_plan.visible,"Solomon receives plan only after dialogue")
	interact(game,game.solomon)
	game.presenter.close_dialogue(false)
	check(not paused and not game.complete and not progress.chapter_twelve_complete() and game.carry_kind == Target.PLAN,"Cancel handover retains plan")
	game.progress_path = "invalid"
	interact(game,game.solomon)
	finish_dialogue(game)
	check(game.step == game.Stage.HANDOVER and game.solomon.interaction_enabled and game.save_failed and not game.complete and not progress.chapter_twelve_complete(),"Save failure retains retry path")
	game.progress_path = LEVELS
	interact(game,game.solomon)
	finish_dialogue(game)
	await process_frame
	await process_frame
	check(game.complete and game.step == game.Stage.COMPLETE and not game.marker.visible and game.carry_kind == -1,"Chapter ends only after handover")
	check(game.received_plan.visible and not game.carry_visuals[Target.PLAN].visible,"Plan transferred to Solomon")
	check(progress.chapter_twelve_complete(),"Final chapter completion persisted")
	var transition := game.get_node_or_null("ChapterTransition")
	check(is_instance_valid(transition) and not transition.next_button.visible,"Final achievement has no next chapter")
	current_scene = null
	game.free()
	check(not paused,"Disposal releases modal pause")
	# The same full scenario in a detached preview must never write progression.
	progress.clear()
	var fixture := Twelve.instantiate()
	fixture.checkpoint_path = CHECKPOINT
	fixture.progress_path = LEVELS
	root.add_child(fixture)
	await process_frame
	interact(fixture,fixture.solomon)
	finish_dialogue(fixture)
	for item in fixture.material_targets:
		interact(fixture,item)
		interact(fixture,fixture.depot)
	interact(fixture,fixture.plan_target)
	interact(fixture,fixture.solomon)
	finish_dialogue(fixture)
	await process_frame
	check(fixture.complete and fixture.received_plan.visible and not FileAccess.file_exists(LEVELS),"Detached capture never writes save")
	check(not fixture.has_node("ChapterTransition"),"Detached capture does not open transition")
	fixture.free()
	save.clear()
	progress.clear()
	print("SPRINT23 SOLOMON RESULT: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
