extends SceneTree
# WLD-02: check integrated Bethlehem hamlet, walkable lanes and decorative spring.
const MAP := preload("res://scenes/world/world_map.tscn")
const HAMLET := preload("res://scenes/world/landmarks/bethlehem_hamlet.tscn")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		push_error("FAIL: " + description)

func ray(world: Node3D, from: Vector3, to: Vector3) -> Dictionary:
	return world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))

func clear_route(world: Node3D, from: Vector2, to: Vector2) -> bool:
	return ray(world, Vector3(from.x, 0.65, from.y), Vector3(to.x, 0.65, to.y)).is_empty()

func nodes(node: Node, type_name: String) -> Array[Node]:
	var result: Array[Node] = []
	if node.is_class(type_name):
		result.append(node)
	for child in node.get_children():
		result.append_array(nodes(child, type_name))
	return result

func triangles(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	var count := 0
	for i in range(mesh.get_surface_count()):
		var arrays := mesh.surface_get_arrays(i)
		if arrays.size() <= Mesh.ARRAY_INDEX or arrays[Mesh.ARRAY_VERTEX] == null:
			continue
		var indices: Variant = arrays[Mesh.ARRAY_INDEX]
		count += int((indices.size() if indices != null and indices.size() > 0 else arrays[Mesh.ARRAY_VERTEX].size()) / 3.0)
	return count

func run() -> void:
	var world := MAP.instantiate() as Node3D
	root.add_child(world)
	await physics_frame
	await physics_frame
	var hamlet := world.get_node_or_null("Landmarks/BethlehemHamlet") as Node3D
	check(hamlet != null and hamlet.scene_file_path == HAMLET.resource_path, "Integrated reusable Bethlehem hamlet")
	check(hamlet != null and hamlet.global_position.is_equal_approx(Vector3(26, 0, 24)), "Hamlet located southeast of chapter's central paths")
	if hamlet == null:
		quit(1)
		return

	var houses := ["TerraceHouse", "NorthHouse", "EastHouse", "SouthHouse"]
	for name in houses:
		var house := hamlet.get_node_or_null(name) as Node3D
		check(house != null and house.get_node_or_null("StoneworkAndRoof") is MeshInstance3D, "%s has detailed stone facade, roof and door" % name)
		if house == null:
			continue
		var collision := house.get_node_or_null("HouseCollision") as StaticBody3D
		check(collision != null and collision.collision_layer == 1, "%s has world collision" % name)
		var center := house.global_position + Vector3.UP * 0.65
		var hit := ray(world, center + house.global_transform.basis * Vector3(0, 0, -6.0), center)
		check(hit.get("collider") == collision, "%s prevents player walking through wall" % name)

	check(nodes(hamlet, "StaticBody3D").size() == 4, "Only the four house footprints block movement")
	check(hamlet.has_node("LinenMarketAwning/FrameCanopyAndCeramics"), "Market awning and pottery distinguish village")
	check(hamlet.has_node("CourtyardWell/StoneRimAndDrawbeam"), "Stone well distinguishes village")
	check(hamlet.has_node("FootpathStonePaving"), "Western stone path connects enclosure to plaza")
	check(clear_route(world, Vector2(6.5, 25), Vector2(21, 19)), "Village entry to first NPC is walkable")
	check(clear_route(world, Vector2(21, 19), Vector2(28, 25)), "Both proposed NPC positions connected")
	check(clear_route(world, Vector2(28, 25), Vector2(31, 26)), "East courtyard walkable")
	check(clear_route(world, Vector2(28, 25), Vector2(25, 30)), "South courtyard walkable")
	for pos in [Vector2(21, 19), Vector2(28, 25)]:
		var hit := ray(world, Vector3(pos.x, 5, pos.y), Vector3(pos.x, -1, pos.y))
		check(not hit.is_empty() and absf((hit.get("position", Vector3.ONE) as Vector3).y) < 0.001, "NPC footprint has flat walkable ground at %s" % str(pos))

	var goals := [Vector2(0, 25), Vector2(0, -25), Vector2(-27, -4), Vector2(27, -6)]
	for i in range(goals.size()):
		check(clear_route(world, goals[i], goals[(i + 1) % goals.size()]), "Mandatory quest route %d remains clear" % i)
	var village_meshes := nodes(hamlet, "MeshInstance3D")
	var tri_count := 0
	for mesh in village_meshes:
		tri_count += triangles((mesh as MeshInstance3D).mesh)
	check(village_meshes.size() <= 15, "Village clustered into %d mesh drawables" % village_meshes.size())
	check(tri_count > 1000 and tri_count < 28000, "Village mobile geometry budget: %d triangles" % tri_count)

	var water := world.get_node("Landmarks/Water") as Node3D
	check(water.get_node("DeepWater").mesh is ArrayMesh, "Spring has authored irregular geometry")
	check(water.get_node("SandyBank").mesh is ArrayMesh, "Natural bank mesh present")
	check(water.get_node("Ripple8") is MeshInstance3D, "Spring has eight wave ribbons")
	check(water.get_node("Ripple1").mesh == water.get_node("Ripple8").mesh, "Spring wave ribbons share geometry")
	check(nodes(water, "CollisionObject3D").is_empty(), "Decorative water preserves walkable watering point")
	var ripple := water.get_node("Ripple1") as MeshInstance3D
	var before := ripple.position
	for i in range(30):
		await process_frame
	check(ripple.position.distance_to(before) > 0.002, "Spring waves animate over time")

	var other := HAMLET.instantiate() as Node3D
	root.add_child(other)
	await process_frame
	check(other.has_node("TerraceHouse/StoneworkAndRoof") and other.has_node("CourtyardWell"), "Hamlet scene can be independently instantiated")
	other.queue_free()
	world.queue_free()
	await process_frame
	print("VILLAGE RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
