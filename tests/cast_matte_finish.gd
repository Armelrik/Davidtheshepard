extends SceneTree
## Sprint 16: the approved cast receives per-instance matte overrides without
## altering imported textures, animations, collision or other scenes.
const Driver := preload("res://scripts/player/rigged_visual_driver.gd")
const NpcDriver := preload("res://scripts/narrative/npc_rigged_visual.gd")
const CAST := "res://assets/models/quaternius/"
const MODELS := ["David_Prototype", "Isaie", "Samuel", "Brother", "Villager", "Villageoise"]
var checks := 0
var failures := 0
var held_materials: Array[Material] = []

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func spawn_driver(pack: PackedScene, where: Vector3, npc: bool = false) -> Node3D:
	var driver: Node3D = NpcDriver.new() if npc else Driver.new()
	driver.model_scene = pack
	driver.idle_animation = &"Idle"
	driver.walk_animation = &"Walk"
	driver.run_animation = &"Jog_Fwd"
	driver.call_animation = &"Interact"
	driver.position = where
	root.add_child(driver)
	for child in driver.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		for i in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(i)
			if material != null:
				held_materials.append(material)
	return driver

func find_role(model: Node, role_prefix: String) -> StandardMaterial3D:
	for child in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.get_active_material(i) as StandardMaterial3D
			if mat != null and mat.resource_name.to_lower().begins_with(role_prefix):
				return mat
	return null

func check_finish(driver: Node3D, model_name: String) -> void:
	var overrides := 0
	var eyes := 0
	var complete := true
	var albedo_preserved := true
	var no_source_mutation := true
	for child in driver.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		for i in mesh.mesh.get_surface_count():
			var original := mesh.mesh.surface_get_material(i) as StandardMaterial3D
			var active := mesh.get_active_material(i) as StandardMaterial3D
			if original == null or active == null:
				complete = false
				continue
			var role := original.resource_name.to_lower()
			if role.begins_with("mi_eyes"):
				eyes += 1
				complete = complete and active == original and mesh.get_surface_override_material(i) == null
				continue
			overrides += 1
			complete = complete and active != original and active.metallic == 0.0 and active.metallic_texture == null and active.roughness_texture == null and active.roughness >= 0.85 and active.metallic_specular <= 0.23
			albedo_preserved = albedo_preserved and active.albedo_texture == original.albedo_texture and active.albedo_color == original.albedo_color and active.normal_texture == original.normal_texture and active.ao_texture == original.ao_texture
			no_source_mutation = no_source_mutation and is_equal_approx(original.metallic_specular, 0.5)
	check(driver.is_active() and driver.current_clip() == &"Idle", model_name + " activates existing Idle clip")
	check(overrides > 0 and eyes > 0 and complete, model_name + " matte finish with eyes unchanged")
	check(albedo_preserved, model_name + " original surface color and detailed textures preserved")
	check(no_source_mutation, model_name + " imported materials stay untouched")
	check(driver.find_children("*", "Skeleton3D", true, false).size() == 1 and driver.find_children("*", "CollisionObject3D", true, false).is_empty(), model_name + " original rig retained; no gameplay collider")
	driver.update_pose(0.1, 1.0, 6.5)
	check(driver.current_clip() == &"Walk", model_name + " existing Walk clip still available")

func run() -> void:
	for model_name in MODELS:
		var pack := load(CAST + model_name + ".glb") as PackedScene
		check(pack != null, model_name + " approved asset exists")
		if pack == null:
			continue
		var driver := spawn_driver(pack, Vector3.ZERO)
		check_finish(driver, model_name)
		await process_frame
		driver.queue_free()
		await process_frame
	var pack := load(CAST + "David_Prototype.glb") as PackedScene
	var a := spawn_driver(pack, Vector3.ZERO)
	var b := spawn_driver(pack, Vector3(3, 0, 0))
	var a_cloth := find_role(a, "mi_peasant")
	var b_cloth := find_role(b, "mi_peasant")
	check(a_cloth != null and b_cloth != null and a_cloth != b_cloth, "Independent cloth overrides per actor")
	if a_cloth != null and b_cloth != null:
		var b_rough := b_cloth.roughness
		a_cloth.roughness = 0.15
		check(is_equal_approx(b_rough, b_cloth.roughness) and is_equal_approx(b_cloth.roughness, 0.94), "Editing one instance cannot change another")
		check(a.rebuild() and is_equal_approx(find_role(a, "mi_peasant").roughness, 0.94), "Rebuilding restores original matte finish")
	await process_frame
	a.queue_free()
	b.queue_free()
	await process_frame
	var npc_pack := load(CAST + "Villageoise.glb") as PackedScene
	var npc_a := spawn_driver(npc_pack, Vector3(17, 0, 23), true)
	var npc_b := spawn_driver(npc_pack, Vector3(23, 0, 31), true)
	var initial: float = npc_a._animation.current_animation_position
	check(npc_a.current_clip() == &"Idle" and npc_b.current_clip() == &"Idle" and not is_equal_approx(initial, npc_b._animation.current_animation_position), "Same NPC model has distinct idle timing at different locations")
	check(npc_a.rebuild() and is_equal_approx(initial, npc_a._animation.current_animation_position), "Idle phase is stable on rebuild at same position")
	check(npc_a.position == Vector3(17, 0, 23) and npc_b.position == Vector3(23, 0, 31), "Idle timing does not move NPC roots")
	await process_frame
	npc_a.queue_free()
	npc_b.queue_free()
	await process_frame
	print("CAST MATTE FINISH RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
