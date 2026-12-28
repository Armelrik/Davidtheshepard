extends SceneTree
## Original synthetic clips exercise the runtime contract without third-party assets.
const Driver := preload("res://scripts/player/rigged_visual_driver.gd")
const VisualScene := preload("res://scenes/player/david_visual.tscn")

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		failures += 1

func make_model(clips: Array[String], count_players := 1, unsafe := false, has_mesh := true) -> PackedScene:
	var model := Node3D.new()
	model.name = "Fixture"
	var mesh := MeshInstance3D.new()
	mesh.name = "Body"
	if has_mesh:
		mesh.mesh = BoxMesh.new()
	model.add_child(mesh)
	mesh.owner = model
	for i in range(count_players):
		var player := AnimationPlayer.new()
		player.name = "Animator%d" % i
		var library := AnimationLibrary.new()
		for clip in clips:
			var animation := Animation.new()
			animation.length = 0.4 if clip == "call" else 0.8
			if clip != "call":
				animation.loop_mode = Animation.LOOP_LINEAR
			var track := animation.add_track(Animation.TYPE_VALUE)
			animation.track_set_path(track, NodePath("Body:rotation:x"))
			animation.track_insert_key(track, 0.0, 0.0)
			animation.track_insert_key(track, animation.length * 0.5, 0.4)
			animation.track_insert_key(track, animation.length, 0.0)
			library.add_animation(clip, animation)
		player.add_animation_library(&"", library)
		model.add_child(player)
		player.owner = model
	if unsafe:
		var collision := StaticBody3D.new()
		model.add_child(collision)
		collision.owner = model
	var packed := PackedScene.new()
	assert(packed.pack(model) == OK)
	model.free()
	return packed

func run() -> void:
	var visual = VisualScene.instantiate()
	visual.get_node("RiggedModel").model_scene = null
	root.add_child(visual)
	check(not visual.model_driver.is_active(), "Default original model needs no external asset")
	check(visual.body.visible and visual.left_leg.visible and visual.right_leg.visible, "Original mesh remains visible by default")
	visual.play_call()
	check(visual.call_pulse.visible, "Existing call marker works with original model")
	visual.queue_free()
	await process_frame

	var external = VisualScene.instantiate()
	var driver := external.get_node("RiggedModel") as Driver
	driver.model_scene = make_model(["idle", "walk", "run", "call"])
	driver.idle_animation = &"idle"
	driver.walk_animation = &"walk"
	driver.run_animation = &"run"
	driver.call_animation = &"call"
	driver.model_scale = 1.2
	driver.model_offset = Vector3(0, 0.15, 0)
	driver.model_yaw_degrees = 180.0
	root.add_child(external)
	check(driver.is_active() and driver.current_clip() == &"idle", "Configured model activates with idle")
	check(not external.body.visible and not external.left_leg.visible and not external.right_leg.visible, "No double rendering of original and imported model")
	check(driver.get_node("ImportedModel").scale.is_equal_approx(Vector3.ONE * 1.2), "Scale applied only to cosmetic mount")
	check(driver.get_node("ImportedModel").position.is_equal_approx(Vector3(0, 0.15, 0)), "Feet offset configured")
	check(is_equal_approx(driver.get_node("ImportedModel").rotation_degrees.y, 180.0), "Model orientation configurable")
	check(external.position == Vector3.ZERO, "Visual parent transform is unaffected")
	external.update_pose(0.1, 0.0, 6.5)
	check(driver.current_clip() == &"idle", "Idle from stationary actual speed")
	check(absf(driver.get_node("ImportedModel/Fixture/Body").rotation.x) > 0.02, "Synthetic animation track actually moves visual mesh")
	external.update_pose(0.1, 2.0, 6.5)
	check(driver.current_clip() == &"walk", "Walk from low planar speed")
	external.update_pose(0.1, 6.5, 6.5)
	check(driver.current_clip() == &"run", "Run from full planar speed")
	external.update_pose(0.1, 5.3, 6.5)
	check(driver.current_clip() == &"run", "Run hysteresis stays stable near threshold")
	external.update_pose(0.1, 4.0, 6.5)
	check(driver.current_clip() == &"walk", "Slowing down returns to walk")
	external.play_call()
	check(driver.current_clip() == &"call" and driver.is_calling(), "Call clip plays once")
	check(external.call_pulse.visible, "Ground pulse remains with the rigged visual")
	external.update_pose(0.45, 6.5, 6.5)
	check(not driver.is_calling() and driver.current_clip() == &"run", "Expired gesture returns to current locomotion")
	external.update_pose(0.45, 0.0, 6.5)
	check(driver.current_clip() == &"idle", "Stopping while gesture completed returns to idle")
	external.update_pose(0.05, 0.0, 6.5)
	check(not external.call_pulse.visible, "Call pulse expires independently")
	driver.model_scene = make_model(["idle", "walk"])
	check(driver.rebuild(), "A model without optional run/call clips is accepted")
	external.update_pose(0.1, 6.5, 6.5)
	check(driver.current_clip() == &"walk", "Missing run clip falls back to walk")
	external.play_call()
	check(not driver.is_calling() and external.call_pulse.visible, "Missing call clip falls back to ground pulse")
	driver.model_scene = make_model(["idle"])
	check(not driver.rebuild() and not driver.validation_message.is_empty(), "Missing required walk clip rejects model")
	external.update_pose(0.01, 0.0, 6.5)
	check(external.body.visible and external.left_leg.visible and external.right_leg.visible, "Invalid rebuild restores original model immediately on pose update")
	driver.model_scene = make_model(["idle", "walk"], 2)
	check(not driver.rebuild(), "Ambiguous animation players rejected")
	driver.animation_player_path = NodePath("Animator1")
	check(driver.rebuild(), "Explicit relative player path resolves ambiguity")
	driver.model_scene = make_model(["idle", "walk"], 2, true)
	check(not driver.rebuild(), "Model with built-in collision is rejected")
	driver.model_scene = make_model(["idle", "walk"], 1, false, false)
	check(not driver.rebuild(), "Empty geometry cannot hide the original model")
	driver.model_scene = null
	check(not driver.rebuild() and not driver.is_active(), "Clearing model restores fallback")
	external.update_pose(0.01, 0.0, 6.5)
	check(external.body.visible, "Original model visible again")
	external.queue_free()
	await process_frame
	print("RIG ADAPTER RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
