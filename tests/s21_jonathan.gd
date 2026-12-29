extends SceneTree
const Save := preload("res://scripts/core/save_service.gd")
const State := preload("res://scripts/core/chapter_state.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const Six := preload("res://scenes/world/chapter_six.tscn")
const CHECKPOINT := "user://test_s21_jonathan_checkpoint.json"
const LEVELS := "user://test_s21_jonathan_levels.json"
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + message)

func near(game: Node3D, target: Node3D) -> void:
	game.player.global_position = target.global_position + Vector3(0,0.1,1.3)

func interact(game: Node3D, target: Node3D) -> void:
	near(game,target)
	check(game.player.interaction.nearest_target(game.player) == target, "Existing interaction router selects objective")
	check(target.interact(game.player), "Objective accepts player")

func finish_dialogue(game: Node3D) -> void:
	for i in range(10):
		if not game.presenter.is_active(): break
		game.presenter.advance()

func run() -> void:
	var save := Save.new(CHECKPOINT)
	var progress := Progress.new(CHECKPOINT, LEVELS)
	save.clear()
	progress.clear()
	check(not progress.unlocked(6) and not progress.mark_six_complete(), "Chapter six locked from fresh game")
	check(save.save_checkpoint(State.Stage.COMPLETE, range(10)), "Fixture checkpoint")
	check(progress.mark_two_complete() and progress.mark_three_complete() and progress.mark_four_complete() and progress.mark_five_complete(), "Previous levels legitimately completed")
	check(progress.unlocked(6) and not progress.unlocked(7), "Six available, seven locked")
	var game := Six.instantiate()
	game.checkpoint_path = CHECKPOINT
	game.progress_path = LEVELS
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	check(game.jonathan.interaction_enabled and not game.supply.enabled and not game.delivery.enabled and not game.worker.interaction_enabled, "Initial objective gating")
	check(game.jonathan.dialogue_resource.biblical_reference.contains("inventée"), "Fiction explicitly labeled")
	near(game,game.supply)
	check(not game.supply.interact(game.player), "Cannot collect early")
	near(game,game.worker)
	check(not game.worker.interact(game.player), "Cannot bypass cooperative steps")
	interact(game,game.jonathan)
	game.presenter.close_dialogue(false)
	check(game.step == 0 and not game.jonathan.delivery_started and not paused, "Cancel initial dialogue allows retry")
	interact(game,game.jonathan)
	finish_dialogue(game)
	check(game.step == 1 and game.supply.enabled and not game.jonathan.interaction_enabled, "Meeting unlocks provisions")
	near(game,game.delivery)
	check(not game.delivery.interact(game.player), "Cannot deposit without provisions")
	interact(game,game.supply)
	check(game.step == 2 and game.inventory.has_item(&"provisions") and game.carried_bundle.visible, "One visible basket in inventory")
	check(game.jonathan.delivery_started and not game.companion_arrived, "Jonathan begins independent delivery")
	check(not game.supply.interact(game.player), "Cannot duplicate basket")
	var start_position: Vector3 = game.jonathan.global_position
	for i in range(8): await physics_frame
	check(game.jonathan.global_position.distance_to(start_position) > 0.1, "Companion moves in real physics steps")
	paused = true
	var paused_position: Vector3 = game.jonathan.global_position
	for i in range(4): await process_frame
	check(game.jonathan.global_position.is_equal_approx(paused_position), "Companion freezes while paused")
	paused = false
	interact(game,game.delivery)
	check(game.step == 3 and not game.inventory.has_item(&"provisions") and not game.carried_bundle.visible and game.delivery.david_bundle.visible, "Player basket delivered")
	check(not game.delivery.interact(game.player), "Cannot deposit twice")
	check(not game.worker.interaction_enabled and not game.companion_arrived, "Player cannot complete single-handedly")
	check(not progress.chapter_six_complete(), "No premature save")
	var saw_carry := false
	for i in range(500):
		if game.companion_arrived: break
		await physics_frame
		saw_carry = saw_carry or game.jonathan.carrying_bundle
	check(saw_carry and game.companion_arrived, "Jonathan actually collects and delivers second basket")
	check(game.delivery.jonathan_bundle.visible and not game.companion_supply.visible and game.worker.interaction_enabled, "Shared table has both visible contributions")
	check(game.objective.text.contains("2/2"), "HUD confirms both deliveries")
	check(not progress.unlocked(7), "Next chapter remains blocked until final reflection")
	interact(game,game.worker)
	game.presenter.close_dialogue(false)
	check(game.step == 3 and game.delivery.deposited and game.companion_arrived, "Cancelling gratitude dialogue retains both baskets")
	interact(game,game.worker)
	finish_dialogue(game)
	check(game.step == 4 and game.jonathan.interaction_enabled and not game.worker.interaction_enabled, "Final conversation unlocked")
	interact(game,game.jonathan)
	game.presenter.close_dialogue(false)
	check(game.step == 4 and not progress.chapter_six_complete(), "Closing final conversation early never saves")
	interact(game,game.jonathan)
	finish_dialogue(game)
	check(game.complete and not game.marker.visible and not game.jonathan.interaction_enabled, "Mission complete, objectives disabled")
	check(progress.chapter_six_complete() and progress.unlocked(7), "Verified completion unlocks chapter seven")
	await process_frame
	await process_frame
	var card := game.get_node_or_null("ChapterTransition")
	check(is_instance_valid(card) and paused, "Completion transition after final dialogue")
	if is_instance_valid(card):
		check(card.can_continue and card.next_scene_path.ends_with("chapter_seven.tscn"), "Chapter seven transition")
	current_scene = null
	game.free()
	check(not paused, "Completion modal releases pause on disposal")
	# Verify the other delivery order and a non-current capture/test fixture:
	# even after playing the full chapter, it must never touch a real save.
	check(progress.clear() and not progress.chapter_six_complete(), "Reset progression")
	var preview := Six.instantiate()
	preview.checkpoint_path = CHECKPOINT
	preview.progress_path = LEVELS
	root.add_child(preview)
	await process_frame
	interact(preview,preview.jonathan)
	finish_dialogue(preview)
	interact(preview,preview.supply)
	for i in range(500):
		if preview.companion_arrived: break
		await physics_frame
	check(preview.companion_arrived and preview.step == 2 and not preview.worker.interaction_enabled, "Jonathan can arrive first without skipping David's task")
	interact(preview,preview.delivery)
	check(preview.worker.interaction_enabled and preview.step == 3, "Second order also unlocks gratitude dialogue")
	interact(preview,preview.worker)
	finish_dialogue(preview)
	interact(preview,preview.jonathan)
	finish_dialogue(preview)
	check(preview.complete and not progress.chapter_six_complete() and not FileAccess.file_exists(LEVELS), "Non-current complete fixture never saves")
	preview.free()
	save.clear()
	progress.clear()
	print("SPRINT21 JONATHAN RESULT: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
