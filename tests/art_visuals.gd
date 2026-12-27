extends SceneTree
## Functional geometry budget and art integration checks; not a visual quality test.
const Chapter := preload("res://scenes/world/chapter_one.tscn")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		failures += 1

func nodes_of_type(node: Node, type_name: String) -> Array[Node]:
	var result: Array[Node] = []
	if node.is_class(type_name):
		result.append(node)
	for child in node.get_children():
		result.append_array(nodes_of_type(child, type_name))
	return result

func triangles(mesh: Mesh) -> int:
	var count := 0
	if mesh == null:
		return 0
	for i in range(mesh.get_surface_count()):
		var arrays := mesh.surface_get_arrays(i)
		if arrays.size() <= Mesh.ARRAY_INDEX or arrays[Mesh.ARRAY_VERTEX] == null:
			continue
		var indices: Variant = arrays[Mesh.ARRAY_INDEX]
		count += int((indices.size() if indices != null and indices.size() > 0 else arrays[Mesh.ARRAY_VERTEX].size()) / 3.0)
	return count

func run() -> void:
	var chapter := Chapter.instantiate()
	root.add_child(chapter)
	await physics_frame
	await physics_frame
	var david: Node3D = chapter.player.visual
	var david_meshes := nodes_of_type(david, "MeshInstance3D")
	check(david_meshes.size() >= 4, "David has articulated 3D surfaces")
	check(nodes_of_type(david, "CollisionObject3D").is_empty(), "Art rig has no physics bodies")
	var david_triangles := 0
	for node in david_meshes:
		david_triangles += triangles((node as MeshInstance3D).mesh)
	check(david_triangles > 500 and david_triangles < 40000, "David triangle budget: %d" % david_triangles)
	var flock_triangles := 0
	for sheep in chapter.sheep:
		var meshes := nodes_of_type(sheep.visual, "MeshInstance3D")
		var sheep_triangles := 0
		for node in meshes:
			sheep_triangles += triangles((node as MeshInstance3D).mesh)
		flock_triangles += sheep_triangles
		check(meshes.size() >= 5 and sheep_triangles > 600 and sheep_triangles < 10000, "Sheep %d visual budget: %d triangles, %d drawables" % [sheep.sheep_id, sheep_triangles, meshes.size()])
		check(nodes_of_type(sheep.visual, "CollisionObject3D").is_empty(), "Sheep %d art rig has no physics bodies" % sheep.sheep_id)
	check(flock_triangles < 95000, "Whole flock triangle budget: %d" % flock_triangles)
	var world := chapter.get_node("WorldMap")
	var world_meshes := nodes_of_type(world, "MeshInstance3D")
	var world_multi := nodes_of_type(world, "MultiMeshInstance3D")
	var world_triangles := 0
	for node in world_meshes:
		world_triangles += triangles((node as MeshInstance3D).mesh)
	for node in world_multi:
		var multi: MultiMesh = (node as MultiMeshInstance3D).multimesh
		if multi != null:
			world_triangles += triangles(multi.mesh) * multi.instance_count
	check(world_triangles > 1000 and world_triangles < 250000, "World visual triangle budget: %d" % world_triangles)
	print("ART GEOMETRY: David %d / Flock %d / World %d triangles" % [david_triangles, flock_triangles, world_triangles])
	chapter.queue_free()
	await process_frame
	print("ART RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
