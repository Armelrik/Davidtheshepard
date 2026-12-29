extends SceneTree
## Distinct late-story cast: the same approved assets, local garment materials,
## no changes to interaction or placement. Detached chapters don't touch save.
const Villager := preload("res://scenes/npc/villager.tscn")
const Dialogue := preload("res://resources/dialogues/dialogue_data.gd")
const Style := preload("res://scripts/narrative/npc_cast_style.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
	print(("PASS: " if condition else "FAIL: ") + label)

func _fixture(id: StringName, speaker: String, rigged := true, custom: PackedScene = null) -> Node3D:
	var npc := Villager.instantiate()
	var data := Dialogue.new()
	data.dialogue_id = id
	data.speaker_name = speaker
	npc.dialogue_resource = data
	npc.position = Vector3(2, 0, 3)
	npc.use_character_model = rigged
	npc.visual_override = custom
	root.add_child(npc)
	return npc

func _fabric(npc: Node3D) -> StandardMaterial3D:
	for item in npc.get_node("Visual").find_children("*", "MeshInstance3D", true, false):
		var mesh := item as MeshInstance3D
		if String(mesh.name).to_lower().ends_with("_body") and mesh.mesh != null:
			for i in range(mesh.mesh.get_surface_count()):
				var base := mesh.mesh.surface_get_material(i) as StandardMaterial3D
				if base != null and base.resource_name.to_lower().begins_with("mi_peasant"):
					return mesh.get_active_material(i) as StandardMaterial3D
	return null

func _assert_actor(npc: Node3D, role: StringName, file: String, position: Vector3, clasp := false) -> void:
	var label := String(role)
	check(npc.character_role() == role and npc.character_model_path() == Style.MODELS + file + ".glb", label + ": role and expected cast path")
	check(npc.position.is_equal_approx(position), label + ": gameplay position unchanged")
	var visual := npc.get_node("Visual")
	check(visual.find_children("*", "CollisionObject3D", true, false).is_empty(), label + ": no new colliders")
	check(npc.has_rigged_visual(), label + ": imported rig active")
	if not npc.has_rigged_visual():
		return
	check(visual.find_children("*", "Skeleton3D", true, false).size() == 1, label + ": one existing rig")
	check(npc.rigged_clip() == &"Idle", label + ": starts in Idle")
	var clips := visual.find_children("*", "AnimationPlayer", true, false)
	check(clips.size() == 1 and clips[0].has_animation(&"Walk"), label + ": Walk remains available")
	var attachments := visual.find_children(Style.CLASP_NAME, "BoneAttachment3D", true, false)
	check(attachments.size() == int(clasp), label + ": optional royal clasp only")
	if clasp and attachments.size() == 1:
		check(attachments[0].bone_name == &"spine_03", label + ": clasp follows existing chest bone")
	var cloth_count := 0
	var untouched_count := 0
	var materials_valid := true
	for item in visual.find_children("*", "MeshInstance3D", true, false):
		var mesh := item as MeshInstance3D
		var part := String(mesh.name).to_lower()
		if mesh.mesh == null:
			continue
		for i in range(mesh.mesh.get_surface_count()):
			var base := mesh.mesh.surface_get_material(i) as StandardMaterial3D
			var active := mesh.get_active_material(i) as StandardMaterial3D
			if base == null or active == null:
				continue
			if (part.ends_with("_body") or part.ends_with("_arms")) and base.resource_name.to_lower().begins_with("mi_peasant"):
				cloth_count += 1
				materials_valid = materials_valid and active.albedo_color.is_equal_approx(base.albedo_color * Style.fabric_tint(role)) and active.albedo_texture == base.albedo_texture
			else:
				untouched_count += 1
				materials_valid = materials_valid and active.albedo_color.is_equal_approx(base.albedo_color)
	check(materials_valid and cloth_count > 0 and untouched_count > 0, label + ": only garment surfaces tinted, original textures kept")

func _chapter(file: String) -> Node3D:
	var chapter: Node3D = load("res://scenes/world/chapter_" + file + ".tscn").instantiate()
	root.add_child(chapter)
	return chapter

func run() -> void:
	var c := _chapter("four")
	var saul: Node3D = c.targets[2]
	_assert_actor(saul, &"saul", "Isaie", Vector3(0,0,-10), true)
	_assert_actor(c.targets[0], &"steward", "Villager", Vector3(-5,0,9))
	var first_saul := _fabric(saul)
	var first_color := first_saul.albedo_color if first_saul != null else Color.WHITE
	c.free()
	c = _chapter("seven")
	_assert_actor(c.king, &"saul", "Isaie", Vector3(12,0,-6), true)
	_assert_actor(c.guide, &"guide", "Villager", Vector3(0,0,14))
	_assert_actor(c.companion, &"companion", "Villager", Vector3(0,0,-11))
	var second_saul := _fabric(c.king)
	check(second_saul != null and first_saul != second_saul and second_saul.albedo_color.is_equal_approx(first_color), "Saül replay preserves appearance without sharing actor materials")
	c.free()
	c = _chapter("six")
	_assert_actor(c.jonathan, &"jonathan", "Brother", Vector3(-3,0,13))
	_assert_actor(c.worker, &"court_worker", "Villager", Vector3(3.6,0,-1.2))
	c.free()
	c = _chapter("eight")
	_assert_actor(c.elder, &"elder", "Isaie", Vector3(0,0,12))
	_assert_actor(c.grain_resident, &"grain_resident", "Villageoise", Vector3(-10,0,3))
	_assert_actor(c.water_resident, &"water_resident", "Villager", Vector3(10,0,3))
	c.free()
	c = _chapter("ten")
	_assert_actor(c.nathan, &"nathan", "Samuel", Vector3(0,0,9))
	c.free()
	c = _chapter("twelve")
	_assert_actor(c.solomon, &"solomon", "Brother", Vector3(0,0,9), true)
	c.free()
	var a := _fixture(&"saul_call", "Localized name")
	var b := _fixture(&"king_recognition", "Localized name")
	_assert_actor(a, &"saul", "Isaie", Vector3(2,0,3), true)
	_assert_actor(b, &"elder", "Isaie", Vector3(2,0,3))
	var am := _fabric(a)
	var bm := _fabric(b)
	check(am != null and bm != null and am != bm and not am.albedo_color.is_equal_approx(bm.albedo_color), "Same source rig, distinct garment palette and actor-local resources")
	if am != null and bm != null:
		var elder_color := bm.albedo_color
		am.albedo_color = Color.RED
		check(bm.albedo_color.is_equal_approx(elder_color), "Editing one actor material cannot tint another")
		a.dialogue_resource.dialogue_id = &"nathan_visit"
		a.dialogue_resource.speaker_name = "Nathan"
		check(a.character_role() == &"saul" and a.character_model_path().ends_with("Isaie.glb"), "Runtime dialogue changes cannot recast the actor")
		Style.apply(a._rigged._mount, a.character_role())
		var reapplied := _fabric(a)
		check(reapplied != null and reapplied.albedo_color.is_equal_approx(first_color) and a.find_children(Style.CLASP_NAME, "BoneAttachment3D", true, false).size() == 1, "Visual tailoring is idempotent and restores authored tint")
	a.free()
	b.free()
	for legacy in [[&"jesse_greeting", "Isaï", "Isaie"], [&"samuel_call", "Samuel", "Samuel"], [&"brother_greeting", "Un frère", "Brother"], [&"artisan_greeting", "L’artisan", "Villager"], [&"generic", "La villageoise", "Villageoise"]]:
		var npc := _fixture(legacy[0], legacy[1])
		check(npc.character_model_path() == Style.MODELS + legacy[2] + ".glb", legacy[1] + ": original model path retained")
		check(Style.fabric_tint(npc.character_role()) == Color.WHITE, legacy[1] + ": old material palette retained")
		npc.free()
	var fallback := _fixture(&"nathan_visit", "Nathan", false)
	check(not fallback.has_rigged_visual() and fallback._arms.size() == 2 and fallback._feet.size() == 2, "Late-story fallback remains procedural and animated")
	fallback.free()
	var custom := PackedScene.new()
	var authored := Node3D.new()
	authored.name = "AuthoredOverride"
	custom.pack(authored)
	authored.free()
	var override := _fixture(&"solomon_meet", "Salomon", true, custom)
	check(not override.has_rigged_visual() and override.get_node_or_null("Visual/AuthoredOverride") != null and override.find_children(Style.CLASP_NAME, "BoneAttachment3D", true, false).is_empty(), "Custom authored scene bypasses rig and styling")
	override.free()
	await process_frame
	print("Sprint24 cast: %d checks, %d failures" % [checks, failures])
	quit(failures)
