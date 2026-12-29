extends SceneTree
## Sprint 24: David's three cosmetic life stages preserve gameplay/identity.
const PlayerScene := preload("res://scenes/player/player.tscn")
const Controls := preload("res://scripts/core/controls.gd")
const MODEL := "res://assets/models/quaternius/David_Prototype.glb"
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	print(("PASS: " if condition else "FAIL: ") + description)
	if not condition:
		failures += 1

func actor(stage: int, pos: Vector3) -> CharacterBody3D:
	var player := PlayerScene.instantiate() as CharacterBody3D
	player.life_stage = stage
	player.position = pos
	root.add_child(player)
	return player

func active_role(player: CharacterBody3D, role: String) -> StandardMaterial3D:
	for child in player.visual.model_driver.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			if material != null and material.resource_name.to_lower().begins_with(role):
				return material
	return null

func fallback_role(player: CharacterBody3D, role: String) -> StandardMaterial3D:
	var mesh := player.get_node("Visual/BodyRig/HeadPivot/SculptedHead") as MeshInstance3D
	for surface in mesh.mesh.get_surface_count():
		var material := mesh.get_active_material(surface) as StandardMaterial3D
		if material != null and material.resource_name.to_lower() == role:
			return material
	return null

func first_detail(player: CharacterBody3D, detail_name: String) -> Node3D:
	return player.visual.model_driver.find_child(detail_name, true, false) as Node3D

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func run() -> void:
	Controls.install()
	var model_hash := FileAccess.get_sha256(MODEL)
	var floor_body := StaticBody3D.new()
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(30, 0.2, 30)
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)
	floor_body.position.y = -0.1
	root.add_child(floor_body)
	var young := actor(0, Vector3(-3, 0.08, 0))
	var king := actor(1, Vector3(0, 0.08, 0))
	var elder := actor(2, Vector3(3, 0.08, 0))
	var young_hair := active_role(young, "mi_hair")
	var king_hair := active_role(king, "mi_hair")
	var elder_hair := active_role(elder, "mi_hair")
	var young_cloth := active_role(young, "mi_peasant")
	var king_cloth := active_role(king, "mi_peasant")
	var elder_cloth := active_role(elder, "mi_peasant")
	check(young.visual.life_stage == 0 and king.visual.life_stage == 1 and elder.visual.life_stage == 2, "Stage selected before ready reaches cosmetic rig")
	for player in [young, king, elder]:
		var driver: Node3D = player.visual.model_driver
		check(driver.is_active() and driver.current_clip() == &"Idle", "Stage %d preserves imported idle animation" % player.life_stage)
		check(driver.find_children("*", "Skeleton3D", true, false).size() == 1 and driver.find_children("*", "CollisionObject3D", true, false).is_empty(), "Stage %d retains original rig and no new gameplay collision" % player.life_stage)
		var capsule := player.get_node("Collision").shape as CapsuleShape3D
		check(is_equal_approx(capsule.height, 1.8) and is_equal_approx(capsule.radius, 0.38) and is_equal_approx(player.speed, 6.5), "Stage %d preserves capsule and speed" % player.life_stage)
	check(young_hair != null and elder_hair != null and young_cloth != null and king_cloth != null and elder_cloth != null, "All expected material roles remain available")
	if young_hair != null and king_hair != null and elder_hair != null and young_cloth != null and king_cloth != null and elder_cloth != null:
		check(young_hair.albedo_texture == king_hair.albedo_texture and elder_hair.albedo_texture != young_hair.albedo_texture, "Older David gains grey hair, young and king retain original hair")
		var young_pixel := young_hair.albedo_texture.get_image().get_pixel(32, 32)
		var old_pixel := elder_hair.albedo_texture.get_image().get_pixel(128, 128)
		check(old_pixel.get_luminance() > young_pixel.get_luminance() + 0.20 and absf(old_pixel.r - old_pixel.b) < 0.10, "Grey hairs actually brighten dark original albedo")
		check(young_cloth.albedo_texture != king_cloth.albedo_texture and king_cloth.albedo_texture != elder_cloth.albedo_texture, "Three distinct tunic appearances")
		check(young_cloth != king_cloth and king_cloth != elder_cloth and young_hair != elder_hair, "No cross-instance material alias")
		check(young_cloth.normal_texture == king_cloth.normal_texture and king_cloth.ao_texture == elder_cloth.ao_texture and young_hair.normal_texture == elder_hair.normal_texture, "Original normal and AO texture detail retained")
		var source := (load(MODEL) as PackedScene).instantiate()
		var original_hair := source.find_child("Eyebrows", true, false) as MeshInstance3D
		check(original_hair.mesh.surface_get_material(0).albedo_texture == young_hair.albedo_texture, "Imported GLB hair material not changed")
		var original_cloth := source.find_child("Male_Peasant_Body", true, false) as MeshInstance3D
		check(original_cloth.mesh.surface_get_material(0).albedo_texture == young_cloth.albedo_texture, "Imported GLB cloth material not changed")
		source.free()
	check(first_detail(young, "LifeStageCirclet") == null and first_detail(young, "LifeStageBelt") == null, "Young David retains untouched shepherd silhouette")
	for player in [king, elder]:
		var circlet := first_detail(player, "LifeStageCircletAttachment") as BoneAttachment3D
		var belt := first_detail(player, "LifeStageBeltAttachment") as BoneAttachment3D
		check(circlet != null and belt != null and circlet.bone_name == "Head" and belt.bone_name == "spine_01", "Stage %d royal details are attached to correct bones" % player.life_stage)
		if circlet != null:
			# The driver's manually advanced animation and Skeleton3D's deferred
			# update can land on different frames in CI. Isolate the actor, let
			# the attachment settle, then drive actual walk animation over
			# several poses and verify both motion and bone alignment.
			player.set_physics_process(false)
			var skeleton := circlet.get_parent() as Skeleton3D
			var index := skeleton.find_bone("Head")
			await process_frame
			await process_frame
			var before := circlet.transform
			var moved := false
			var aligned := true
			for i in 5:
				player.visual.update_pose(0.17, 4.0, player.speed)
				await process_frame
				await process_frame
				moved = moved or not before.is_equal_approx(circlet.transform)
				aligned = aligned and circlet.transform.is_equal_approx(skeleton.get_bone_global_pose(index))
			check(moved and aligned, "Circlet follows animated head")
			player.set_physics_process(true)
	await frames(12)
	var before_pos := elder.global_position
	Input.action_press("move_forward")
	await frames(12)
	Input.action_release("move_forward")
	check(elder.global_position.z < before_pos.z - 0.4 and elder.is_on_floor(), "Elder retains actual movement and ground collisions")
	check(elder.visual.model_driver.current_clip() in [&"Walk", &"Jog_Fwd"], "Elder retains locomotion animation")
	elder.visual.model_driver.model_scene = null
	check(not elder.visual.model_driver.rebuild(), "Invalid/missing model safely selects procedural fallback")
	elder.visual.update_pose(0.1, 0.0, elder.speed)
	check(elder.visual.body.visible and not elder.visual.model_driver.visible, "Fallback is visible")
	var old_hair := fallback_role(elder, "hair")
	var young_fallback := fallback_role(young, "hair")
	check(old_hair != null and young_fallback != null and old_hair.albedo_color.get_luminance() > young_fallback.albedo_color.get_luminance() + 0.20, "Fallback elder maintains clearly grey hair independently")
	check(elder.visual.head.has_node("LifeStageCirclet"), "Fallback retains royal detail")
	elder.visual.model_driver.model_scene = load(MODEL)
	check(elder.visual.model_driver.rebuild(), "Approved visual can rebuild from unmodified model")
	elder.visual.update_pose(0.1, 0.0, elder.speed)
	check(first_detail(elder, "LifeStageCircletAttachment") != null and not elder.visual.body.visible, "Rebuild restores correct elder styling and hides fallback")
	elder.visual.set_life_stage(0)
	check(first_detail(elder, "LifeStageCircletAttachment") == null and active_role(elder, "mi_hair").albedo_texture == young_hair.albedo_texture, "Switching back to young restores original materials and removes royal details")
	check(model_hash == FileAccess.get_sha256(MODEL), "Source GLB file checksum unchanged")
	young.queue_free()
	king.queue_free()
	elder.queue_free()
	floor_body.queue_free()
	await process_frame
	print("S24 DAVID RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
