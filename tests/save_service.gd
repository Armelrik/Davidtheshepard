extends SceneTree

const SaveService = preload("res://scripts/core/save_service.gd")
const State = preload("res://scripts/core/chapter_state.gd")
const Chapter = preload("res://scenes/world/chapter_one.tscn")
var checks := 0
var failures := 0
var path := "user://core04_test_%d.json" % Time.get_ticks_usec()
var scene_path := "user://core04_test_%d.tscn" % Time.get_ticks_usec()

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		push_error("FAIL: " + description)

func write_raw(text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("FAIL: cannot write isolated test fixture")
		failures += 1
		return
	file.store_string(text)
	file.close()

func game_with_checkpoint() -> Node3D:
	var game := Chapter.instantiate()
	game.checkpoint_path = path
	root.add_child(game)
	current_scene = game
	# Explicit initialization in the same frame keeps anchor assertions deterministic.
	game._initialize_checkpoint()
	return game

func remove_game(game: Node3D) -> void:
	current_scene = null
	game.free()

func run() -> void:
	var service := SaveService.new(path)
	var ordinary := [0, 1, 2, 3, 4, 5, 6, 7, 8]
	var early_lost := [0, 1, 2, 3, 4, 5, 6, 7, 9]
	var complete := ordinary + [9]
	check(service.clear(), "Ensure isolated file absent")
	check(service.load_checkpoint().is_empty() and service.last_message == "Nouvelle partie.", "Missing file returns safe start and message")
	check(service.save_checkpoint(State.Stage.PASTURE, early_lost, {"master_volume": 0.6}), "Saves versioned checkpoint")
	var loaded := service.load_checkpoint()
	check(not loaded.is_empty() and loaded.stage == State.Stage.PASTURE and loaded.recruited_ids == early_lost, "Round trip stage and exact IDs")
	check(loaded.version == 1 and loaded.chapter == "chapter_one" and is_equal_approx(loaded.settings.master_volume, 0.6), "Round trip version, chapter and settings")
	check(not FileAccess.file_exists(path + ".tmp"), "Successful atomic replacement cleans temp")
	check(service.save_checkpoint(State.Stage.WATER, ordinary), "Replaces previous checkpoint")
	check(service.load_checkpoint().stage == State.Stage.WATER, "Replacement readable")
	var invalid_samples := [
		[State.Stage.PASTURE, [0]],
		[State.Stage.PASTURE, [0, 1, 2, 3, 4, 5, 6, 7, 7]],
		[State.Stage.PASTURE, [0, 1, 2, 3, 4, 5, 6, 7, 10]],
		[State.Stage.PASTURE, [0, 1, 2, 3, 4, 5, 6, 7, 8.5]],
		[State.Stage.RETURN, ordinary],
		[State.Stage.GATHER, ordinary],
		[999, ordinary],
	]
	for sample in invalid_samples:
		check(not service.save_checkpoint(sample[0], sample[1]), "Rejects invalid checkpoint %s" % str(sample))
	check(not service.save_checkpoint(State.Stage.WATER, ordinary, {"master_volume": -0.5}), "Rejects invalid settings")
	check(service.load_checkpoint().stage == State.Stage.WATER, "Invalid write leaves previous valid checkpoint untouched")
	check(not SaveService.new("res://not_allowed.json").clear(), "Refuses path outside user directory")
	write_raw("{not json")
	check(service.load_checkpoint().is_empty() and service.last_message.contains("illisible"), "Corrupted JSON returns safe start")
	write_raw("[]")
	check(service.load_checkpoint().is_empty(), "Rejects non-object JSON")
	var data := {"version": 999, "chapter": "chapter_one", "stage": 1, "recruited_ids": ordinary, "settings": {"master_volume": 1.0}}
	write_raw(JSON.stringify(data))
	check(service.load_checkpoint().is_empty(), "Unknown version rejected")
	data.version = 1
	data.chapter = "chapter_two"
	write_raw(JSON.stringify(data))
	check(service.load_checkpoint().is_empty(), "Wrong chapter rejected")
	data.chapter = "chapter_one"
	data.stage = 1.5
	write_raw(JSON.stringify(data))
	check(service.load_checkpoint().is_empty(), "Fractional stage rejected")
	data.stage = 1
	data.extra = "unrecognized"
	write_raw(JSON.stringify(data))
	check(service.load_checkpoint().is_empty(), "Unknown data not accepted")
	write_raw("a".repeat(SaveService.MAX_BYTES + 1))
	check(service.load_checkpoint().is_empty(), "Oversize input rejected")
	check(service.clear(), "Removes isolated checkpoint")

	# Standalone chapter instances used by regression fixtures must not touch the disk.
	var fixture := Chapter.instantiate()
	fixture.checkpoint_path = path
	root.add_child(fixture)
	fixture._initialize_checkpoint()
	fixture.call_flock(fixture.player.global_position)
	fixture.advance_objective()
	check(not FileAccess.file_exists(path), "Standalone test chapter never persists")
	fixture.free()

	# A real current chapter persists on objective signals, then reconstructs exact IDs.
	var game := game_with_checkpoint()
	check(game.state.stage == State.Stage.GATHER and game.checkpoint_message == "Nouvelle partie.", "Current scene starts safely without save")
	check(game.hud.direction_label.text.contains("Nouvelle partie."), "Status visible in HUD")
	for animal in game.sheep:
		if early_lost.has(animal.sheep_id):
			animal.recruit(game.player)
	check(game.advance_objective() and game.state.stage == State.Stage.PASTURE, "Live objective triggers transition")
	loaded = service.load_checkpoint()
	check(loaded.stage == State.Stage.PASTURE and loaded.recruited_ids == early_lost, "Live transition writes exact flock")
	remove_game(game)
	game = game_with_checkpoint()
	check(game.state.stage == State.Stage.PASTURE and game.recruited_count() == 9, "Resume current scene at validated stage")
	check(game.sheep[9].following and not game.sheep[8].following and not game.sheep[9].lost_marker.visible, "Preserves early rescue and unrecruited sheep identity")
	check(game.player.global_position.distance_to(game.PEN + Vector3.UP * 0.1) < 0.01, "Gather checkpoint resumes at safe pen")
	check(game.hud.direction_label.text.contains("Progression retrouvée."), "Resume visible in HUD")
	remove_game(game)

	for target_stage in [State.Stage.WATER, State.Stage.LOST, State.Stage.RETURN, State.Stage.COMPLETE]:
		var expected_ids := complete if target_stage >= State.Stage.RETURN else ordinary
		check(service.save_checkpoint(target_stage, expected_ids), "Seed checkpoint %d" % target_stage)
		game = game_with_checkpoint()
		var anchor: Vector3
		match target_stage:
			State.Stage.WATER: anchor = game.PASTURE
			State.Stage.LOST: anchor = game.WATER
			State.Stage.RETURN: anchor = game.LOST
			_: anchor = game.PEN
		check(game.state.stage == target_stage and game.player.global_position.distance_to(anchor + Vector3.UP * 0.1) < 0.01, "Restores safe anchor for stage %d" % target_stage)
		check(game.recruited_count() == expected_ids.size(), "Restores flock count for stage %d" % target_stage)
		remove_game(game)

	write_raw("corrupt")
	game = game_with_checkpoint()
	check(game.state.stage == State.Stage.GATHER and game.recruited_count() == 0 and game.hud.direction_label.text.contains("illisible"), "Corrupt save safely restarts live scene with message")
	remove_game(game)

	# Real SceneTree reload with a temporary inherited scene pinning the isolated path.
	check(service.save_checkpoint(State.Stage.RETURN, complete), "Seed checkpoint before restart")
	var file := FileAccess.open(scene_path, FileAccess.WRITE)
	file.store_string('[gd_scene load_steps=2 format=3]\n[ext_resource type="PackedScene" path="res://scenes/world/chapter_one.tscn" id="1"]\n[node name="ChapterOne" instance=ExtResource("1")]\ncheckpoint_path = "%s"\n' % path)
	file.close()
	var isolated_scene := load(scene_path) as PackedScene
	game = isolated_scene.instantiate()
	root.add_child(game)
	current_scene = game
	game._initialize_checkpoint()
	check(game.state.stage == State.Stage.RETURN, "Restart fixture loaded previous stage")
	check(game.restart_chapter(), "Restart clears save and requests real scene reload")
	await process_frame
	await process_frame
	var reloaded := current_scene
	check(is_instance_valid(reloaded) and reloaded != game and reloaded.state.stage == State.Stage.GATHER, "Reload begins a fresh chapter")
	check(not FileAccess.file_exists(path), "Restart does not restore the old checkpoint")
	if is_instance_valid(reloaded):
		remove_game(reloaded)
	service.clear()
	DirAccess.remove_absolute(scene_path)
	print("SAVE SERVICE RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
