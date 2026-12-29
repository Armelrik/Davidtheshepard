extends SceneTree
## Multi-axis, role-specific head motion is cosmetic, bounded and reversible.
const NPCVisual := preload("res://scripts/narrative/npc_rigged_visual.gd")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Dialogue := preload("res://resources/dialogues/dialogue_data.gd")
const Cast := preload("res://assets/models/quaternius/Villager.glb")
const HALF := NPCVisual.NOD_SECONDS * 0.5
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func data(id: StringName) -> Dialogue:
	var result := Dialogue.new()
	result.dialogue_id = id
	result.speaker_name = "Personnage"
	result.line_ids = PackedStringArray(["first","last"])
	result.lines = PackedStringArray(["Première page.", "Deuxième page."])
	return result

func driver(scope: Node3D, host: Presenter, resource: Dialogue, model: PackedScene, required: bool, at: Vector3) -> NPCVisual:
	var npc := NPCVisual.new()
	npc.model_scene = model
	npc.idle_animation = &"Idle"
	npc.walk_animation = &"Walk"
	npc.run_animation = &""
	npc.call_animation = &""
	npc.presenter = host
	npc.dialogue_resource = resource
	npc.requires_dialogue_selection = required
	npc.position = at
	scope.add_child(npc)
	return npc

func fixture_model() -> PackedScene:
	# A different visual with a bone also named Head must not receive the
	# authored CC0 head offsets, because its rest orientation is unknown.
	var model := Node3D.new()
	model.name = "Unknown"
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	model.add_child(mesh)
	mesh.owner = model
	var skeleton := Skeleton3D.new()
	skeleton.name = "Skeleton"
	skeleton.add_bone("Head")
	skeleton.set_bone_pose_rotation(0, Quaternion(Vector3.UP, 0.29))
	model.add_child(skeleton)
	skeleton.owner = model
	var animation_player := AnimationPlayer.new()
	animation_player.name = "AnimationPlayer"
	var clips := AnimationLibrary.new()
	for name in [&"Idle", &"Walk"]:
		var animation := Animation.new()
		animation.length = 1.0
		animation.loop_mode = Animation.LOOP_LINEAR
		clips.add_animation(name, animation)
	animation_player.add_animation_library(&"", clips)
	model.add_child(animation_player)
	animation_player.owner = model
	var packed := PackedScene.new()
	assert(packed.pack(model) == OK)
	model.free()
	return packed

func expected(npc: NPCVisual, id: StringName, line: int) -> bool:
	var target := Quaternion.from_euler(NPCVisual.expressive_offset(id, line, 2, HALF))
	var actual := npc._head.get_bone_pose_rotation(npc._head_index)
	return actual.is_equal_approx((npc._head_base * target).normalized()) and is_equal_approx(npc._nod_amount, target.angle_to(Quaternion.IDENTITY))

func run() -> void:
	# Every gesture has a single, neutral-ended pulse. The traditional nod
	# remains unchanged for dialogue IDs outside the authored new set.
	for id in [&"nathan_visit",&"nathan_confront",&"solomon_meet",&"solomon_handover",&"king_recognition",&"mercy_saul",&"saul_call",&"jonathan_friendship_final",&"jesse_greeting",&"unfamiliar"]:
		check(NPCVisual.expressive_offset(id,0,2,0.0) == Vector3.ZERO and NPCVisual.expressive_offset(id,1,2,NPCVisual.NOD_SECONDS) == Vector3.ZERO, "Neutral endpoints for %s" % id)
		check(NPCVisual.expressive_offset(id,0,2,INF) == Vector3.ZERO, "Nonfinite delta is neutral for %s" % id)
		var pulse: Vector3 = NPCVisual.expressive_offset(id,0,2,HALF)
		check(pulse.length() > 0.05 and Quaternion.from_euler(pulse).angle_to(Quaternion.IDENTITY) < 0.18, "Small, bounded gesture for %s" % id)
	var nathan := NPCVisual.expressive_offset(&"nathan_visit",0,2,HALF)
	var nathan_last := NPCVisual.expressive_offset(&"nathan_visit",1,2,HALF)
	var solomon := NPCVisual.expressive_offset(&"solomon_meet",0,2,HALF)
	var royal := NPCVisual.expressive_offset(&"king_recognition",0,2,HALF)
	check(not is_zero_approx(nathan.y) and not is_zero_approx(nathan.z), "Nathan has multi-axis intent")
	check(nathan != solomon and nathan != royal and royal != solomon, "Roles have distinct authored silhouettes")
	check(is_equal_approx(nathan.y, -nathan_last.y) and nathan_last.x > nathan.x, "Page phase changes head motion")
	check(NPCVisual.expressive_offset(&"jesse_greeting",0,2,HALF).is_equal_approx(Vector3(NPCVisual.NOD_RADIANS,0,0)), "Historical nod unchanged")

	var world := Node3D.new()
	root.add_child(world)
	var host := Presenter.new()
	world.add_child(host)
	var another_host := Presenter.new()
	world.add_child(another_host)
	var shared := data(&"nathan_visit")
	var service_data := data(&"solomon_handover")
	var unknown_data := data(&"king_recognition")
	var first := driver(world,host,shared,Cast,true,Vector3.ZERO)
	var second := driver(world,host,shared,Cast,true,Vector3(3,0,0))
	var service := driver(world,host,service_data,Cast,false,Vector3(0,0,3))
	var unknown := driver(world,host,unknown_data,fixture_model(),true,Vector3(0,0,-3))
	var unknown_head := unknown._mount.find_child("Skeleton",true,false) as Skeleton3D
	var unknown_rest := unknown_head.get_bone_pose_rotation(0)
	var first_origin := first.global_transform
	var second_origin := second.global_transform
	var service_origin := service.global_transform
	check(first.is_active() and second.is_active() and service.is_active() and unknown.is_active(), "Visual drivers activate")
	check(first._head_index >= 0 and second._head_index >= 0 and service._head_index >= 0, "Head bones found on shipped CC0 rigs")
	check(unknown._head_index == -1 and not is_instance_valid(unknown._head) and not unknown._talk_available, "Unknown bone orientation and missing talk clip fail closed")
	check(host.open_dialogue(shared) and paused, "Actual presenter owns pause")
	first.select_for_dialogue()
	first._process(HALF)
	second._process(HALF)
	service._process(HALF)
	check(first.current_clip() == &"Idle_Talking" and first.is_dialogue_reacting(), "Actual selected head and existing talking animation")
	check(expected(first,&"nathan_visit",0), "Actual additive pose matches first authored profile")
	check(not second.is_dialogue_reacting() and second.current_clip() != &"Idle_Talking" and not service.is_dialogue_reacting(), "Shared or unrelated resource does not animate other actor")
	check(first.global_transform == first_origin and second.global_transform == second_origin and service.global_transform == service_origin, "All actor transforms unchanged")
	host.advance()
	first._process(HALF)
	check(expected(first,&"nathan_visit",1), "Next page has distinctly authored additive pose")
	first._process(NPCVisual.NOD_SECONDS)
	check(not first.is_dialogue_reacting() and first.current_clip() == &"Idle_Talking", "Gesture ends once while existing clip continues")
	first._process(HALF)
	check(not first.is_dialogue_reacting(), "Same page never loops")
	host.close_dialogue(false)
	check(not paused and not first._selected_for_dialogue, "Cancellation releases presenter and selection")

	check(host.open_dialogue(shared), "Same shared resource can reopen immediately")
	second.select_for_dialogue()
	second._process(HALF)
	first._process(HALF)
	check(expected(second,&"nathan_visit",0) and not first.is_dialogue_reacting(), "New actor owns gesture immediately")
	host.advance()
	second._process(HALF)
	var prior_base := second._head_base
	check(second.is_dialogue_reacting(), "Gesture active before completion")
	host.advance()
	check(not second.is_dialogue_reacting() and second._head.get_bone_pose_rotation(second._head_index).is_equal_approx(prior_base) and not paused, "Completion restores head immediately")
	second.update_pose(0.1,1.0,1.0)
	check(second.current_clip() == &"Walk" and not second.is_dialogue_reacting(), "Locomotion resumes without head offset")

	check(host.open_dialogue(service_data), "Service dialogue opens")
	service._process(HALF)
	check(expected(service,&"solomon_handover",0), "Resource-owned service animates without explicit selection")
	var service_base := service._head_base
	host.close_dialogue(false)
	check(not service.is_dialogue_reacting() and service._head.get_bone_pose_rotation(service._head_index).is_equal_approx(service_base), "Service cancellation immediately restores head")
	check(host.open_dialogue(service_data), "Same service resource can reopen in same frame")
	service._process(HALF)
	check(service.is_dialogue_reacting(), "Restarted service starts a fresh pulse")
	service.presenter = another_host
	check(not service.is_dialogue_reacting() and paused and host.is_active(), "Presenter reassignment clears pose but cannot steal pause")
	host.close_dialogue(false)
	check(not paused, "Original owner restores pause")

	check(host.open_dialogue(unknown_data), "Unknown-rig dialogue opens")
	unknown.select_for_dialogue()
	unknown._process(HALF)
	check(unknown.current_clip() == &"Idle" and not unknown.is_dialogue_reacting(), "Unknown rig retains prior idle without unsupported gesture")
	check(unknown_head.get_bone_pose_rotation(0).is_equal_approx(unknown_rest), "Unknown authored bone remains untouched")
	host.close_dialogue(false)
	paused = true
	first._process(HALF)
	second._process(HALF)
	unknown._process(HALF)
	check(not first.is_dialogue_reacting() and not second.is_dialogue_reacting() and not unknown.is_dialogue_reacting(), "Unrelated modal pause cannot animate the cast")
	paused = false
	world.free()
	await process_frame
	print("SPRINT24 EXPRESSION RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
