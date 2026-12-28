extends SceneTree
## S13: neutral pen visual and bounded deterministic grass wind; no physics edits.
const MAP := preload("res://scenes/world/world_map.tscn")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func collider_count(node: Node) -> int:
	var total := 1 if node is CollisionObject3D else 0
	for child in node.get_children():
		total += collider_count(child)
	return total

func run() -> void:
	var world := MAP.instantiate() as Node3D
	var before := collider_count(world)
	root.add_child(world)
	var decor: Node3D = world.get_node("LandscapeDetail")
	decor.set_process(false)
	var pen := world.get_node("Landmarks/Pen") as Node3D
	var earth := pen.get_node("WarmEarth") as MeshInstance3D
	check(pen.position == Vector3(0,0,25), "Pen objective unchanged")
	check(earth.mesh is ArrayMesh and not pen.get_node("InnerEarth").visible, "Single runtime pen clearing replaces two saturated disks")
	check(earth.material_override.vertex_color_use_as_albedo, "Clearing uses vertex-color blend")
	var mesh_data: Array = earth.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = mesh_data[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = mesh_data[Mesh.ARRAY_COLOR]
	check(vertices.size() == 840 and colors.size() == vertices.size(), "280-triangle lightweight clearing")
	var flat := true
	var neutral := true
	var varied := false
	for i in range(vertices.size()):
		flat = flat and is_equal_approx(vertices[i].y, 0.026)
		neutral = neutral and colors[i].r-colors[i].b < 0.18
		varied = varied or not colors[i].is_equal_approx(colors[0])
	check(flat and neutral and varied, "Neutral varied flat earth without geometry hazards")
	check(collider_count(world) == before + 4, "Only known existing hamlet runtime collisions")
	var nodes: Array[Node3D] = decor._wind_nodes
	var rests: Array[Basis] = decor._wind_rest
	check(nodes.size() > 0 and nodes.size() <= decor.WIND_LIMIT, "Wind bounded to visible foliage")
	var origins: Array[Vector3] = []
	for n in nodes:
		origins.append(n.position)
		check(collider_count(n) == 0, "Wind target is cosmetic only")
	decor._wind_phase = 0.0
	decor._process(0.5)
	var first: Array[Basis] = []
	var moved := false
	for i in range(nodes.size()):
		first.append(nodes[i].basis)
		moved = moved or not nodes[i].basis.is_equal_approx(rests[i])
	decor._wind_phase = 0.0
	decor._process(0.5)
	var stable := true
	var fixed := true
	var bounded := true
	for i in range(nodes.size()):
		stable = stable and first[i].is_equal_approx(nodes[i].basis)
		fixed = fixed and nodes[i].position == origins[i]
		var angle := nodes[i].basis.orthonormalized().get_rotation_quaternion().angle_to(rests[i].orthonormalized().get_rotation_quaternion())
		bounded = bounded and angle <= decor.WIND_TILT + 0.001
	check(moved and stable, "Same wind time gives same nonzero movement")
	check(fixed and bounded, "Roots stay planted; rotation is subtle")
	paused = true
	decor._process(0.5)
	check(nodes[0].basis.is_equal_approx(first[0]), "No wind motion during pause")
	paused = false
	world.free()
	print("WORLD SOFT DETAIL RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
