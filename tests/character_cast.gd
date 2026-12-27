extends SceneTree
# ART-08: optional imported character cast on actual chapters and procedural fallback.
# Standalone chapter instances intentionally do not touch the user's progression save.
const ChapterOne := preload("res://scenes/world/chapter_one.tscn")
const ChapterTwo := preload("res://scenes/world/chapter_two.tscn")
const ChapterThree := preload("res://scenes/world/chapter_three.tscn")
const Villager := preload("res://scenes/npc/villager.tscn")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Jesse := preload("res://resources/dialogues/jesse_fr.tres")
const Service := preload("res://scripts/narrative/village_service.gd")
const Models := "res://assets/models/quaternius/"
var checks := 0
var failures := 0
var rigged_instances := 0
var fallback_instances := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		failures += 1

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame
		await process_frame

func has_clip(npc: Node3D, clip: StringName) -> bool:
	for child in npc.find_children("*", "AnimationPlayer", true, false):
		if (child as AnimationPlayer).has_animation(clip):
			return true
	return false

func check_cast(npc: Node3D, model_name: String, context: String, procedural_limbs := true) -> void:
	var expected := Models + model_name + ".glb"
	var present := ResourceLoader.exists(expected, "PackedScene")
	check(npc.character_model_path() == expected, context + ": expected actor mapping")
	check(npc.has_rigged_visual() == present, context + ": rigged asset used only when supplied")
	var visual := npc.get_node_or_null("Visual")
	check(visual != null, context + ": visual container exists")
	if visual == null:
		return
	var meshes := visual.find_children("*", "MeshInstance3D", true, false)
	check(not meshes.is_empty(), context + ": visible model or fallback has geometry")
	check(visual.find_children("*", "CollisionObject3D", true, false).is_empty(), context + ": cosmetic mesh adds no gameplay collider")
	if present:
		rigged_instances += 1
		var bones := visual.find_children("*", "Skeleton3D", true, false)
		check(bones.size() == 1, context + ": one rigged skeleton")
		if bones.size() == 1:
			check((bones[0] as Skeleton3D).get_bone_count() > 0, context + ": imported skeleton contains bones")
		check(has_clip(npc, &"Idle") and has_clip(npc, &"Walk"), context + ": locomotion animation clips available")
		check(npc.rigged_clip() == &"Idle", context + ": begins in idle pose")
	else:
		fallback_instances += 1
		if procedural_limbs:
			check(not npc.has_rigged_visual() and npc._arms.size() == 2 and npc._feet.size() == 2, context + ": original procedural model remains usable")
		else:
			check(not npc.has_rigged_visual() and not meshes.is_empty(), context + ": original service model remains usable")

func near(actor: Node3D, target: Node3D) -> void:
	actor.global_position = target.global_position + Vector3(0, 0.1, 1)
	if actor is CharacterBody3D:
		(actor as CharacterBody3D).velocity = Vector3.ZERO

func open_npc(actor: Node3D, npc: Node3D, presenter: CanvasLayer, context: String) -> bool:
	near(actor, npc)
	check(actor.interaction.nearest_target(actor) == npc, context + ": same interaction router targets actor")
	var opened: bool = npc.interact(actor)
	check(opened and presenter.is_active() and paused, context + ": dialogue opens and pauses gameplay")
	if opened:
		check(presenter.current == npc.dialogue_resource, context + ": dialogue identity preserved")
	return opened

func complete_dialogue(presenter: CanvasLayer) -> void:
	# Bounded advance also ensures a broken modal cannot hang the CI job.
	for i in range(32):
		if not presenter.is_active():
			break
		presenter.advance()
	check(not presenter.is_active() and not paused, "Dialogue completion releases modal pause")
	if presenter.is_active():
		presenter.close_dialogue(false)

func test_chapter_one() -> void:
	var chapter := ChapterOne.instantiate()
	root.add_child(chapter)
	await frames(3)
	var david: Node3D = chapter.player
	var jesse: Node3D = chapter.villagers[0]
	var artisan: Node3D = chapter.villagers[1]
	var presenter: CanvasLayer = chapter.dialogue_presenter
	var stage: int = chapter.state.stage
	check_cast(jesse, "Isaie", "Chapter 1 Isaï")
	check_cast(artisan, "Villager", "Chapter 1 artisan")
	var service: Node3D = chapter.village_service
	var potter: Node3D = service.requester
	var neighbor: Node3D = service.neighbor
	check_cast(potter, "Villageoise", "Chapter 1 potter", false)
	check_cast(neighbor, "Villageoise", "Chapter 1 neighbor", false)
	check(neighbor.basket.visible and not potter.basket.visible, "Female visual does not replace service basket")
	var start_position := jesse.global_position
	await frames(145)
	check(jesse.is_walking() and jesse.global_position.distance_to(start_position) > 0.2, "Chapter 1 NPC patrol still moves")
	if jesse.has_rigged_visual():
		check(jesse.rigged_clip() == &"Walk", "Chapter 1 patrol uses Walk clip")
	near(david, jesse)
	await frames(4)
	check(not jesse.is_walking(), "Approaching the NPC still stops its patrol")
	if jesse.has_rigged_visual():
		check(jesse.rigged_clip() == &"Idle", "Stopped NPC returns to Idle")
	if open_npc(david, jesse, presenter, "Chapter 1 Isaï"):
		var stopped := jesse.global_position
		var other_stopped := artisan.global_position
		await process_frame
		await process_frame
		check(jesse.global_position.is_equal_approx(stopped) and artisan.global_position.is_equal_approx(other_stopped), "Dialogue pauses both world-space routines")
		if jesse.has_rigged_visual() and has_clip(jesse, &"Idle_Talking"):
			check(jesse.rigged_clip() == &"Idle_Talking", "Speaking NPC plays optional Idle_Talking")
		if artisan.has_rigged_visual():
			check(artisan.rigged_clip() != &"Idle_Talking", "Non-speaking NPC cannot enter talking pose")
		presenter.close_dialogue(false)
		await frames(4)
		check(not paused and not presenter.is_active() and chapter.state.stage == stage, "Optional conversation closes without advancing shepherd quest")
		if jesse.has_rigged_visual():
			check(jesse.rigged_clip() == &"Idle", "Dialogue closure restores Idle")
	if open_npc(david, artisan, presenter, "Chapter 1 artisan"):
		presenter.close_dialogue(false)
	near(david, potter)
	check(david.interaction.nearest_target(david) == potter, "Chapter 1 potter remains routed")
	var opened: bool = potter.interact(david)
	check(opened and presenter.is_active() and presenter.current.dialogue_id == &"service_offer", "Potter's actual offer still opens")
	if opened:
		await process_frame
		await process_frame
		if potter.has_rigged_visual() and has_clip(potter, &"Idle_Talking"):
			check(potter.rigged_clip() == &"Idle_Talking", "Potter uses optional talking clip")
		if neighbor.has_rigged_visual():
			check(neighbor.rigged_clip() != &"Idle_Talking", "Other service target is not animated as speaker")
		complete_dialogue(presenter)
	check(service.phase == Service.Phase.COLLECT and neighbor.basket.visible, "Service offer advances without replacing basket")
	near(david, neighbor)
	check(david.interaction.nearest_target(david) == neighbor, "Chapter 1 neighbor becomes available")
	opened = neighbor.interact(david)
	check(opened and presenter.is_active() and presenter.current.dialogue_id == &"service_collect", "Neighbor collection still opens")
	if opened:
		complete_dialogue(presenter)
	check(service.phase == Service.Phase.RETURN and not neighbor.basket.visible, "Neighbor collection keeps original basket transition")
	chapter.free()
	await process_frame

func test_chapter_two() -> void:
	var chapter := ChapterTwo.instantiate()
	root.add_child(chapter)
	await frames(3)
	var david: Node3D = chapter.player
	var presenter: CanvasLayer = chapter.presenter
	var model_names := ["Isaie", "Brother", "Samuel"]
	for i in range(3):
		check_cast(chapter.targets[i], model_names[i], "Chapter 2 target %d" % i)
	near(david, chapter.targets[2])
	check(not chapter.targets[2].can_interact(david), "Samuel remains locked at beginning")
	for i in range(3):
		if open_npc(david, chapter.targets[i], presenter, "Chapter 2 target %d" % i):
			complete_dialogue(presenter)
			check(chapter.step == i + 1, "Chapter 2 story advances only on completion")
	check(chapter.complete, "Chapter 2 three required conversations complete")
	chapter.free()
	await process_frame

func test_chapter_three() -> void:
	var chapter := ChapterThree.instantiate()
	root.add_child(chapter)
	await frames(3)
	var david: Node3D = chapter.player
	var presenter: CanvasLayer = chapter.presenter
	var jesse: Node3D = chapter.targets[0]
	var brother: Node3D = chapter.targets[2]
	check_cast(jesse, "Isaie", "Chapter 3 Isaï")
	check_cast(brother, "Brother", "Chapter 3 brother")
	check(not chapter.pickup.enabled and not brother.interaction_enabled, "Chapter 3 pickup and delivery remain locked")
	if open_npc(david, jesse, presenter, "Chapter 3 Isaï"):
		complete_dialogue(presenter)
	near(david, chapter.pickup)
	check(david.interaction.nearest_target(david) == chapter.pickup, "Chapter 3 same router targets provisions")
	check(chapter.pickup.interact(david) and chapter.carrying and chapter.bag.visible, "Provisions can be picked up while new visual is active")
	if open_npc(david, brother, presenter, "Chapter 3 brother"):
		complete_dialogue(presenter)
	check(chapter.complete and not chapter.carrying and not chapter.bag.visible, "Brother receives provisions; chapter completes")
	chapter.free()
	await process_frame

func test_explicit_fallback() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var actor := Node3D.new()
	actor.position = Vector3(0,0,1)
	world.add_child(actor)
	var presenter := Presenter.new()
	world.add_child(presenter)
	var npc := Villager.instantiate()
	npc.dialogue_resource = Jesse
	npc.actor = actor
	npc.presenter = presenter
	npc.use_character_model = false
	world.add_child(npc)
	check(not npc.has_rigged_visual() and npc._arms.size() == 2 and npc._feet.size() == 2, "Explicit opt-out forces original procedural model")
	check(npc.can_interact(actor) and npc.interact(actor) and presenter.is_active(), "Fallback joins the same dialogue system")
	if presenter.is_active():
		presenter.close_dialogue(false)
	# Existing imported/custom override retains priority over role mapping.
	var custom := Node3D.new()
	custom.name = "CustomVisual"
	var mesh := MeshInstance3D.new()
	mesh.name = "FixtureMesh"
	mesh.mesh = BoxMesh.new()
	custom.add_child(mesh)
	mesh.owner = custom
	var pack := PackedScene.new()
	check(pack.pack(custom) == OK, "Custom override fixture packs")
	custom.free()
	var overridden := Villager.instantiate()
	overridden.dialogue_resource = Jesse
	overridden.actor = actor
	overridden.presenter = presenter
	overridden.visual_override = pack
	world.add_child(overridden)
	check(not overridden.has_rigged_visual() and overridden.has_node("Visual/CustomVisual/FixtureMesh"), "Explicit override takes priority over optional cast")
	check(overridden.can_interact(actor), "Override keeps interaction eligibility")
	world.free()
	await process_frame
	check(not paused, "Fallback dialogue does not leave tree paused")

func run() -> void:
	await test_chapter_one()
	await test_chapter_two()
	await test_chapter_three()
	await test_explicit_fallback()
	print("CAST RESULT: %d checks, %d failures; %d rigged instances, %d missing-asset fallbacks" % [checks, failures, rigged_instances, fallback_instances])
	quit(0 if failures == 0 else 1)
