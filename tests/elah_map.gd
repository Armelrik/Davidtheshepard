extends SceneTree

const MAP := preload("res://scenes/world/elah_map.tscn")
const SITES: Array[Vector3] = [
	Vector3(0, 0, 18), Vector3(-7, 0, 12), Vector3(7, 0, 8),
	Vector3(-8, 0, -2), Vector3(-4, 0, -2), Vector3(0, 0, -2),
	Vector3(4, 0, -2), Vector3(8, 0, -2), Vector3(0, 0, -10),
	Vector3(0, 0, -17)
]
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("Éla: " + label)

func _run() -> void:
	var scene := MAP.instantiate() as Node3D
	root.add_child(scene)
	await physics_frame
	await physics_frame
	var space := scene.get_world_3d().direct_space_state
	for site in SITES:
		var ray := PhysicsRayQueryParameters3D.create(site + Vector3.UP * 4.0, site - Vector3.UP * 2.0, 1)
		var hit := space.intersect_ray(ray)
		_check(not hit.is_empty() and is_equal_approx(hit.get("position", Vector3.INF).y, 0.0), "floor at %s" % site)
	for i in range(SITES.size() - 1):
		var route := PhysicsRayQueryParameters3D.create(SITES[i] + Vector3.UP, SITES[i + 1] + Vector3.UP, 1)
		_check(space.intersect_ray(route).is_empty(), "route %d unobstructed" % i)
	for boundary in [Vector3(32, 1, 0), Vector3(-32, 1, 0), Vector3(0, 1, 29), Vector3(0, 1, -29)]:
		var ray := PhysicsRayQueryParameters3D.create(Vector3.UP, boundary, 1)
		_check(not space.intersect_ray(ray).is_empty(), "boundary %s" % boundary)
	_check(scene.get_node("Camps/IsraeliteCamp") != null and scene.get_node("Camps/PhilistineCamp") != null, "two distinct camps")
	print("Valley of Elah: %d checks, %d failures." % [checks, failures])
	scene.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
