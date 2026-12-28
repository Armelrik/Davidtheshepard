extends SceneTree
## Sprint 12: ambient motion remains deterministic, bounded and cosmetic.
const SheepScene := preload("res://scenes/animals/sheep.tscn")
const Visual := preload("res://scripts/animals/sheep_visual.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func create_sheep(id: int) -> CharacterBody3D:
	var sheep := SheepScene.instantiate() as CharacterBody3D
	sheep.sheep_id = id
	root.add_child(sheep)
	sheep.set_physics_process(false)
	return sheep

func pose_signature(v: Node3D) -> Array[Transform3D]:
	var transforms: Array[Transform3D] = []
	for path in ["Fleece", "Fleece/Tail", "Head", "Head/EarLeft", "Head/EarRight"]:
		transforms.append(v.get_node(path).transform)
	return transforms

func art_parts(v: Node3D) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	for part in v.get_children():
		if part is MeshInstance3D and part.mesh is ArrayMesh:
			result.append(part)
			for child in part.get_children():
				if child is MeshInstance3D:
					result.append(child)
	return result

func run() -> void:
	var animal := create_sheep(0)
	var twin := create_sheep(0)
	var different := create_sheep(3)
	var vis: Node3D = animal.visual
	var body := vis.get_node("Fleece") as MeshInstance3D
	var head := vis.get_node("Head") as MeshInstance3D
	var left := head.get_node("EarLeft") as MeshInstance3D
	var right := head.get_node("EarRight") as MeshInstance3D
	var tail := body.get_node("Tail") as MeshInstance3D
	check(vis.get_child_count() == 7 and head.get_child_count() == 2 and body.get_child_count() == 1, "Nested ear and tail pivots preserve original rig root contract")
	check(left.mesh == different.visual.get_node("Head/EarLeft").mesh and tail.mesh == different.visual.get_node("Fleece/Tail").mesh, "Split meshes remain shared by fleece variant")
	var parts := art_parts(vis)
	var triangles := 0
	var topology_ok := true
	for part in parts:
		var mesh := part.mesh as ArrayMesh
		topology_ok = topology_ok and mesh.get_surface_count() == 1
		var data := mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		triangles += indices.size() / 3
		for j in range(0, indices.size(), 3):
			var k := indices[j]
			topology_ok = topology_ok and (vertices[indices[j+1]] - vertices[k]).cross(vertices[indices[j+2]] - vertices[k]).dot(normals[k]) < 0.00001
	check(parts.size() == 9 and triangles == 2116 and topology_ok, "Nine single-surface parts, unchanged small topology budget (%d triangles), valid winding" % triangles)
	var soft_colors := true
	for color in Visual.FLEECE:
		soft_colors = soft_colors and color.get_luminance() > 0.55 and color.r - color.b < 0.065
	check(soft_colors, "Cream fleece variants stay bright and nearly neutral")
	var before := animal.transform
	var collider := animal.get_node("Collision") as CollisionShape3D
	var collision_before := collider.transform
	var shape_before := collider.shape
	var marker_before: Transform3D = animal.lost_marker.transform
	var low_breath := INF
	var high_breath := -INF
	var low_yaw := INF
	var high_yaw := -INF
	var max_left := 0.0
	var max_right := 0.0
	var max_tail := 0.0
	var deterministic := true
	var varies := false
	var asymmetric := false
	var bounded := true
	for i in range(600):
		for v in [vis, twin.visual, different.visual]:
			v.update_pose(1.0 / 60.0, 0.0, true)
		deterministic = deterministic and pose_signature(vis) == pose_signature(twin.visual)
		varies = varies or pose_signature(vis) != pose_signature(different.visual)
		asymmetric = asymmetric or absf(left.rotation.z + right.rotation.z) > 0.10
		low_breath = minf(low_breath, body.scale.x)
		high_breath = maxf(high_breath, body.scale.x)
		low_yaw = minf(low_yaw, head.rotation.y)
		high_yaw = maxf(high_yaw, head.rotation.y)
		max_left = maxf(max_left, absf(left.rotation.z))
		max_right = maxf(max_right, absf(right.rotation.z))
		max_tail = maxf(max_tail, absf(tail.rotation.y))
		bounded = bounded and body.scale.y == 1.0 and body.scale.x >= 1.0 - 0.0001 and body.scale.x <= 1.023 and absf(head.rotation.y) <= 0.131
	check(deterministic and varies, "Same ID and timestep repeat exactly, other IDs have distinct phases")
	check(asymmetric and max_left > 0.12 and max_right > 0.12 and max_left < 0.23 and max_right < 0.23, "Individual subtle ear flicks, bounded and asynchronous")
	check(max_tail > 0.09 and max_tail <= 0.101, "Slow tail sway stays within 6 degrees at idle")
	check(high_breath - low_breath > 0.020 and high_yaw - low_yaw > 0.22 and bounded, "Breathing and head gaze animate gently with bounded torso width and gaze")
	check(vis.care_pose() == &"idle" and head.rotation.x == 0.0, "Idle care pose and pitch unaffected")
	for i in range(100):
		vis.update_pose(1.0 / 60.0, 3.2, true)
	check(vis.care_pose() == &"walk" and absf(head.rotation.y) < 0.001 and body.scale.x < 1.011, "Real movement suppresses ambient gaze and reduces breathing amplitude")
	var signature := pose_signature(vis)
	vis.update_pose(0.0, 0.0, false)
	vis.update_pose(-1.0, 0.0, false)
	vis.update_pose(1.0, NAN, false)
	check(signature == pose_signature(vis) and vis.care_pose() == &"walk", "Invalid input leaves all cosmetic state untouched")
	check(animal.transform == before and animal.velocity == Vector3.ZERO and not animal.following, "Animation never moves or recruits physical sheep")
	check(collider.transform == collision_before and collider.shape == shape_before and animal.lost_marker.transform == marker_before, "Collision and lost marker untouched by ambient movement")
	animal.queue_free()
	twin.queue_free()
	different.queue_free()
	await process_frame
	print("SHEEP LIFE RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
