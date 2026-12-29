extends SceneTree
const Save := preload("res://scripts/core/save_service.gd")
const State := preload("res://scripts/core/chapter_state.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const Eleven := preload("res://scenes/world/chapter_eleven.tscn")
const CHECKPOINT := "user://test_s23_psalm_checkpoint.json"
const LEVELS := "user://test_s23_psalm_levels.json"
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
	check(not progress.unlocked(11),"Fresh profile cannot access chapter eleven")
	check(save.save_checkpoint(State.Stage.COMPLETE,range(10)), "Seed earlier checkpoint")
	check(progress.mark_two_complete() and progress.mark_three_complete() and progress.mark_four_complete() and progress.mark_five_complete() and progress.mark_six_complete() and progress.mark_seven_complete() and progress.mark_eight_complete() and progress.mark_nine_complete(), "Seed previous chapters")
	check(not progress.unlocked(11) and not progress.mark_eleven_complete(),"Chapter ten is required")
	check(progress.mark_ten_complete() and progress.unlocked(11),"Chapter ten unlocks chapter eleven")
	var game := Eleven.instantiate()
	game.checkpoint_path = CHECKPOINT
	game.progress_path = LEVELS
	root.add_child(game)
	current_scene = game
	await process_frame
	check(is_instance_valid(game.get_node_or_null("ChapterIntro")),"Chapter eleven intro exists")
	check(game.step == game.Stage.READ and game.stations.size() == 3 and game.read_stations.is_empty(),"Initial reading stage")
	check(not game.water_target.enabled and not game.plant_target.enabled and not game.final_station.interaction_enabled,"Care is an activity after the readings")
	check(not game.stations[1].interact(game.player),"Distant station inaccessible")
	check(not game.garden.watered and not game.garden.basin_surface.visible,"Tree begins with dry basin")
	# From the entrance, test real controller movement along the central path.
	Input.action_press("move_forward")
	for i in range(130): await physics_frame
	Input.action_release("move_forward")
	check(game.player.is_on_floor() and game.player.global_position.z < 1.0 and game.player.global_position.z > -1.5,"Entrance path leads physically to centre halt")
	check(game.player.interaction.nearest_target(game.player) == game.stations[1],"Movement reaches centre reading")
	check(game.stations[1].interact(game.player),"Station opens dialogue")
	check(paused and game.presenter.is_active(),"Reading pauses gameplay")
	check(not game.stations[2].interact(game.player),"No station during modal pause")
	game.presenter.close_dialogue(false)
	check(not paused and game.read_stations.is_empty(),"Closing early does not mark reading")
	# Visit out of order; reading again is allowed, but not counted again.
	interact(game,game.stations[2])
	finish_dialogue(game)
	check(game.read_stations == [&"psalm_return"],"Third station may be read first")
	interact(game,game.stations[2])
	finish_dialogue(game)
	check(game.read_stations.size() == 1 and game.step == game.Stage.READ,"No duplicated reading")
	interact(game,game.stations[0])
	finish_dialogue(game)
	check(game.read_stations.size() == 2 and not game.water_target.enabled,"Two halts do not unlock care")
	check(not progress.chapter_eleven_complete(),"Reading alone is not chapter completion")
	interact(game,game.stations[1])
	finish_dialogue(game)
	check(game.read_stations.size() == 3 and game.step == game.Stage.FETCH_WATER and game.water_target.enabled,"All narrative halts unlock distinct care task")
	check(not game.plant_target.interact(game.player),"Cannot water before collecting")
	game.player.global_position = game.water_target.global_position + Vector3(0,0.1,1)
	paused = true
	check(not game.water_target.interact(game.player),"Care unavailable during pause")
	paused = false
	interact(game,game.water_target)
	check(game.step == game.Stage.CARE and game.carrying_water and game.carried_jar.visible,"Jar visible in inventory and at character")
	check(game.water_target.taken and not game.water_target.interact(game.player),"One-use jar")
	check(game.plant_target.enabled and not game.final_station.interaction_enabled,"Plant is next task")
	interact(game,game.plant_target)
	check(game.garden.watered and game.garden.basin_surface.visible and not game.carrying_water and not game.carried_jar.visible,"Watering physically changes basin, without magical growth")
	check(game.step == game.Stage.CONCLUSION and game.final_station.interaction_enabled,"Conclusion ready")
	check(not game.plant_target.interact(game.player),"No duplicate watering")
	interact(game,game.final_station)
	game.presenter.close_dialogue(false)
	check(not game.complete and not progress.chapter_eleven_complete(),"Incomplete conclusion does not persist")
	interact(game,game.final_station)
	game.progress_path = "res://cannot_write.json"
	finish_dialogue(game)
	check(game.save_failed and not game.complete and game.final_station.interaction_enabled,"Failed save remains retryable")
	game.progress_path = LEVELS
	interact(game,game.final_station)
	finish_dialogue(game)
	await process_frame
	await process_frame
	check(game.complete and game.step == game.Stage.COMPLETE and not game.marker.visible,"Chapter ends only after narrative and care visit")
	check(progress.chapter_eleven_complete() and progress.unlocked(12),"Progress persists and unlocks chapter twelve")
	var transition := game.get_node_or_null("ChapterTransition")
	check(is_instance_valid(transition) and transition.chapter_number == 11,"Chapter eleven transition presented")
	if ResourceLoader.exists("res://scenes/world/chapter_twelve.tscn","PackedScene"):
		check(transition.next_button.visible,"Transition offers chapter twelve")
	current_scene = null
	game.free()
	check(not paused,"Disposal releases modal pause")
	# Non-current capture fixtures can be played to completion without touching saves.
	progress.clear()
	var fixture := Eleven.instantiate()
	fixture.checkpoint_path = CHECKPOINT
	fixture.progress_path = LEVELS
	root.add_child(fixture)
	await process_frame
	for station in fixture.stations:
		interact(fixture,station)
		finish_dialogue(fixture)
	interact(fixture,fixture.water_target)
	interact(fixture,fixture.plant_target)
	interact(fixture,fixture.final_station)
	finish_dialogue(fixture)
	await process_frame
	check(fixture.complete and not FileAccess.file_exists(LEVELS),"Detached capture does not write save")
	check(not fixture.has_node("ChapterTransition"),"Detached capture does not open transition")
	fixture.free()
	save.clear()
	progress.clear()
	print("SPRINT23 PSALM RESULT: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
