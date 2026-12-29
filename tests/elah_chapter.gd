extends SceneTree
const Save := preload("res://scripts/core/save_service.gd")
const State := preload("res://scripts/core/chapter_state.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const Five := preload("res://scenes/world/chapter_five.tscn")
const Menu := preload("res://scenes/ui/main_menu.tscn")
const CHECKPOINT := "user://test_s10_checkpoint.json"
const LEVELS := "user://test_s10_levels.json"
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
func interact(game: Node3D, target: Node3D) -> void:
	game.player.global_position = target.global_position + Vector3(0,0.1,1)
	check(game.player.interaction.nearest_target(game.player) == target, "Router target")
	check(target.interact(game.player), "Interaction")
func finish_dialogue(game: Node3D) -> void:
	for i in range(10):
		if not game.presenter.is_active(): break
		game.presenter.advance()

func wait_throw(game: Node3D) -> void:
	for frame in range(300):
		if not game.challenge.playing_throw:
			return
		await process_frame
	check(false, "Cinematic must finish within five simulated seconds")

func run() -> void:
	var save := Save.new(CHECKPOINT)
	var progress := Progress.new(CHECKPOINT, LEVELS)
	save.clear()
	progress.clear()
	check(not progress.unlocked(5) and not progress.mark_five_complete(), "Chapter five blocked")
	check(save.save_checkpoint(State.Stage.COMPLETE, range(10)), "Fixture checkpoint")
	var file := FileAccess.open(LEVELS, FileAccess.WRITE)
	file.store_string('{"version":2,"chapter_two_complete":true,"chapter_three_complete":true,"chapter_four_complete":true}')
	file.close()
	check(progress.unlocked(5) and not progress.chapter_five_complete(), "Version 2 legacy unlock")
	var menu := Menu.instantiate()
	menu.checkpoint_path = CHECKPOINT
	menu.progress_path = LEVELS
	menu.navigate_on_selection = false
	root.add_child(menu)
	check(not menu.level_five_button.disabled, "Fifth chapter selectable")
	menu.free()
	var game := Five.instantiate()
	game.checkpoint_path = CHECKPOINT
	game.progress_path = LEVELS
	root.add_child(game)
	current_scene = game
	await process_frame
	check(not game.stones[0].enabled and not game.guide.interaction_enabled, "Initial gates")
	interact(game,game.brother)
	game.presenter.close_dialogue(false)
	check(game.step == 0, "Cancel brother dialogue")
	interact(game,game.brother)
	finish_dialogue(game)
	interact(game,game.king)
	finish_dialogue(game)
	check(game.step == 2, "Stone search unlocked")
	for stone in game.stones:
		interact(game,stone)
		check(stone.taken and not stone.interact(game.player), "Unique stone")
	check(game.stone_count == 5 and game.step == 3, "Five stones enable duel")
	interact(game,game.guide)
	finish_dialogue(game)
	check(game.challenge.active and paused, "Challenge pauses movement")
	check(game.duel._shot_camera.current and not game.camera.current, "Duel frames both characters with an independent camera")
	check(not game.guide.visible and not game.objective.get_parent().visible and not game.pause_menu.visible, "Duel hides guide and exploration HUD")
	check(is_instance_valid(game.duel._skeleton) or is_instance_valid(game.duel._fallback_arm), "A poseable arm is available for the gesture")
	game.challenge.cancel()
	check(not paused and game.step == 3 and game.stone_count == 5 and not game.complete, "Cancel retry")
	check(game.camera.current and not game.duel._shot_camera.current, "Cancel restores exploration camera")
	check(game.guide.visible and game.objective.get_parent().visible and game.pause_menu.visible, "Cancel restores guide and HUD")
	interact(game,game.guide)
	finish_dialogue(game)
	for i in range(3):
		game.challenge.phase = 0.0
		check(game.challenge.attempt(), "Miss accepted")
		check(game.challenge.playing_throw and game.duel.playing and paused, "Cinematic owns lock")
		check(not game.challenge.attempt(), "No double throw during cinematic")
		await wait_throw(game)
		check(not game.goliath.defeated and not game.complete, "Miss does not defeat Goliath")
	check(not game.challenge.active and not game.complete and not paused, "Misses allow retry")
	check(game.camera.current and game.stone_count == 5, "Three misses restore camera and preserve collected stones")
	interact(game,game.guide)
	finish_dialogue(game)
	game.challenge.phase = 0.5
	check(game.challenge.attempt(), "Good strength accepted")
	check(game.challenge.playing_throw and game.duel.playing and not game.complete and not game.goliath.defeated, "Victory waits for authored animation")
	check(not progress.chapter_five_complete(), "Save not advanced at throw selection")
	var observed_flight := false
	var observed_fall := false
	var observed_hold := false
	var hold_unsaved := true
	for frame in range(300):
		if not game.challenge.playing_throw: break
		await process_frame
		observed_flight = observed_flight or game.duel.visible_flight
		observed_fall = observed_fall or (absf(game.goliath.get_node("Warrior").rotation.z) > 0.1 and not game.goliath.defeated)
		if game.duel.victory_hold:
			observed_hold = true
			hold_unsaved = hold_unsaved and not progress.chapter_five_complete() and not game.complete and paused
	check(observed_flight and observed_fall, "3D stone flight and intermediate fall displayed")
	check(observed_hold and hold_unsaved, "Victory tableau precedes save and retains input lock")
	check(game.camera.current and is_equal_approx(game.duel._shot_camera.fov, game.duel.WIDE_FOV), "Exploration camera and duel framing are restored")
	check(game.complete and game.goliath.defeated, "Symbolic defeat")
	check(progress.chapter_five_complete(), "Completion persisted")
	check(progress.mark_four_complete() and progress.chapter_five_complete(), "Replay preserves completion")
	await process_frame
	await process_frame
	var card := game.get_node_or_null("ChapterTransition")
	check(is_instance_valid(card) and paused, "Final achievement appears after fall and save")
	if is_instance_valid(card):
		check(card.can_continue and card.next_button.visible and card.next_scene_path.ends_with("chapter_six.tscn"), "Chapter five offers Jonathan after victory")
	current_scene = null
	game.free()
	check(not paused, "Final card releases pause on disposal")
	check(progress.clear() and not progress.unlocked(5), "Reset")
	save.clear()
	print("ELAH CHAPTER: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
