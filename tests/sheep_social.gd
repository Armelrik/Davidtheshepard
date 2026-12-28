extends SceneTree
## S14: relaxed flock behaviour is small, deterministic, and never punitive.
const Social := preload("res://scripts/animals/sheep_social.gd")
const Steering := preload("res://scripts/animals/flock_controller.gd")
const Geometry := preload("res://scripts/world/geometry.gd")
const SheepScene := preload("res://scenes/animals/sheep.tscn")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame

func make_sheep(scope: Node3D, id: int, position: Vector3, shepherd: Node3D = null) -> CharacterBody3D:
	var animal := SheepScene.instantiate() as CharacterBody3D
	animal.sheep_id = id
	animal.position = position
	scope.add_child(animal)
	if shepherd != null:
		animal.recruit(shepherd)
	return animal

func run() -> void:
	var a := Social.new(0)
	var twin := Social.new(0)
	var b := Social.new(2)
	check(a.comfort() == 0.0 and a.resting_offset(Vector3.RIGHT) == Vector3.ZERO, "New sheep begin with neutral social pose")
	for i in range(60):
		a.advance(1.0 / 60.0, 0.0, 0.0, 2.0, false)
		twin.advance(1.0 / 60.0, 0.0, 0.0, 2.0, false)
		b.advance(1.0 / 60.0, 0.0, 0.0, 2.0, false)
	check(a.comfort() > 0.0 and a.comfort() < 1.0 and a.comfort() == twin.comfort(), "Comfort progresses gradually, deterministically")
	check(a.comfort() != b.comfort(), "Different individuals settle at distinct rates")
	a.advance(100.0, 0.0, 0.0, 2.0, false)
	check(a.comfort() == 1.0 and a.attentive(), "Comfort saturates, attentive personality established")
	var valid_offsets := true
	var narrowest := INF
	var slots: Array[Vector3] = []
	for id in range(10):
		var state := Social.new(id)
		state.advance(100.0, 0.0, 0.0, 2.0, false)
		var slot := Steering.formation_offset(id)
		var offset := state.resting_offset(slot)
		valid_offsets = valid_offsets and offset.length() <= Social.MAX_BIAS and offset.dot(slot) < 0.0 and offset.y == 0.0
		slots.append(slot + offset)
	for i in range(slots.size()):
		for j in range(i + 1, slots.size()):
			narrowest = minf(narrowest, slots[i].distance_to(slots[j]))
	check(valid_offsets and narrowest > Steering.SAFE_DISTANCE, "Every rest bias is inward and small, ideal spacing remains safe (%.3f m)" % narrowest)
	for conditions in [[1.0, 0.0, 2.0, false], [0.0, 0.8, 2.0, false], [0.0, 0.0, INF, false], [0.0, 0.0, 2.0, true]]:
		a.advance(100.0, 0.0, 0.0, 2.0, false)
		a.advance(1.0, conditions[0], conditions[1], conditions[2], conditions[3])
		check(a.comfort() == 0.0 and not a.attentive(), "Movement, large gap, solitude or detour respectively cancels relaxed posture")
	a.advance(1.0, 0.0, 0.0, 2.0, false)
	var previous := a.comfort()
	a.advance(NAN, 0.0, 0.0, 2.0, false)
	a.advance(1.0, NAN, 0.0, 2.0, false)
	a.advance(1.0, 0.0, 0.0, -1.0, false)
	check(a.comfort() == previous, "Invalid samples leave the state intact")

	var scope := Node3D.new()
	root.add_child(scope)
	Geometry.box(scope, Vector3(0, -0.5, 0), Vector3(60, 1, 60), Color.WHITE, true)
	var shepherd := Node3D.new()
	scope.add_child(shepherd)
	shepherd.position = Vector3(0, 0.1, 0)
	var sheep := make_sheep(scope, 0, shepherd.position + Steering.formation_offset(0), shepherd)
	var companion := make_sheep(scope, 1, shepherd.position + Steering.formation_offset(1), shepherd)
	var lost := make_sheep(scope, 9, Vector3(-12, 0.1, 10))
	var lone_scope := Node3D.new()
	root.add_child(lone_scope)
	Geometry.box(lone_scope, Vector3(0, -0.5, 0), Vector3(60, 1, 60), Color.WHITE, true)
	lone_scope.position = Vector3(0, 0, 70)
	var lone_leader := Node3D.new()
	lone_scope.add_child(lone_leader)
	lone_leader.position = Vector3(0, 0.1, 0)
	var alone := make_sheep(lone_scope, 0, lone_leader.position + Steering.formation_offset(0), lone_leader)
	# Actual visual body starts looking away from David; following is already true.
	sheep.visual.rotation.y = -PI / 2.0
	await frames(60)
	var calm: float = sheep.social_comfort()
	paused = true
	for i in range(90):
		await process_frame
	check(calm > 0.0 and calm < 1.0 and sheep.social_comfort() == calm, "Comfort simulation pauses mid-settle with the game")
	paused = false
	await frames(240)
	check(sheep.social_comfort() > 0.99 and companion.social_comfort() > 0.99, "Real companions settle when shepherd is stationary")
	check(alone.social_comfort() == 0.0 and alone.following, "Lone follower does not gain calm from a different scope and stays recruited")
	check(lost.social_comfort() == 0.0 and not lost.following and lost.lost_marker.visible, "Lonely lost sheep never self-recruits or loses its marker")
	var direction := Steering.planar(shepherd.global_position - sheep.global_position).normalized()
	check((-sheep.visual.global_transform.basis.z).dot(direction) > 0.95 and sheep.visual.care_pose() == &"idle", "Attentive relaxed sheep visibly turns its body toward David")
	var slot_error := Steering.planar(sheep.global_position - shepherd.global_position - Steering.formation_offset(0)).length()
	check(slot_error < 0.20 and sheep.global_position.distance_to(companion.global_position) > Steering.SAFE_DISTANCE, "Real relaxed followers maintain bounded slots and spacing")
	for i in range(90):
		shepherd.position.z -= 3.0 / 60.0
		await physics_frame
	check(sheep.social_comfort() == 0.0 and sheep.following and companion.following, "Moving a non-character shepherd promptly ends rest, not recruitment")
	check(Steering.planar(sheep.velocity).length() <= Steering.CATCH_UP_SPEED + 0.01, "Rest bias never changes the movement speed cap")
	await frames(300)
	check(sheep.social_comfort() > 0.99, "Companions naturally settle again without additional player action")
	var water: Vector3 = sheep.global_position + Vector3(3, 0, 0)
	sheep.visual.configure_care_zones(Vector3(40, 0, 40), water, Vector3(40, 0, -40))
	await frames(120)
	var to_water := Steering.planar(water - sheep.global_position).normalized()
	check(sheep.visual.care_pose() == &"drink" and (-sheep.visual.global_transform.basis.z).dot(to_water) > 0.99, "Actual drinking orientation overrides attentive social posture")
	sheep.visual.configure_care_zones(water, Vector3(40, 0, 40), Vector3(40, 0, -40))
	await frames(30)
	check(sheep.visual.care_pose() == &"graze", "Actual grazing pose overrides attentive posture")
	sheep.recruit(shepherd)
	check(sheep.social_comfort() > 0.99, "Repeated local calls do not discard established relaxed posture")
	var new_leader := Node3D.new()
	scope.add_child(new_leader)
	new_leader.position = shepherd.position
	sheep.recruit(new_leader)
	check(sheep.social_comfort() == 0.0 and sheep.following, "Changing shepherd resets only the transient pose")
	scope.queue_free()
	lone_scope.queue_free()
	await process_frame
	print("SHEEP SOCIAL RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
