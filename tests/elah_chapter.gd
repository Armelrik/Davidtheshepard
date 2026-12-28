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
	game.challenge.cancel()
	check(not paused and game.step == 3 and game.stone_count == 5 and not game.complete, "Cancel retry")
	interact(game,game.guide)
	finish_dialogue(game)
	for i in range(3):
		game.challenge.phase = 0.0
		game.challenge.attempt()
	check(not game.challenge.active and not game.complete and not paused, "Misses allow retry")
	interact(game,game.guide)
	finish_dialogue(game)
	game.challenge.phase = 0.5
	game.challenge.attempt()
	check(game.complete and game.goliath.defeated and not paused, "Symbolic defeat")
	check(progress.chapter_five_complete(), "Completion persisted")
	check(progress.mark_four_complete() and progress.chapter_five_complete(), "Replay preserves completion")
	current_scene = null
	game.free()
	check(progress.clear() and not progress.unlocked(5), "Reset")
	save.clear()
	print("ELAH CHAPTER: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
