extends SceneTree
const Chapter = preload("res://scenes/world/chapter_one.tscn")
const Interaction = preload("res://scripts/player/interaction.gd")
var checks := 0
var failures := 0
var signals_received := 0
var flock_signals := 0

class MockTarget extends Node3D:
	var calls := 0
	var enabled := true
	var accept := true
	func _ready() -> void:
		add_to_group("david_interactables")
	func can_interact(_actor: Node3D) -> bool:
		return enabled
	func interact(_actor: Node3D) -> bool:
		calls += 1
		return accept

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("FAIL: " + label)
	else:
		print("PASS: ", label)

func frames(n: int) -> void:
	for i in range(n):
		await physics_frame

func run() -> void:
	var chapter = Chapter.instantiate()
	root.add_child(chapter)
	await frames(2)
	var actor: Node3D = chapter.player
	var router = actor.interaction
	var origin := actor.global_position
	for i in range(chapter.sheep.size()):
		chapter.sheep[i].global_position = origin + Vector3(0, 0, -20.0)
	chapter.sheep[0].global_position = origin + Vector3(11, 0, 0)
	chapter.sheep[1].global_position = origin + Vector3(13, 0, 0)
	chapter.call_flock(origin)
	check(chapter.sheep[0].following, "11 m sheep recruited")
	check(not chapter.sheep[1].following, "13 m sheep not recruited")
	chapter.call_flock(origin)
	check(chapter.recruited_count() == 1, "repeated call leaves unique recruit count")
	check(router.request(actor) == Interaction.Result.FLOCK, "no target routes to flock")
	check(router.request(actor) == Interaction.Result.IGNORED, "immediate duplicate ignored")
	await frames(24)
	var npc := MockTarget.new()
	chapter.add_child(npc)
	npc.global_position = actor.global_position + Vector3(2, 0, 0)
	var farther := MockTarget.new()
	chapter.add_child(farther)
	farther.global_position = actor.global_position + Vector3(2.8, 0, 0)
	router.target_interacted.connect(func(_target: Node3D): signals_received += 1)
	check(router.request(actor) == Interaction.Result.TARGET, "nearby NPC receives action")
	check(npc.calls == 1 and farther.calls == 0, "nearest eligible target wins")
	check(signals_received == 1, "success signal emitted once")
	check(router.get_child(0).visible, "visual feedback visible")
	check(router.request(actor) == Interaction.Result.IGNORED and npc.calls == 1, "duplicate NPC click ignored")
	await frames(24)
	check(router.get_child(0).visible and router._remaining <= 0.0, "Readable feedback outlasts unchanged action cooldown")
	await frames(26)
	check(not router.get_child(0).visible, "feedback expires")
	npc.enabled = false
	farther.global_position = actor.global_position + Vector3(4, 0, 0)
	check(router.request(actor) == Interaction.Result.FLOCK, "disabled and distant NPC fall back to flock")
	await frames(24)
	npc.enabled = true
	npc.accept = false
	check(router.request(actor) == Interaction.Result.FLOCK, "NPC rejecting action falls back")
	check(signals_received == 1, "rejected NPC emits no success")
	await frames(24)
	npc.accept = true
	npc.global_position = actor.global_position + Vector3(4, 0, 0)
	check(router.request(actor) == Interaction.Result.FLOCK, "NPC beyond 3 m ignored")
	await frames(24)
	npc.global_position = actor.global_position + Vector3(2, 0, 0)
	actor.flock_called.connect(func(_origin: Vector3): flock_signals += 1)
	Input.action_press("call_flock")
	await frames(2)
	Input.action_release("call_flock")
	await frames(2)
	check(signals_received == 2 and flock_signals == 0, "actual Input action selects NPC, not flock")
	await frames(24)
	npc.enabled = false
	Input.action_press("call_flock")
	await frames(2)
	Input.action_release("call_flock")
	await frames(2)
	check(flock_signals == 1, "actual Input action falls back to existing flock signal")
	chapter.queue_free()
	await process_frame
	print("INTERACTION RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
