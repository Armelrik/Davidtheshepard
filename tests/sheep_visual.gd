extends SceneTree
## Original art rig tests: mesh reuse, geometry integrity, movement-only poses.

var failures := 0
var checks := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var scene := preload("res://scenes/animals/sheep.tscn")
	var flock: Array = []
	for id in range(10):
		var animal: CharacterBody3D = scene.instantiate()
		animal.sheep_id = id
		root.add_child(animal)
		animal.set_physics_process(false)
		flock.append(animal)
	var first: Node3D = flock[0].visual
	var second: Node3D = flock[1].visual
	var fourth: Node3D = flock[3].visual
	check(first.get_child_count() == 7, "Exactly six mesh art parts plus marker")
	var body: MeshInstance3D = first.get_node("Fleece")
	var head: MeshInstance3D = first.get_node("Head")
	var alternate: MeshInstance3D = second.get_node("Fleece")
	var same: MeshInstance3D = fourth.get_node("Fleece")
	check(body.mesh == same.mesh and body.mesh != alternate.mesh, "Meshes shared per fleece variant; variant styles are distinct")
	var triangles := 0
	var normals_ok := true
	for i in range(6):
		var part: MeshInstance3D = first.get_child(i)
		var mesh: ArrayMesh = part.mesh
		check(mesh.get_surface_count() == 1, "One material surface for part " + str(i))
		var arrays := mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		triangles += indices.size() / 3
		for j in range(0, indices.size(), 3):
			var k := indices[j]
			var cross := (vertices[indices[j+1]] - vertices[k]).cross(vertices[indices[j+2]] - vertices[k])
			normals_ok = normals_ok and cross.dot(normals[k]) < 0.00001
		normals_ok = normals_ok and vertices.size() == normals.size() and vertices.size() == colors.size()
	check(normals_ok, "Vertex colour and normal arrays match; all triangle winding agrees with Godot clockwise front faces")
	check(triangles < 2800, "Mesh triangle budget: " + str(triangles) + " triangles per sheep")
	var old_leg: float = first.get_child(2).rotation.x
	for i in range(24):
		first.update_pose(1.0/60.0, 3.2, true)
	check(absf(first.get_child(2).rotation.x - old_leg) > 0.005, "Stride animates legs using actual movement")
	var minimum_nose_y := INF
	for i in range(500):
		first.update_pose(1.0/60.0, 0.0, false)
		var nose_in_rig: Vector3 = head.transform * Vector3(0, -0.082, -0.504)
		minimum_nose_y = minf(minimum_nose_y, nose_in_rig.y)
	check(absf(first.get_child(2).rotation.x) < 0.001, "Leg pose settles at idle")
	check(minimum_nose_y > 0.03 and minimum_nose_y < 0.25, "Grazing lowers nose toward ground without clipping (%.3f m)" % minimum_nose_y)
	for i in range(90):
		first.update_pose(1.0/60.0, 0.0, true)
	check(absf(head.rotation.x) < 0.001 and head.position.y > 0.75, "Recruited resting sheep lift gaze")
	check(flock[9].lost_marker.visible and not flock[0].lost_marker.visible, "Only lost sheep marker initially visible")
	flock[9].recruit(flock[0])
	check(not flock[9].lost_marker.visible, "Recruitment hides marker")
	for animal in flock:
		animal.queue_free()
	await process_frame
	print("MESH RESULT: ", checks, " checks, ", failures, " failures")
	quit(0 if failures == 0 else 1)
