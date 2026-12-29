extends SceneTree
# Original visual-only acknowledgement, current speaker identity, no world motion.
const Villager := preload("res://scenes/npc/villager.tscn")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const NPCVisual := preload("res://scripts/narrative/npc_rigged_visual.gd")
const Jesse := preload("res://resources/dialogues/jesse_fr.tres")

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
		await process_frame

func make_npc(scope: Node3D, actor: Node3D, presenter: CanvasLayer, at: Vector3, use_model: bool) -> Node3D:
	var npc := Villager.instantiate()
	npc.dialogue_resource = Jesse
	npc.actor = actor
	npc.presenter = presenter
	npc.use_character_model = use_model
	npc.position = at
	scope.add_child(npc)
	return npc

func run() -> void:
	check(NPCVisual.acknowledgement(0.0) == 0.0 and NPCVisual.acknowledgement(NPCVisual.NOD_SECONDS) == 0.0, "One finite nod with neutral endpoints")
	check(is_equal_approx(NPCVisual.acknowledgement(NPCVisual.NOD_SECONDS * 0.5), NPCVisual.NOD_RADIANS), "Nod reaches bounded, gentle amplitude")
	check(NPCVisual.acknowledgement(-2.0) == 0.0 and NPCVisual.acknowledgement(INF) == 0.0, "Invalid times produce neutral pose")
	var world := Node3D.new()
	root.add_child(world)
	var actor := Node3D.new()
	actor.position = Vector3(0,0,1)
	world.add_child(actor)
	var presenter := Presenter.new()
	world.add_child(presenter)
	var main := make_npc(world, actor, presenter, Vector3.ZERO, true)
	var other := make_npc(world, actor, presenter, Vector3(2,0,0), true)
	var fallback := make_npc(world, actor, presenter, Vector3(0,0,-1), false)
	await frames(2)
	check(main.has_rigged_visual() and other.has_rigged_visual(), "Real CC0 cast instantiates")
	check(is_instance_valid(main._rigged._head) and main._rigged._head_index >= 0, "Actual Head bone found by name")
	var main_origin := main.global_transform
	var other_origin := other.global_transform
	var fallback_origin := fallback.global_transform
	check(main.interact(actor) and paused, "Actual interaction starts modal")
	await frames(18)
	check(main.rigged_clip() == &"Idle_Talking", "Existing authored hand and body talking clip remains active")
	check(main._rigged.is_dialogue_reacting(), "Actual current speaker adds a nod")
	var angle: float = main._rigged._head_base.angle_to(main._rigged._head.get_bone_pose_rotation(main._rigged._head_index))
	check(is_equal_approx(angle, main._rigged._nod_amount) and angle < 0.18, "Real head bone rotation is additive and bounded")
	check(not other._rigged.is_dialogue_reacting() and other.rigged_clip() != &"Idle_Talking", "Shared resource does not animate a second villager")
	check(is_zero_approx(fallback._head_pivot.rotation.x), "Inactive fallback remains neutral")
	check(main.global_transform == main_origin and other.global_transform == other_origin and fallback.global_transform == fallback_origin, "Visual expression changes no gameplay root")
	await frames(60)
	check(not main._rigged.is_dialogue_reacting(), "First-page nod ends without looping")
	presenter.advance()
	await frames(20)
	check(presenter.is_active() and presenter.line_index == 1 and main._rigged.is_dialogue_reacting(), "Next line triggers acknowledgement again")
	var base: Quaternion = main._rigged._head_base
	presenter.close_dialogue(false)
	check(not main._rigged.is_dialogue_reacting() and main._rigged._head.get_bone_pose_rotation(main._rigged._head_index).is_equal_approx(base), "Cancellation immediately removes additive head pose")
	await frames(4)
	check(main.rigged_clip() == &"Idle" and not paused, "Idle resumes normally")
	# Opening new conversation immediately after dismissal does not inherit the
	# previous actor's selection even when the resources are shared.
	check(other.interact(actor), "Second villager can open same resource independently")
	await frames(20)
	check(other._rigged.is_dialogue_reacting() and not main._rigged.is_dialogue_reacting(), "Gesture correctly follows second selected actor")
	presenter.close_dialogue(false)
	actor.position = fallback.position + Vector3(0,0,1)
	await frames(2)
	var arms: float = fallback._arms[0].rotation.x
	check(fallback.interact(actor), "Procedural fallback interacts")
	await frames(20)
	check(fallback._head_pivot.rotation.x > 0.08 and fallback._head_pivot.rotation.x < 0.18, "Head pivot acknowledges dialogue without imported rig")
	check(is_equal_approx(fallback._arms[0].rotation.x, arms), "Fallback's locomotion limbs stay frozen")
	check(fallback.global_transform == fallback_origin, "Fallback keeps its original world position")
	presenter.close_dialogue(false)
	check(is_zero_approx(fallback._head_pivot.rotation.x) and not paused, "Fallback neutral immediately after cancellation")
	paused = true
	await frames(10)
	check(not main._rigged.is_dialogue_reacting() and not other._rigged.is_dialogue_reacting() and is_zero_approx(fallback._head_pivot.rotation.x), "Unrelated pause never starts a gesture")
	paused = false
	world.free()
	await process_frame
	print("SPRINT20 NPC EXPRESSION RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
