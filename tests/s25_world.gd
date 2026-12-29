extends SceneTree
## Sprint 25 original decorative craft batches are deterministic and visual-only.
const CASES := [
	{"script":"bethlehem_hamlet","colliders":4,"families":["Reed","Linen","Clay","Timber"],"route":[Vector3(-10,0,-1),Vector3(-4,0,-1),Vector3(2,0,1)]},
	{"script":"king_court_map","colliders":18,"families":["Masonry","Linen","Paving","Timber"],"route":[Vector3(0,0,17),Vector3(0,0,12),Vector3(0,0,3),Vector3(10,0,3),Vector3(10,0,-6)]},
	{"script":"hospitality_court_map","colliders":20,"families":["Masonry","Linen","Paving","Hills"],"route":[Vector3(0,0,15),Vector3(0,0,1),Vector3(-10,0,1)]},
	{"script":"nathan_courtyard","colliders":21,"families":["Masonry","Linen","Paving","Timber","Hills"],"route":[Vector3(0,0,17),Vector3(0,0,9),Vector3(0,0,0),Vector3(-7,0,0)]},
	{"script":"psalm_garden_map","colliders":28,"families":["Masonry","Linen","Paving","Timber","Reed","Hills"],"route":[Vector3(0,0,14),Vector3(0,0,6),Vector3(0,0,1)]},
	{"script":"solomon_workshop_map","colliders":37,"families":["Masonry","Linen","Paving","Timber"],"route":[Vector3(0,0,17),Vector3(0,0,9),Vector3(0,0,3),Vector3(-12,0,3)]}
]
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func map_instance(script_name: String) -> Node3D:
	var map_node := Node3D.new()
	map_node.set_script(load("res://scripts/world/" + script_name + ".gd"))
	root.add_child(map_node)
	return map_node

func run() -> void:
	for case in CASES:
		var script_name: String = case.script
		var map_node := map_instance(script_name)
		await physics_frame
		await physics_frame
		var detail := map_node.get_node_or_null("CourtCraftDetails") as Node3D
		check(detail != null, script_name + ": integrated decorative node")
		if detail == null:
			map_node.free()
			continue
		check(map_node.find_children("*","StaticBody3D",true,false).size() == case.colliders, script_name + ": original static collision count")
		check(detail.find_children("*","CollisionObject3D",true,false).is_empty(), script_name + ": no decor collision")
		check(detail.get_child_count() == case.families.size(), script_name + ": bounded draw-batch count")
		var routes: Array = case.route
		for i in range(routes.size()-1):
			var route := PhysicsRayQueryParameters3D.create(routes[i]+Vector3.UP*0.65,routes[i+1]+Vector3.UP*0.65,1)
			check(map_node.get_world_3d().direct_space_state.intersect_ray(route).is_empty(),script_name + ": open route %d" % i)
		var total := 0
		var repeat := map_instance(script_name)
		var same := repeat.get_node("CourtCraftDetails")
		for family: String in case.families:
			var batch := detail.get_node_or_null(family) as MultiMeshInstance3D
			var copy := same.get_node_or_null(family) as MultiMeshInstance3D
			check(batch != null and batch.multimesh != null and batch.multimesh.mesh is PrimitiveMesh,script_name + ": shared primitive " + family)
			if batch == null or batch.multimesh == null or copy == null:
				continue
			var instances := batch.multimesh.instance_count
			total += instances
			check(instances > 0 and instances == copy.multimesh.instance_count,script_name + ": matching instance count " + family)
			var identical := true
			for i in range(instances):
				var t := batch.multimesh.get_instance_transform(i)
				identical = identical and t.is_equal_approx(copy.multimesh.get_instance_transform(i)) and t.basis.determinant() > 0.0000001
			check(identical,script_name + ": deterministic, positive-scale transforms " + family)
			check(batch.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,script_name + ": no extra shadow draw " + family)
			var mat := (batch.multimesh.mesh as PrimitiveMesh).material as StandardMaterial3D
			check(mat != null and mat.roughness == 1.0 and mat.albedo_color.get_luminance() < 0.80,script_name + ": matte subdued palette " + family)
		check(total > 30 and total <= 230,script_name + ": bounded decor instance budget %d" % total)
		repeat.free()
		map_node.free()
		await process_frame
	print("SPRINT25 WORLD RESULT: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
