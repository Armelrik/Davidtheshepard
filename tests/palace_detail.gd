extends SceneTree
## Guard the decorative-only palace enrichment and its existing routes.
const MAP := preload("res://scenes/world/palace_map.tscn")
const SITES: Array[Vector3] = [
	Vector3(0, 0, 14), Vector3(-5, 0, 9), Vector3(6, 0, 2),
	Vector3(0, 0, -10), Vector3(0, 0, -6)
]
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("Palace detail: " + message)

func _run() -> void:
	var scene := MAP.instantiate() as Node3D
	root.add_child(scene)
	await physics_frame
	await physics_frame
	var space := scene.get_world_3d().direct_space_state
	for site in SITES:
		var ray := PhysicsRayQueryParameters3D.create(site + Vector3.UP * 4.0, site - Vector3.UP * 2.0, 1)
		var hit := space.intersect_ray(ray)
		check(not hit.is_empty() and is_equal_approx(hit.get("position", Vector3.INF).y, 0.0), "unchanged floor at %s" % site)
	for i in range(SITES.size() - 1):
		var route := PhysicsRayQueryParameters3D.create(SITES[i] + Vector3.UP, SITES[i + 1] + Vector3.UP, 1)
		check(space.intersect_ray(route).is_empty(), "route %d unobstructed" % i)
	check(scene.find_children("*", "StaticBody3D", true, false).size() == 22, "exact existing collision count")
	var detail := scene.get_node("CraftDetail")
	check(detail.find_children("*", "CollisionObject3D", true, false).is_empty(), "no decoration collisions")
	check(detail.get_child_count() == 14, "bounded count of decorative batches")
	var expected := {
		"MasonryLight": 123, "MasonryShade": 39, "WallPilasters": 10, "CarvedDiamonds": 23,
		"ColumnBaseBands": 6, "ColumnCapitalBands": 6, "IvoryWeave": 12, "SoftOchreWeave": 24,
		"PotteryCollars": 6, "PlanterGroundcoverLight": 12, "PlanterGroundcoverShade": 12,
		"FountainRim": 1, "FountainRipple0": 1, "FountainRipple1": 1
	}
	var repeat := MAP.instantiate() as Node3D
	root.add_child(repeat)
	var total := 0
	for batch in detail.get_children():
		var instance := batch as MultiMeshInstance3D
		check(instance != null and instance.multimesh != null and instance.multimesh.mesh != null, "valid batch %s" % batch.name)
		if instance == null or instance.multimesh == null:
			continue
		var count := instance.multimesh.instance_count
		check(count == expected.get(String(batch.name), -1), "expected instance count of %s: %d" % [batch.name, count])
		check(instance.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "no additional shadow draws")
		var other := repeat.get_node("CraftDetail").get_node(String(batch.name)) as MultiMeshInstance3D
		var deterministic := other != null and other.multimesh.instance_count == count
		if deterministic:
			for i in range(count):
				if not instance.multimesh.get_instance_transform(i).is_equal_approx(other.multimesh.get_instance_transform(i)):
					deterministic = false
					break
		check(deterministic, "deterministic transforms %s" % batch.name)
		total += count
	check(total < 300, "decorative instance budget")
	repeat.free()
	scene.free()
	print("PALACE DETAIL: %d checks, %d failures." % [checks, failures])
	quit(0 if failures == 0 else 1)
