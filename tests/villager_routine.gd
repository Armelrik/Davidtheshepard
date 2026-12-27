extends SceneTree
# WLD-06 isolated integration with the actual Chapter One world colliders.
const WorldMap := preload("res://scenes/world/world_map.tscn")
const Villager := preload("res://scenes/npc/villager.tscn")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const NavigationMap := preload("res://scripts/animals/obstacle_navigation.gd")
const Jesse := preload("res://resources/dialogues/jesse_fr.tres")
const Artisan := preload("res://resources/dialogues/artisan_fr.tres")
const Controls := preload("res://scripts/core/controls.gd")

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame

func make_npc(scope: Node3D, actor: Node3D, presenter: CanvasLayer, start: Vector3, data: Resource, offsets: PackedVector3Array) -> Node3D:
	var npc := Villager.instantiate()
	# This legacy fixture explicitly verifies the procedural limb animation.
	npc.use_character_model = false
	npc.dialogue_resource = data
	npc.actor = actor
	npc.presenter = presenter
	npc.position = start
	npc.routine_offsets = offsets
	scope.add_child(npc)
	return npc

func run() -> void:
	Controls.install()
	var scope := Node3D.new()
	root.add_child(scope)
	scope.add_child(WorldMap.instantiate())
	var actor := Node3D.new()
	actor.position = Vector3(0, 0, 25)
	scope.add_child(actor)
	var presenter := Presenter.new()
	scope.add_child(presenter)
	var jesse := make_npc(scope, actor, presenter, Vector3(21, 0, 19), Jesse, PackedVector3Array([Vector3.ZERO, Vector3(-2.5, 0, -1.5), Vector3(-1, 0, -3.5)]))
	var artisan := make_npc(scope, actor, presenter, Vector3(28, 0, 25), Artisan, PackedVector3Array([Vector3.ZERO, Vector3(3, 0, -1), Vector3(3, 0, -4)]))
	var blocked := make_npc(scope, actor, presenter, Vector3(12, 0, 32.4), Jesse, PackedVector3Array([Vector3.ZERO, Vector3(12, 0, 0)]))
	var static_npc := make_npc(scope, actor, presenter, Vector3(10, 0, 12), Jesse, PackedVector3Array())
	var elevated := make_npc(scope, actor, presenter, Vector3(12, 0, 10), Jesse, PackedVector3Array([Vector3.ZERO, Vector3(2, 1, 0)]))
	var out_of_world := make_npc(scope, actor, presenter, Vector3(39, 0, 10), Jesse, PackedVector3Array([Vector3.ZERO, Vector3(6, 0, 0)]))
	var start_j := jesse.global_position
	var start_a := artisan.global_position
	var start_blocked := blocked.global_position
	var start_static := static_npc.global_position
	await frames(60)
	check(jesse.routine_is_valid() and artisan.routine_is_valid(), "Two authored patrols clear the actual world")
	check(not blocked.routine_is_valid() and not elevated.routine_is_valid() and not out_of_world.routine_is_valid(), "Reject wall crossing, non-flat and outside routes")
	check(jesse.global_position == start_j and artisan.global_position == start_a, "Initial deterministic dwell")
	check(not static_npc.routine_is_valid() and static_npc.global_position == start_static, "Original no-route NPC remains static")
	await frames(125)
	check(jesse.is_walking() and artisan.is_walking() and jesse.global_position.distance_to(start_j) > 0.8, "Actual motion begins after waiting")
	check(absf(jesse._arms[0].rotation.x) > 0.025 or absf(jesse._feet[0].position.z - 0.02) > 0.025, "Actual placeholder pose follows walking")
	actor.global_position = jesse.global_position + Vector3(1, 0, 0)
	await frames(2)
	var stopped := jesse.global_position
	await frames(50)
	check(jesse.global_position == stopped and not jesse.is_walking(), "Stops before interaction range is lost")
	check(jesse.can_interact(actor) and jesse._prompt.visible, "NPC remains interactable while stopped")
	check(jesse.interact(actor) and paused, "Actual dialogue opens and pauses the SceneTree")
	var other_stopped := artisan.global_position
	var paused_pose: float = jesse._arms[0].rotation.x
	await frames(70)
	check(artisan.global_position == other_stopped and jesse.global_position == stopped, "Modal freezes every routine")
	check(jesse._arms[0].rotation.x == paused_pose, "Modal also freezes animation")
	presenter.close_dialogue(false)
	actor.global_position = Vector3(0, 0, 25)
	await frames(50)
	check(not paused and jesse.global_position.distance_to(stopped) > 0.5, "Movement resumes on dismissal and departure")
	var nav: RefCounted = NavigationMap.for_scope(scope, 1)
	var max_step := 0.0
	var min_separation := INF
	var all_clear := true
	var reached_j := false
	var reached_a := false
	var waited := false
	var previous_j := jesse.global_position
	var previous_a := artisan.global_position
	for i in range(1200):
		await physics_frame
		var point_j := jesse.global_position
		var point_a := artisan.global_position
		max_step = maxf(max_step, maxf(previous_a.distance_to(point_a), previous_j.distance_to(point_j)))
		all_clear = all_clear and nav.is_free(NavigationMap.planar(point_j)) and nav.is_free(NavigationMap.planar(point_a))
		min_separation = minf(min_separation, point_j.distance_to(point_a))
		reached_j = reached_j or point_j.distance_to(start_j) < 0.03
		reached_a = reached_a or point_a.distance_to(start_a) < 0.03
		waited = waited or not jesse.is_walking()
		previous_j = point_j
		previous_a = point_a
	check(reached_j and reached_a and waited, "Closed loops return to origin and dwell between legs")
	check(max_step <= 1.25 / 60.0 + 0.001, "No teleportation; bounded physics movement")
	check(all_clear and min_separation > 4.0, "Routines stay clear of solid colliders and each other")
	check(blocked.global_position == start_blocked and static_npc.global_position == start_static, "Invalid and opt-out NPCs never move")
	scope.queue_free()
	await process_frame
	print("VILLAGER ROUTINE RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
