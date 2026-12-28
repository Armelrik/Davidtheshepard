extends SceneTree
# Sprint 14: confirm everyday-life props remain visual, mobile-sized, and pause-safe.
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

func collect(node: Node, type_name: String) -> Array[Node]:
	var result: Array[Node] = []
	if node.is_class(type_name):
		result.append(node)
	for child in node.get_children():
		result.append_array(collect(child, type_name))
	return result

func run() -> void:
	var hamlet := HAMLET.instantiate() as Node3D
	root.add_child(hamlet)
	var terrace := hamlet.get_node_or_null("TerraceHouse/TerraceDailyLife") as Node3D
	var market := hamlet.get_node_or_null("LinenMarketAwning/WovenBasketsAndProduce") as MeshInstance3D
	check(terrace != null, "House has a rooftop everyday-life scene")
	check(market != null, "Market has baskets of produce")
	if terrace == null or market == null:
		quit(1)
		return
	check(terrace.position.y > 2.97 and terrace.position.y < 3.02, "Terrace props sit above roof slab")
	check(collect(terrace, "CollisionObject3D").is_empty(), "No collision added to rooftop activity")
	check(collect(hamlet.get_node("LinenMarketAwning"), "CollisionObject3D").is_empty(), "No collision added at market")
	check(collect(hamlet, "StaticBody3D").size() == 4, "Original house-only collision contract")
	var panel_1 := terrace.get_node("LinenPanel1") as Node3D
	var panel_2 := terrace.get_node("LinenPanel2") as Node3D
	var mesh_count := 0
	var triangle_count := 0
	var overall: Array[Node] = collect(terrace, "MeshInstance3D")
	overall.append(market)
	for node in overall:
		var mesh := node as MeshInstance3D
		mesh_count += 1
		check(mesh.mesh is ArrayMesh, "%s is original baked geometry" % mesh.name)
		var data := mesh.mesh.surface_get_arrays(0)
		var positions: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
		check(positions.size() >= 3 and positions.size() == colors.size(), "%s has per-vertex color" % mesh.name)
		triangle_count += positions.size() / 3
		var footprint_ok := true
		for pos in positions:
			var local := mesh.position + pos
			# Convert cloth coordinates to parent rooftop or keep market local.
			if mesh.get_parent() == panel_1 or mesh.get_parent() == panel_2:
				local = (mesh.get_parent() as Node3D).position + local
			if mesh == market:
				footprint_ok = footprint_ok and absf(local.x) <= 1.76 and absf(local.z) <= 1.22 and local.y >= 0.0
			else:
				footprint_ok = footprint_ok and absf(local.x) < 2.65 and absf(local.z) < 2.0 and local.y >= 0.0
		check(footprint_ok, "%s stays within established footprint" % mesh.name)
	check(mesh_count == 4, "Four additional mesh drawables only")
	check(triangle_count > 100 and triangle_count < 2000, "New low-poly detail budget: %d triangles" % triangle_count)
	var initial := panel_1.rotation.x
	for i in range(24):
		await process_frame
	check(absf(panel_1.rotation.x - initial) > 0.005, "Linen sways in wind")
	check(absf(panel_1.rotation.x - panel_2.rotation.x) > 0.005, "Panels have independent wind phases")
	check(absf(panel_1.rotation.x) <= 0.076 and absf(panel_2.rotation.x) <= 0.076, "Linen wind motion remains subtle and bounded")
	check(panel_1.position == Vector3(-0.88, 1.46, -0.75) and panel_2.position == Vector3(0.54, 1.46, -0.75), "Cloth pivots remain anchored to drying line")
	paused = true
	var still := panel_1.rotation.x
	for i in range(12):
		await process_frame
	check(is_equal_approx(still, panel_1.rotation.x), "Wind animation obeys tree pause")
	paused = false
	for i in range(12):
		await process_frame
	check(not is_equal_approx(still, panel_1.rotation.x), "Wind animation resumes with gameplay")
	hamlet.free()
	await process_frame
	print("VILLAGE DAILY LIFE RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
