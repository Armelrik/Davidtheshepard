extends SceneTree

const State = preload("res://scripts/core/chapter_state.gd")
const Chapter = preload("res://scenes/world/chapter_one.tscn")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		push_error("FAIL: " + description)

func run() -> void:
	var model = State.new()
	check(not model.evaluate(8, 8, true), "Eight sheep cannot pass gather")
	check(model.evaluate(9, 9, true) and model.stage == State.Stage.PASTURE, "Nine sheep unlock pasture")
	check(not model.evaluate(9, 8, true), "Pasture rejects incomplete flock")
	check(not model.evaluate(9, 9, false), "Pasture rejects player outside zone")
	check(model.evaluate(9, 9, true) and model.stage == State.Stage.WATER, "Pasture -> water")
	check(model.evaluate(9, 9, true) and model.stage == State.Stage.LOST, "Water -> lost")
	check(not model.evaluate(9, 9, true), "Lost requires ten recruits")
	check(model.evaluate(10, 10, true) and model.stage == State.Stage.RETURN, "Lost -> return")
	check(not model.evaluate(10, 9, true), "Return rejects missing sheep")
	check(model.evaluate(10, 10, true) and model.stage == State.Stage.COMPLETE, "Return -> complete")
	check(not model.evaluate(10, 10, true), "Completion idempotent")
	var game = Chapter.instantiate()
	root.add_child(game)
	await process_frame
	for i in range(10):
		await physics_frame
	check(game.sheep.size() == 10, "World contains ten sheep")
	check(game.recruited_count() == 0, "Flock starts uncalled")
	check(InputMap.has_action("call_flock") and InputMap.has_action("move_forward"), "Controls installed")
	check(game.player.global_position.y > -0.5, "Player stays above ground")
	var initial: Vector3 = game.player.global_position
	Input.action_press("move_forward")
	for i in range(25):
		await physics_frame
	Input.action_release("move_forward")
	check(game.player.global_position.z < initial.z - 0.3, "Actual input moves player north")
	# Reset positions only for deterministic stage integration; does not simulate full traversal.
	game.player.global_position = game.PEN + Vector3(0,0.1,0)
	game.call_flock(game.player.global_position)
	check(game.recruited_count() == 9, "Local call recruits nine, not distant sheep")
	check(game.advance_objective() and game.state.stage == State.Stage.PASTURE, "Gather transitions in live scene")
	for goal in [game.PASTURE, game.WATER]:
		game.player.global_position = goal + Vector3(0,0.1,0)
		for j in range(9):
			game.sheep[j].global_position = goal + Vector3(j * 0.4,0.1,0)
		check(game.advance_objective(), "Live objective at " + str(goal))
	game.player.global_position = game.LOST + Vector3(0,0.1,0)
	game.call_flock(game.player.global_position)
	check(game.recruited_count() == 10 and game.advance_objective(), "Lost sheep recruited in live scene")
	game.player.global_position = game.PEN + Vector3(0,0.1,0)
	for j in range(10):
		game.sheep[j].global_position = game.PEN + Vector3(j * 0.4,0.1,0)
	check(game.advance_objective() and game.state.stage == State.Stage.COMPLETE, "Live chapter completes")
	game.refresh_hud()
	check(game.hud.ending.visible, "Completion panel is visible")
	game.queue_free()
	await process_frame
	print("RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
