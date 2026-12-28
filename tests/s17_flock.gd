extends SceneTree
## S17: the shepherd's call has a temporary, visual-only response.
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

func sheep(id: int) -> CharacterBody3D:
	var a := SheepScene.instantiate() as CharacterBody3D
	a.sheep_id = id
	root.add_child(a)
	a.set_physics_process(false)
	return a

func step(v: Node3D, frames: int, speed: float = 0.0) -> void:
	for i in range(frames):
		v.update_pose(1.0 / 60.0, speed, true)

func assert_ears(v: Node3D, minimum: float, maximum: float) -> bool:
	var left := v.get_node("Head/EarLeft") as MeshInstance3D
	var right := v.get_node("Head/EarRight") as MeshInstance3D
	return -left.rotation.z >= minimum and -left.rotation.z <= maximum and right.rotation.z >= minimum and right.rotation.z <= maximum

func run() -> void:
	var leader := Node3D.new()
	root.add_child(leader)
	var animal := sheep(9)
	var twin := sheep(9)
	var v: Node3D = animal.visual
	var t: Node3D = twin.visual
	var location := animal.transform
	var collider := animal.get_node("Collision") as CollisionShape3D
	var shape := collider.shape
	var collision_transform := collider.transform
	var head := v.get_node("Head") as MeshInstance3D
	var twin_head := t.get_node("Head") as MeshInstance3D
	var mesh := head.mesh
	check(not animal.following and animal.lost_marker.visible, "Lost sheep keeps its indicator before recruitment")
	animal.recruit(leader)
	check(animal.following and animal.leader == leader and not animal.lost_marker.visible, "Existing recruitment remains immediate")
	step(v, 18)
	step(t, 18)
	check(assert_ears(v, 0.40, 0.48) and not assert_ears(t, 0.25, 0.48), "A newly recruited sheep perks both ears in response to David")
	check(head.rotation.x > 0.09 and head.position.y > twin_head.position.y + 0.015, "Stationary recruited sheep raises its head gently")
	check(v.care_pose() == &"idle" and animal.transform == location and animal.velocity == Vector3.ZERO, "Response does not displace body or change care state")
	check(collider.shape == shape and collider.transform == collision_transform and head.mesh == mesh and v.get_child_count() == 7, "No new meshes or collision changes")
	var ear := v.get_node("Head/EarLeft") as MeshInstance3D
	var previous := ear.transform
	v.update_pose(-1.0, 0.0, true)
	v.update_pose(1.0, NAN, true)
	check(ear.transform == previous, "Invalid samples leave the transient pose untouched")
	step(v, 50)
	animal.recruit(leader)
	step(v, 70)
	check(not assert_ears(v, 0.25, 0.48) and absf(head.rotation.x) < 0.001, "Repeated recruit of same leader does not extend the reaction; idle returns")
	var next_leader := Node3D.new()
	root.add_child(next_leader)
	animal.recruit(next_leader)
	step(v, 25, 3.2)
	check(v.care_pose() == &"walk" and absf(v.get_child(2).rotation.x) <= 0.5 and absf(head.rotation.x) < 0.12, "Actual movement retains precedence, even during attention")
	var water := Vector3(3.0, 0.0, 0.0)
	v.configure_care_zones(Vector3(0, 0, 40), water, Vector3(0, 0, -40))
	v.acknowledge_call()
	step(v, 30)
	check(v.care_pose() == &"drink" and head.rotation.x < -0.90, "Water care pose still lowers the muzzle during a call response")
	check(animal.transform == location and animal.velocity == Vector3.ZERO and collider.shape == shape and not twin.following, "Visual-only response never moves bodies or auto-recruits peers")
	animal.queue_free()
	twin.queue_free()
	leader.queue_free()
	next_leader.queue_free()
	await process_frame
	print("S17 FLOCK RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
