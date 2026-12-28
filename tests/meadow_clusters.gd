extends SceneTree
## S16 art-only limestone and sage clusters: deterministic batches and preserved routes.
const MAP := preload("res://scenes/world/world_map.tscn")
const DETAIL := preload("res://scripts/world/landscape_detail.gd")
const MEADOW := preload("res://scripts/world/meadow_clusters.gd")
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
	var count := 1 if node is CollisionObject3D else 0
	for child in node.get_children():
		count += collider_count(child)
	return count

func ray_clear(world: Node3D, a: Vector2, b: Vector2) -> bool:
	var query := PhysicsRayQueryParameters3D.create(Vector3(a.x, 0.6, a.y), Vector3(b.x, 0.6, b.y), 1)
	return world.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func run() -> void:
	var world := MAP.instantiate() as Node3D
	var authored_colliders := collider_count(world)
	root.add_child(world)
	await physics_frame
	await physics_frame
	var meadow: Node3D = world.get_node("LandscapeDetail/CalcareousMeadow")
	var centers: Array[Vector2] = meadow.centers
	check(centers.size() >= 8 and centers.size() <= MEADOW.MAX_CLUSTERS, "Clusters distributed with bounded count (%d)" % centers.size())
	check(meadow.get_child_count() == 2, "Just two batched meshes, no per-prop nodes")
	check(collider_count(meadow) == 0 and collider_count(world) == authored_colliders + 4, "No new physics bodies or collision layers")
	var reserved := true
	var spacing := true
	var props_clear := true
	for i in range(centers.size()):
		var p := centers[i]
		reserved = reserved and MEADOW.clear_of_routes(p, DETAIL.PATHS)
		reserved = reserved and not (p.x < -3.0 and p.y > 19.0) and not (p.x > 10.0 and p.y > 12.0)
		for j in range(i):
			spacing = spacing and p.distance_to(centers[j]) >= 3.5
		for location in ["Scenery/Trees", "Scenery/Rocks"]:
			for prop in world.get_node(location).get_children():
				if prop is Node3D:
					props_clear = props_clear and p.distance_to(Vector2(prop.position.x, prop.position.z)) >= 2.9
	check(reserved, "Main paths, landmarks, olive trail, camp and village reserved")
	check(spacing and props_clear, "Clusters avoid each other and existing scenery")
	var main_routes_clear := true
	for i in range(MEADOW.MAIN_GOALS.size()):
		main_routes_clear = main_routes_clear and ray_clear(world, MEADOW.MAIN_GOALS[i], MEADOW.MAIN_GOALS[(i + 1) % MEADOW.MAIN_GOALS.size()])
	check(main_routes_clear, "Actual four landmark-to-landmark traversal rays unchanged")
	var mesh_names := ["LimestoneOutcrops", "SageAndMeadowFlowers"]
	var triangles := 0
	var first_mesh_data: Array = []
	for name: String in mesh_names:
		var instance := meadow.get_node(name) as MeshInstance3D
		var m := instance.mesh as ArrayMesh
		check(m != null and m.get_surface_count() == 1, name + " is one surface")
		var mat := instance.material_override as StandardMaterial3D
		check(mat.vertex_color_use_as_albedo and mat.vertex_color_is_srgb and is_equal_approx(mat.roughness, 1.0), name + " matte color material")
		var data := m.surface_get_arrays(0)
		first_mesh_data.append(data)
		var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
		triangles += floori(verts.size() / 3.0)
		check(verts.size() == norms.size() and colors.size() == verts.size(), name + " has per-vertex normals and color")
		var finite := true
		var bounded := true
		var neutral := true
		var varied := false
		var valid_faces := true
		for i in range(verts.size()):
			finite = finite and verts[i].is_finite() and norms[i].is_finite() and absf(norms[i].length() - 1.0) < 0.001
			var near := false
			for p in centers:
				near = near or p.distance_to(Vector2(verts[i].x, verts[i].z)) <= 1.4
			bounded = bounded and near and verts[i].y >= -0.021 and verts[i].y <= 0.46
			neutral = neutral and colors[i].r - colors[i].b < 0.25 and colors[i].g - colors[i].b < 0.25 and colors[i].a >= 0.99
			varied = varied or not colors[i].is_equal_approx(colors[0])
		for i in range(0, verts.size(), 3):
			var normal := (verts[i + 2] - verts[i]).cross(verts[i + 1] - verts[i])
			valid_faces = valid_faces and normal.length_squared() > 0.00000000001 and normal.normalized().dot(norms[i]) > 0.999
		check(finite and valid_faces, name + " finite nondegenerate outward-facing facets")
		check(bounded, name + " compact low silhouette")
		check(neutral and varied, name + " soft varied neutral palette")
	check(triangles <= 5418 and triangles == 301 * centers.size(), "Geometry capped at 5418 triangles (%d actual)" % triangles)
	check(meadow.get_node("LimestoneOutcrops").cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON and meadow.get_node("SageAndMeadowFlowers").cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Only limestone casts added shadows")
	var second := MAP.instantiate() as Node3D
	root.add_child(second)
	var repeated: Node3D = second.get_node("LandscapeDetail/CalcareousMeadow")
	check(repeated.centers == centers, "Seeded placement repeatable")
	var deterministic := true
	for i in range(mesh_names.size()):
		var data: Array = repeated.get_node(mesh_names[i]).mesh.surface_get_arrays(0)
		deterministic = deterministic and data[Mesh.ARRAY_VERTEX] == first_mesh_data[i][Mesh.ARRAY_VERTEX] and data[Mesh.ARRAY_COLOR] == first_mesh_data[i][Mesh.ARRAY_COLOR]
	check(deterministic, "Seeded mesh vertices and colors repeatable across instances")
	second.free()
	world.free()
	print("MEADOW CLUSTERS RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
