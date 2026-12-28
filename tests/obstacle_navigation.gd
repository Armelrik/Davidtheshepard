extends SceneTree
# AI-01: actual CharacterBody3D sheep, real map collision geometry, no teleporting.
const Sheep := preload("res://scenes/animals/sheep.tscn")
const World := preload("res://scenes/world/world_map.tscn")
const Map := preload("res://scripts/animals/obstacle_navigation.gd")
const Steering := preload("res://scripts/animals/flock_controller.gd")
const Geometry := preload("res://scripts/world/geometry.gd")
const TICKS := 300 * 60
var checks := 0
var failures := 0
var max_step := 0.0
var max_speed := 0.0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		push_error("FAIL: " + description)

func create_sheep(scope: Node3D, id: int, from: Vector3, leader: Node3D) -> CharacterBody3D:
	var animal := Sheep.instantiate() as CharacterBody3D
	animal.sheep_id = id
	animal.position = from
	scope.add_child(animal)
	animal.recruit(leader)
	return animal

func create_leader(scope: Node3D, position: Vector3) -> Node3D:
	var leader := Node3D.new()
	leader.position = position
	scope.add_child(leader)
	return leader

func check_map_route(scope: Node3D, from: Vector3, goal: Vector3, name: String) -> void:
	var leader := create_leader(scope, goal - Steering.formation_offset(0))
	var animal := create_sheep(scope, 0, from, leader)
	var nav: RefCounted = Map.for_scope(scope, 1)
	check(not nav.segment_clear(Map.planar(from), Map.planar(goal)), name + " blocks the original straight-line route")
	var previous := animal.position
	var detour := 0.0
	for tick in range(600):
		await physics_frame
		max_step = maxf(max_step, Steering.planar(animal.position - previous).length())
		max_speed = maxf(max_speed, Steering.planar(animal.velocity).length())
		previous = animal.position
		detour = maxf(detour, absf(animal.position.z - from.z))
	check(Steering.planar(animal.position - goal).length() < 0.6, name + " real sheep reaches the other side (error %.3f m)" % Steering.planar(animal.position - goal).length())
	check(detour > 2.0, name + " route visibly goes around, not through (%.3f m deviation)" % detour)
	animal.queue_free()
	leader.queue_free()
	await process_frame

func run() -> void:
	var scope := Node3D.new()
	root.add_child(scope)
	scope.add_child(World.instantiate())
	await physics_frame
	var nav: RefCounted = Map.for_scope(scope, 1)
	check(nav.obstacles.size() == 9, "Real map discovers four houses, shelter and four boundaries; excludes floor")
	check(nav.has_bounds and not nav.is_free(Vector2(50, 0)), "Real map footprint bounds constrain target and path")
	await check_map_route(scope, Vector3(12, 0.1, 32.4), Vector3(25, 0.1, 32.4), "Terrace house")
	await check_map_route(scope, Vector3(-16, 0.1, 29), Vector3(-4, 0.1, 29), "Shepherd shelter")
	# A physically valid centre can begin in the extra clearance zone; the
	# requested formation slot is outside the fence. Recovery must use physics.
	var boundary_leader := create_leader(scope, Vector3(39.8, 0.1, 0))
	var boundary_sheep := create_sheep(scope, 0, Vector3(40.9, 0.1, 0), boundary_leader)
	check(not nav.is_free(Map.planar(boundary_sheep.position)), "Boundary fixture begins inside extra clearance margin")
	var boundary_previous := boundary_sheep.position
	for tick in range(240):
		await physics_frame
		max_step = maxf(max_step, Steering.planar(boundary_sheep.position - boundary_previous).length())
		boundary_previous = boundary_sheep.position
	check(nav.is_free(Map.planar(boundary_sheep.position)) and boundary_sheep.position.x < 41.1, "Boundary recovery steers to a reachable slot rather than through fence")
	scope.queue_free()
	await process_frame

	scope = Node3D.new()
	root.add_child(scope)
	Geometry.box(scope, Vector3(0, -0.5, 0), Vector3(70, 1, 70), Color.WHITE, true)
	Geometry.box(scope, Vector3(0, 1.5, 0), Vector3(6, 3, 20), Color.BROWN, true)
	var leader := create_leader(scope, Vector3(15, 0.1, 0))
	var flock: Array[CharacterBody3D] = []
	var positions: Array[Vector3] = []
	for id in range(10):
		var animal := create_sheep(scope, id, Vector3(-15, 0.1, 0) + Steering.formation_offset(id), leader)
		flock.append(animal)
		positions.append(animal.position)
	var goals := [Vector3(15, 0.1, 15), Vector3(-15, 0.1, 15), Vector3(-15, 0.1, -15), Vector3(15, 0.1, -15)]
	var goal_index := 0
	var min_spacing := INF
	var penetration := false
	var all_arrived := false
	var checkpoints_reached := 0
	var worst_checkpoint_error := 0.0
	var checkpoint_settle := 0
	var bounds_held := true
	for tick in range(TICKS):
		await physics_frame
		for i in range(flock.size()):
			var animal := flock[i]
			max_step = maxf(max_step, Steering.planar(animal.position - positions[i]).length())
			max_speed = maxf(max_speed, Steering.planar(animal.velocity).length())
			positions[i] = animal.position
			# Allow numerical noise but reject visible traversal of physical box.
			penetration = penetration or (absf(animal.position.x) < 2.99 and absf(animal.position.z) < 9.99)
			bounds_held = bounds_held and absf(animal.position.x) < 35.0 and absf(animal.position.z) < 35.0
			for j in range(i + 1, flock.size()):
				min_spacing = minf(min_spacing, Steering.planar(animal.position - flock[j].position).length())
		if tick == 1200:
			all_arrived = true
			for animal in flock:
				all_arrived = all_arrived and Steering.planar(animal.position - leader.position - Steering.formation_offset(animal.sheep_id)).length() < 0.65
			check(all_arrived, "Ten sheep cross the 20 m wide obstacle and settle within 20 simulated seconds")
		if tick > 1200:
			var goal: Vector3 = goals[goal_index]
			if leader.position.distance_to(goal) > 0.01:
				leader.position = leader.position.move_toward(goal, 4.0 / 60.0)
				checkpoint_settle = 0
			else:
				checkpoint_settle += 1
				if checkpoint_settle == 180:
					for animal in flock:
						worst_checkpoint_error = maxf(worst_checkpoint_error, Steering.planar(animal.position - leader.position - Steering.formation_offset(animal.sheep_id)).length())
					checkpoints_reached += 1
					goal_index = (goal_index + 1) % goals.size()
	check(checkpoints_reached > 15 and worst_checkpoint_error < 0.7, "Five-minute flock stress: %d moving-leader stops, worst slot error %.3f m" % [checkpoints_reached, worst_checkpoint_error])
	check(not penetration and bounds_held, "No body enters the wide solid box or exits the floor")
	check(max_step <= 0.18, "No teleportation: max horizontal movement per physics tick %.4f m" % max_step)
	check(max_speed <= Steering.CATCH_UP_SPEED + 0.01, "Speed cap respected throughout (%.3f m/s)" % max_speed)
	check(min_spacing > 0.66, "Peer steering remains active during detours (minimum centre spacing %.3f m)" % min_spacing)
	scope.queue_free()
	await process_frame
	print("OBSTACLE NAVIGATION RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
