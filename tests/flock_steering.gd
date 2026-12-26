extends SceneTree
# Regression for AI-02 with actual flock physics and player inputs.
# A delayed sheep is simulated by temporarily pausing its physics, never teleporting.
const Chapter := preload("res://scenes/world/chapter_one.tscn")
const Steering := preload("res://scripts/animals/flock_controller.gd")

var checks := 0
var failures := 0
var game: Node3D
var minimum_spacing := INF
var maximum_speed := 0.0
const ACTIONS := ["move_left", "move_right", "move_forward", "move_back"]

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		push_error("FAIL: " + description)

func separation_minimum() -> float:
	var result := INF
	var flock: Array = game.sheep
	for i in range(flock.size()):
		for j in range(i + 1, flock.size()):
			if flock[i].following and flock[j].following:
				var difference: Vector3 = flock[i].global_position - flock[j].global_position
				result = minf(result, Steering.planar(difference).length())
	return result

func formation_error(animal: CharacterBody3D) -> float:
	var target: Vector3 = game.player.global_position + Steering.formation_offset(animal.sheep_id)
	return Steering.planar(target - animal.global_position).length()

func max_formation_error() -> float:
	var result := 0.0
	for animal in game.sheep:
		if animal.following:
			result = maxf(result, formation_error(animal))
	return result

func frames(count: int, track_spacing := false) -> void:
	for i in range(count):
		await physics_frame
		if track_spacing:
			minimum_spacing = minf(minimum_spacing, separation_minimum())
		for animal in game.sheep:
			maximum_speed = maxf(maximum_speed, Steering.planar(animal.velocity).length())

func walk(action: String, count: int, track_spacing := true) -> void:
	for existing in ACTIONS:
		Input.action_release(existing)
	Input.action_press(action)
	await frames(count, track_spacing)
	Input.action_release(action)

func run() -> void:
	var disjoint_slots := true
	for i in range(10):
		for j in range(i + 1, 10):
			disjoint_slots = disjoint_slots and Steering.formation_offset(i).distance_to(Steering.formation_offset(j)) > Steering.SAFE_DISTANCE
	check(disjoint_slots, "Ten stable slots have sufficient theoretical spacing")
	var push_a := Steering.separation(Vector3.ZERO, 1, 2)
	var push_b := Steering.separation(Vector3.ZERO, 2, 1)
	check(push_a.length() > 0.0 and (push_a + push_b).length() < 0.001, "Coincident IDs receive opposite finite pushes")
	check(Steering.separation(Vector3(5, 0, 0), 0, 1) == Vector3.ZERO, "Distant sheep do not repel")
	game = Chapter.instantiate()
	root.add_child(game)
	await frames(8)
	game.player.flock_called.emit(game.player.global_position)
	await frames(180, true)
	check(game.recruited_count() == 9 and not game.sheep[9].following, "Local call preserves nine recruits and the unrecruited lost sheep")
	var initial_error := max_formation_error()
	check(initial_error < 0.5, "Gathered flock settles in stable slots (error %.3f m)" % initial_error)
	await walk("move_forward", 150)
	await walk("move_right", 110)
	await walk("move_back", 90)
	await frames(180, true)
	check(minimum_spacing >= 1.30, "Normal gather and turns keep centre spacing >= 1.30 m (min %.3f m)" % minimum_spacing)
	var regroup_error := max_formation_error()
	check(regroup_error < 0.5, "Flock regroups after stopping and turning (error %.3f m)" % regroup_error)
	var delayed: CharacterBody3D = game.sheep[0]
	delayed.set_physics_process(false)
	await walk("move_forward", 110, false)
	var lag := formation_error(delayed)
	check(lag > Steering.CATCH_UP_DISTANCE, "Artificial delay creates a real gap (%.3f m)" % lag)
	delayed.set_physics_process(true)
	await walk("move_forward", 90, false)
	var reduced_lag := formation_error(delayed)
	check(reduced_lag < lag - 1.0, "Delayed sheep catches up to moving shepherd (gap %.3f -> %.3f m)" % [lag, reduced_lag])
	await frames(180, true)
	check(max_formation_error() < 0.5, "All nine followers settle again, without a teleport")
	check(maximum_speed <= Steering.CATCH_UP_SPEED + 0.01, "Planar speed remains capped (max %.3f m/s)" % maximum_speed)
	var ids := {}
	for animal in game.sheep:
		ids[animal.sheep_id] = true
	var exact: bool = ids.size() == 10 and game.sheep.size() == 10
	for id in range(10):
		exact = exact and ids.has(id)
	check(exact and game.recruited_count() == 9, "All ten IDs remain unique and the lost sheep is still unrecruited")
	game.queue_free()
	await process_frame
	print("FLOCK RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
