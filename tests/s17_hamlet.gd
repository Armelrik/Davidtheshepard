extends SceneTree
## Sprint 17: domestic facade finish; retains the original sealed houses.
const HAMLET := preload("res://scenes/world/landmarks/bethlehem_hamlet.tscn")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", label)
	else:
		failures += 1
		push_error("FAIL: " + label)

func run() -> void:
	var hamlet := HAMLET.instantiate() as Node3D
	root.add_child(hamlet)
	await physics_frame
	await physics_frame
	var sizes := {"TerraceHouse": Vector3(5.5, 2.8, 4.2), "NorthHouse": Vector3(5.4, 3.1, 4.3), "EastHouse": Vector3(4.5, 3.4, 4.8), "SouthHouse": Vector3(6.0, 3.0, 4.4)}
	for name in sizes:
		var house := hamlet.get_node(name) as Node3D
		var size: Vector3 = sizes[name]
		var facade := house.get_node("StoneworkAndRoof") as MeshInstance3D
		var shape := house.get_node("HouseCollision").get_child(0).shape as BoxShape3D
		check(shape.size.is_equal_approx(size + Vector3(0.06, 0, 0.06)), "%s original collision dimensions unchanged" % name)
		check(facade.mesh.get_surface_count() == 1, "%s trim is baked into the original draw surface" % name)
		var vertices: PackedVector3Array = facade.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var canopy_vertices := 0
		var rear_vertices := 0
		var right_vertices := 0
		for v in vertices:
			if absf(v.x) < 1.0 and v.y > 2.13 and v.y < 2.40 and v.z < -size.z * 0.5 - 0.42:
				canopy_vertices += 1
			if absf(v.x + size.x * 0.23) < 0.51 and absf(v.y - size.y * 0.69) < 0.46 and v.z > size.z * 0.5 + 0.19:
				rear_vertices += 1
			if absf(v.z + size.z * 0.19) < 0.51 and absf(v.y - size.y * 0.69) < 0.46 and v.x > size.x * 0.5 + 0.19:
				right_vertices += 1
		check(canopy_vertices >= 50, "%s overhead woven shade is real 3D geometry" % name)
		check(rear_vertices >= 35, "%s rear shutter and sill geometry" % name)
		check(right_vertices >= 35, "%s side shutter and sill geometry" % name)
		var from := house.to_global(Vector3(0, 0.65, -size.z * 0.5 - 1.0))
		var to := house.to_global(Vector3(0, 0.65, 0.0))
		var hit := hamlet.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
		check(hit.get("collider") == house.get_node("HouseCollision"), "%s door remains a closed exterior, not a walk-in interior" % name)
	hamlet.queue_free()
	await process_frame
	print("SPRINT17 HAMLET RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
