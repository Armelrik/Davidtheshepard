extends SceneTree
const Save := preload("res://scripts/core/save_service.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const State := preload("res://scripts/core/chapter_state.gd")
const Menu := preload("res://scenes/ui/main_menu.tscn")
const Two := preload("res://scenes/world/chapter_two.tscn")
const Three := preload("res://scenes/world/chapter_three.tscn")
var checks := 0
var failures := 0
var save_path := "user://test_levels_checkpoint.json"
var levels_path := "user://test_levels_progress.json"

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func interact(game: Node3D, index: int, finish := true) -> void:
	var target: Node3D = game.targets[index]
	game.player.global_position = target.global_position + Vector3(0,0.1,1)
	check(game.player.interaction.nearest_target(game.player) == target, "Router target %d" % index)
	check(target.interact(game.player), "Interaction %d" % index)
	if game.presenter.is_active():
		if finish:
			while game.presenter.is_active():
				game.presenter.advance()
		else:
			game.presenter.close_dialogue(false)

func run() -> void:
	var save := Save.new(save_path)
	var progress := Progress.new(save_path,levels_path)
	save.clear()
	progress.clear()
	check(progress.unlocked(1) and not progress.unlocked(2), "New game lock")
	check(not progress.mark_two_complete(), "Cannot skip chapter one")
	check(save.save_checkpoint(State.Stage.COMPLETE, range(10)), "Fixture save")
	check(progress.unlocked(2) and not progress.unlocked(3), "Chapter two unlocked")
	var menu := Menu.instantiate()
	menu.checkpoint_path = save_path
	menu.progress_path = levels_path
	menu.navigate_on_selection = false
	root.add_child(menu)
	check(not menu.level_two_button.disabled and menu.level_three_button.disabled, "Menu gating")
	menu.request_new_game()
	menu.cancel_new()
	check(progress.unlocked(2), "Cancel preserves progress")
	menu.free()
	var two := Two.instantiate()
	two.checkpoint_path = save_path
	two.progress_path = levels_path
	root.add_child(two)
	current_scene = two
	await process_frame
	check(not two.targets[2].interaction_enabled, "Samuel locked initially")
	interact(two,0,false)
	check(two.step == 0, "Cancel doesn't progress")
	interact(two,0)
	interact(two,1)
	interact(two,2)
	check(two.complete and progress.unlocked(3), "Complete chapter two unlocks three")
	await process_frame
	await process_frame
	var card_two := two.get_node_or_null("ChapterTransition")
	check(is_instance_valid(card_two) and paused, "Chapter two opens completion modal")
	if is_instance_valid(card_two):
		check(card_two.can_continue and card_two.next_scene_path.ends_with("chapter_three.tscn"), "Chapter two offers next chapter")
	current_scene = null
	two.free()
	check(not paused, "Removing completion card releases pause")
	var three := Three.instantiate()
	three.checkpoint_path = save_path
	three.progress_path = levels_path
	root.add_child(three)
	current_scene = three
	await process_frame
	check(not three.pickup.enabled, "Pickup initially disabled")
	interact(three,0)
	interact(three,1)
	check(three.carrying and three.bag.visible and three.pickup.taken and not three.pickup.interact(three.player), "Carry once")
	interact(three,2)
	check(three.complete and not three.carrying and not three.bag.visible, "Delivery")
	check(progress.unlocked(3) and progress.unlocked(4), "Save preserved and chapter four unlocked")
	await process_frame
	await process_frame
	var card_three := three.get_node_or_null("ChapterTransition")
	check(is_instance_valid(card_three) and paused, "Chapter three opens completion modal")
	if is_instance_valid(card_three):
		check(card_three.can_continue and card_three.next_scene_path.ends_with("chapter_four.tscn"), "Chapter three offers next chapter")
	current_scene = null
	three.free()
	check(not paused, "Chapter three disposal releases pause")
	menu = Menu.instantiate()
	menu.checkpoint_path = save_path
	menu.progress_path = levels_path
	menu.navigate_on_selection = false
	root.add_child(menu)
	check(not menu.level_three_button.disabled, "Third level selectable")
	menu.request_new_game()
	check(menu.confirm_new(), "Confirm reset")
	check(not progress.unlocked(2) and not FileAccess.file_exists(levels_path), "Progress reset")
	menu.free()
	save.clear()
	progress.clear()
	print("STORY LEVELS: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
