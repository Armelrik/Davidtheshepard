extends SceneTree
# Automated traversal using real player inputs and flock physics, no teleportation.
const Chapter = preload("res://scenes/world/chapter_one.tscn")
const State = preload("res://scripts/core/chapter_state.gd")
var game: Node3D
var failures := 0
const ACTIONS := ["move_left", "move_right", "move_forward", "move_back"]

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame

func release_movement() -> void:
	for action in ACTIONS:
		Input.action_release(action)

func walk(goal: Vector3) -> bool:
	for i in range(1300):
		var difference: Vector3 = goal - game.player.global_position
		difference.y = 0.0
		release_movement()
		if difference.length() <= 2.0:
			return true
		if absf(difference.x) > 0.8:
			Input.action_press("move_right" if difference.x > 0 else "move_left")
		if absf(difference.z) > 0.8:
			Input.action_press("move_back" if difference.z > 0 else "move_forward")
		await physics_frame
	release_movement()
	return false

func call_nearby() -> void:
	# Emit the same signal as the keyboard control to avoid artificial just-pressed frame timing.
	game.player.flock_called.emit(game.player.global_position)
	await frames(3)

func verify_stage(expected: int, name: String) -> void:
	for i in range(240):
		if game.state.stage == expected:
			print("PASS: ", name)
			return
		await physics_frame
	failures += 1
	push_error("FAIL: %s stage %d expected %d" % [name, game.state.stage, expected])

func arrive(goal: Vector3, expected: int, name: String) -> void:
	if not await walk(goal):
		failures += 1
		push_error("FAIL: could not reach " + name)
	await verify_stage(expected, name)

func run() -> void:
	game = Chapter.instantiate()
	root.add_child(game)
	await frames(8)
	await call_nearby()
	await verify_stage(State.Stage.PASTURE, "Initial flock")
	await arrive(game.PASTURE, State.Stage.WATER, "Pasture with flock")
	await arrive(game.WATER, State.Stage.LOST, "Water with flock")
	if not await walk(game.LOST):
		failures += 1
		push_error("FAIL: could not reach lost sheep")
	await call_nearby()
	await verify_stage(State.Stage.RETURN, "Find tenth sheep")
	await arrive(game.PEN, State.Stage.COMPLETE, "Return with ten sheep")
	release_movement()
	game.queue_free()
	await process_frame
	print("PLAYTHROUGH RESULT: %d failures" % failures)
	quit(0 if failures == 0 else 1)
