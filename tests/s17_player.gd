extends SceneTree
## S17: accepted action feedback is independent of targeting, pause and physics.
const Player := preload("res://scenes/player/player.tscn")
const Controls := preload("res://scripts/core/controls.gd")
const Router := preload("res://scripts/player/interaction.gd")

class MockTarget extends Node3D:
	var gesture: StringName = &"pickup"
	var enabled := true
	var accepts := true
	var opens_modal := false
	var calls := 0
	func _ready() -> void:
		add_to_group(Router.TARGET_GROUP)
	func can_interact(_actor: Node3D) -> bool:
		return enabled
	func interact(_actor: Node3D) -> bool:
		calls += 1
		if accepts and opens_modal:
			get_tree().paused = true
		return accepts
	func interaction_gesture() -> StringName:
		return gesture

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	print(("PASS: " if condition else "FAIL: ") + description)
	if not condition:
		failures += 1

func run() -> void:
	Controls.install()
	var world := Node3D.new()
	root.add_child(world)
	var actor := Player.instantiate()
	actor.get_node("Visual/RiggedModel").model_scene = null
	world.add_child(actor)
	actor.set_physics_process(false)
	var router := actor.interaction as Router
	router.set_physics_process(false)
	var visual = actor.visual
	var root_transform: Transform3D = actor.global_transform
	var target := MockTarget.new()
	target.position = Vector3(2, 0, 0)
	world.add_child(target)
	var feedback := router.get_child(0) as Label3D
	check(not visual.model_driver.is_active(), "Original fallback model is active")
	check(not feedback.visible, "Confirmation is initially hidden")
	check(router.request(actor) == Router.Result.TARGET, "Pickup accepted by existing router")
	check(feedback.visible and feedback.text == "Objet récupéré", "Pickup receives contextual confirmation")
	check(visual._pickup_left > 0.0 and not visual.call_pulse.visible, "Fallback pickup starts without a flock cue")
	visual.update_pose(0.24, 0.0, actor.speed)
	check(visual.body.rotation.x < -0.30 and visual.body.position.z > 0.20, "Fallback torso bends around hips")
	check(visual.left_arm.rotation.x > 0.20, "Free hand visibly reaches toward object")
	visual.update_pose(0.10, 3.0, actor.speed)
	check(absf(visual.left_leg.rotation.x - visual.right_leg.rotation.x) > 0.10, "Locomotion animation remains active when moving during pickup")
	visual.update_pose(0.6, 0.0, actor.speed)
	check(is_zero_approx(visual.body.rotation.x) and is_zero_approx(visual.body.position.z), "Pickup pose returns fully to idle")
	check(actor.global_transform.is_equal_approx(root_transform), "Visual gesture and interaction preserve root transform")
	router._physics_process(0.29)
	check(router.request(actor) == Router.Result.IGNORED and target.calls == 1, "A second press before 0.30s is rejected")
	router._physics_process(0.02)
	check(feedback.visible and feedback.position.y > Router.FEEDBACK_HEIGHT, "Confirmation outlasts cooldown and rises")
	target.gesture = &""
	check(router.request(actor) == Router.Result.TARGET and target.calls == 2, "Action available again after 0.30s even during confirmation")
	check(feedback.text == "Action réussie" and is_equal_approx(feedback.modulate.a, 1.0) and is_equal_approx(feedback.position.y, Router.FEEDBACK_HEIGHT), "Next confirmation resets text, alpha and height")
	router._physics_process(0.55)
	check(feedback.visible and feedback.modulate.a < 1.0 and feedback.modulate.a > 0.0, "Text fades near the end of its lifetime")
	check(is_equal_approx(feedback.modulate.a, feedback.outline_modulate.a), "Text and outline fade together")
	router._physics_process(0.21)
	check(not feedback.visible, "Feedback expires after 0.75s")
	check(router.request(actor) == Router.Result.TARGET, "Generic target still works")
	router._physics_process(0.31)
	target.accepts = false
	check(router.request(actor) == Router.Result.FLOCK and not feedback.visible, "Rejected interaction falls back and removes stale confirmation")
	router._physics_process(0.31)
	target.accepts = true
	target.opens_modal = true
	check(router.request(actor) == Router.Result.TARGET and paused, "Modal interaction retains pause authority")
	check(not feedback.visible, "No world-space success label behind a modal or afterward")
	paused = false
	visual.play_pickup()
	visual.update_pose(0.24, 0.0, actor.speed)
	visual.play_call()
	visual.update_pose(0.1, 0.0, actor.speed)
	check(is_zero_approx(visual.body.rotation.x) and visual.call_pulse.visible, "Flock call cancels pickup overlay cleanly")
	visual.play_pickup()
	check(not visual.call_pulse.visible, "Next pickup cancels obsolete flock pulse")

	var rigged := Player.instantiate()
	world.add_child(rigged)
	rigged.set_physics_process(false)
	check(rigged.visual.model_driver.is_active(), "Approved imported model remains active")
	rigged.visual.play_call()
	check(rigged.visual.play_pickup() and rigged.visual.model_driver.current_clip() == &"PickUp_Table", "Imported pickup clip is retained")
	check(not rigged.visual.call_pulse.visible, "Imported pickup cancels stale flock pulse too")
	world.queue_free()
	await process_frame
	print("SPRINT17 PLAYER RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
