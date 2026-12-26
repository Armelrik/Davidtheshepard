extends SceneTree
# WLD-01: structural tests, collision ray tests and stand-alone scene reuse.
const MAP := preload("res://scenes/world/world_map.tscn")
const CHAPTER := preload("res://scenes/world/chapter_one.tscn")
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

func test_solid(parent: Node3D, path: String, expected_pos: Vector3, expected_size: Vector3) -> void:
	var body := parent.get_node_or_null(path) as StaticBody3D
	check(is_instance_valid(body), "%s is solid" % path)
	if body == null:
		return
	var collider := body.get_node_or_null("CollisionShape3D") as CollisionShape3D
	check(body.collision_layer == 1 and body.global_position.is_equal_approx(expected_pos),
		"%s world-layer and position" % path)
	check(collider != null and not collider.disabled and collider.shape is BoxShape3D
		and (collider.shape as BoxShape3D).size.is_equal_approx(expected_size),
		"%s box collider dimensions" % path)

func ground_hit(world: Node3D, pos: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 8.0, pos - Vector3.UP * 2.0, 1)
	return world.get_world_3d().direct_space_state.intersect_ray(query)

func route_clear(world: Node3D, from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.6, to + Vector3.UP * 0.6, 1)
	return world.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func run() -> void:
	var world := MAP.instantiate() as Node3D
	root.add_child(world)
	await physics_frame
	await physics_frame

	var landmarks: Array[String] = ["Pen", "Pasture", "Water", "LostSheep"]
	var goals: Array[Vector3] = [Vector3(0, 0, 25), Vector3(0, 0, -25), Vector3(-27, 0, -4), Vector3(27, 0, -6)]
	var mesh_names: Array[String] = ["WarmEarth", "Meadow", "DeepWater", "RockyEarth"]
	for i in range(landmarks.size()):
		var landmark := world.get_node_or_null("Landmarks/" + landmarks[i]) as Node3D
		check(landmark != null and landmark.global_position.is_equal_approx(goals[i]),
			"%s exact objective coordinates" % landmarks[i])
		check(landmark != null and not landmark.scene_file_path.is_empty(),
			"%s is an independently authored scene instance" % landmarks[i])
		check(landmark != null and landmark.get_node_or_null(mesh_names[i]) is MeshInstance3D,
			"%s has an editable visual mesh" % landmarks[i])

	test_solid(world, "Terrain/GroundCollision", Vector3(0, -0.5, 0), Vector3(84, 1, 84))
	test_solid(world, "Boundaries/WestCollision", Vector3(-42, 1, 0), Vector3(1, 2, 84))
	test_solid(world, "Boundaries/EastCollision", Vector3(42, 1, 0), Vector3(1, 2, 84))
	test_solid(world, "Boundaries/NorthCollision", Vector3(0, 1, -42), Vector3(84, 2, 1))
	test_solid(world, "Boundaries/SouthCollision", Vector3(0, 1, 42), Vector3(84, 2, 1))
	test_solid(world, "Landmarks/Pen/Shelter/SolidShelter", Vector3(-10, 1, 29), Vector3(4, 2, 4))
	for i in range(goals.size()):
		var hit := ground_hit(world, goals[i])
		check(not hit.is_empty() and absf((hit.get("position", Vector3(0, 100, 0)) as Vector3).y) < 0.001,
			"Flat walkable ground at %s" % landmarks[i])
		var next := (i + 1) % goals.size()
		check(route_clear(world, goals[i], goals[next]), "Direct route %s -> %s free" % [landmarks[i], landmarks[next]])

	check(world.get_node_or_null("Lighting/Sun") is DirectionalLight3D and
		world.get_node_or_null("Lighting/WorldEnvironment") is WorldEnvironment,
		"Editor-authored sky and lighting")
	check(world.get_node_or_null("Scenery/Trees/Olive1/Trunk") is MeshInstance3D,
		"Reusable vegetation instantiated")
	world.queue_free()
	await process_frame
	await physics_frame

	var chapter := CHAPTER.instantiate() as Node3D
	check(chapter.get_node_or_null("WorldMap/Landmarks/Pen") != null,
		"Chapter scene contains the editable map before _ready")
	root.add_child(chapter)
	await physics_frame
	check(chapter.get_node_or_null("WorldMap/Landmarks/Pen") != null,
		"Main chapter instantiates authored world map")
	check(chapter.get_node_or_null("WorldMap/Terrain/GroundCollision") != null,
		"Main chapter uses authored ground collision")
	chapter.queue_free()
	await process_frame
	print("WORLD RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
