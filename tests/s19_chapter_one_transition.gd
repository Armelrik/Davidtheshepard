extends SceneTree
const Chapter := preload("res://scenes/world/chapter_one.tscn")
const Save := preload("res://scripts/core/save_service.gd")
const State := preload("res://scripts/core/chapter_state.gd")
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + message)

func run() -> void:
	var checkpoint := "user://s19_chapter_one_%d.json" % Time.get_ticks_usec()
	var save := Save.new(checkpoint)
	check(save.save_checkpoint(State.Stage.RETURN, range(10)), "Isolated return checkpoint")
	var game := Chapter.instantiate()
	game.checkpoint_path = checkpoint
	root.add_child(game)
	current_scene = game
	game._initialize_checkpoint()
	check(game.state.stage == State.Stage.RETURN and game.recruited_count() == 10, "Restored flock")
	check(game.state.evaluate(10, 10, true), "Complete return objective")
	check(save.load_checkpoint().stage == State.Stage.COMPLETE, "Completion saved before presentation")
	await process_frame
	await process_frame
	var card := game.get_node_or_null("ChapterTransition")
	check(is_instance_valid(card) and paused, "Chapter one transition opens")
	if is_instance_valid(card):
		check(card.can_continue and card.next_scene_path.ends_with("chapter_two.tscn"), "Correct next chapter")
	current_scene = null
	game.free()
	check(not paused, "Scene cleanup releases pause")
	game = Chapter.instantiate()
	game.checkpoint_path = checkpoint
	root.add_child(game)
	current_scene = game
	game._initialize_checkpoint()
	await process_frame
	await process_frame
	check(game.state.stage == State.Stage.COMPLETE and not game.has_node("ChapterTransition"), "Restore completed save does not replay achievement")
	current_scene = null
	game.free()
	check(save.clear(), "Clear isolated fixture")
	print("S19 CHAPTER ONE TRANSITION: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
