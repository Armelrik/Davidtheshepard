extends SceneTree
## Original valley art remains deterministic, low-cost and purely cosmetic.
const MAP := preload("res://scenes/world/elah_map.tscn")
const SITES: Array[Vector3] = [
	Vector3(0, 0, 18), Vector3(-7, 0, 12), Vector3(7, 0, 8),
	Vector3(-8, 0, -2), Vector3(-4, 0, -2), Vector3(0, 0, -2),
	Vector3(4, 0, -2), Vector3(8, 0, -2), Vector3(0, 0, -10),
	Vector3(0, 0, -17)
]
const SURFACES: Array[String] = [
	"Terrain/ValleyFloor", "Terrain/BrookBanks", "Terrain/BrookWater",
	"Terrain/BrookRipples", "Landscape/OuterRidges",
	"Camps/IsraeliteCamp/WovenCampDetails", "Camps/PhilistineCamp/WovenCampDetails"
]
const BATCHES: Array[String] = ["Landscape/BankPebbles", "Landscape/MeadowTufts"]
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("Éla detail: " + label)

func _count_colliders(node: Node) -> int:
	var count := 1 if node is CollisionObject3D else 0
	for child in node.get_children():
		count += _count_colliders(child)
	return count

func _vertices(node: MeshInstance3D) -> PackedVector3Array:
	return node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]

func _run() -> void:
	var first := MAP.instantiate() as Node3D
	var second := MAP.instantiate() as Node3D
	root.add_child(first)
	# The second world is used for geometry comparison, not physics queries.
	second.position.x = 250.0
	root.add_child(second)
	var triangle_count := 0
	for path in SURFACES:
		var a := first.get_node_or_null(path) as MeshInstance3D
		var b := second.get_node_or_null(path) as MeshInstance3D
		_check(a != null and b != null, path + " exists in both worlds")
		if a == null or b == null:
			continue
		var arrays := a.mesh.surface_get_arrays(0)
		var other := b.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		triangle_count += int(vertices.size() / 3)
		_check(vertices.size() > 0 and vertices == other[Mesh.ARRAY_VERTEX], path + " deterministic nonempty geometry")
		_check(arrays[Mesh.ARRAY_COLOR] == other[Mesh.ARRAY_COLOR], path + " deterministic vertex colors")
		_check(_count_colliders(a) == 0 and a.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			path + " is non-solid and shadow-free")
	_check(triangle_count < 12000, "whole new terrain/cloth/brook geometry below 12000 triangles")
	var floor := first.get_node("Terrain/ValleyFloor") as MeshInstance3D
	var all_flat := true
	for p in _vertices(floor):
		if not is_equal_approx(p.y, 0.006):
			all_flat = false
	_check(all_flat, "visible playable floor stays at one height")
	var hills := first.get_node("Landscape/OuterRidges") as MeshInstance3D
	var outside_only := true
	var peak := 0.0
	for p in _vertices(hills):
		if absf(p.x) < 30.0 and absf(p.z) < 27.0:
			outside_only = false
		peak = maxf(peak, p.y)
	_check(outside_only and peak > 5.0, "relief substantial and wholly outside floor")
	for path in BATCHES:
		var a := first.get_node_or_null(path) as MultiMeshInstance3D
		var b := second.get_node_or_null(path) as MultiMeshInstance3D
		_check(a != null and b != null, path + " rendered in batch")
		if a == null or b == null:
			continue
		_check(a.multimesh.instance_count > 30 and a.multimesh.instance_count <= 500 and a.multimesh.instance_count == b.multimesh.instance_count,
			path + " bounded deterministic instance count")
		_check(_count_colliders(a) == 0 and a.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			path + " remains non-solid and shadow-free")
		_check(a.multimesh.use_colors, path + " supports per-instance colors")
	_check(_count_colliders(first) == 29, "exact baseline count of ground/edges, tent/crate, trunks")
	await physics_frame
	await physics_frame
	var space := first.get_world_3d().direct_space_state
	for site in SITES:
		var ray := PhysicsRayQueryParameters3D.create(site + Vector3.UP * 4.0, site - Vector3.UP * 2.0, 1)
		var hit := space.intersect_ray(ray)
		_check(not hit.is_empty() and is_equal_approx(hit.get("position", Vector3.INF).y, 0.0), "physical floor unchanged at " + str(site))
	for i in range(SITES.size() - 1):
		var route := PhysicsRayQueryParameters3D.create(SITES[i] + Vector3.UP, SITES[i + 1] + Vector3.UP, 1)
		_check(space.intersect_ray(route).is_empty(), "route %d unobstructed" % i)
	first.free()
	second.free()
	print("ELAH DETAIL: %d checks, %d failures." % [checks, failures])
	quit(0 if failures == 0 else 1)
