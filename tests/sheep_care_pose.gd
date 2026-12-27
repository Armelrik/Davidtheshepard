extends SceneTree
## AI-06: expressive care poses use the real rig, actual zone centres and speed.
const SheepScene := preload("res://scenes/animals/sheep.tscn")
const PASTURE := Vector3(0, 0, -25)
const WATER := Vector3(-27, 0, -4)
const PEN := Vector3(0, 0, 25)

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func step_pose(visual: Node3D, count: int, speed: float, recruited: bool = true) -> void:
	for i in range(count):
		visual.update_pose(1.0 / 60.0, speed, recruited)

func nose_y(head: MeshInstance3D) -> float:
	return (head.transform * Vector3(0, -0.082, -0.504)).y

func run() -> void:
	var animal := SheepScene.instantiate() as CharacterBody3D
	root.add_child(animal)
	animal.set_physics_process(false)
	var visual: Node3D = animal.visual
	var body: MeshInstance3D = visual.get_node("Fleece")
	var head: MeshInstance3D = visual.get_node("Head")
	var shape := animal.get_node("Collision") as CollisionShape3D
	var collision_transform := shape.transform
	var collision_resource := shape.shape
	var mesh := body.mesh
	visual.configure_care_zones(PASTURE, WATER, PEN)

	animal.position = Vector3(4, 0.1, 0)
	step_pose(visual, 120, 0.0, false)
	check(visual.care_pose() == &"idle", "Configured sheep stand calmly away from all care zones")
	check(head.position.y > 0.75 and absf(head.rotation.x) < 0.001, "Idle head upright")

	animal.position = PASTURE + Vector3(7, 0.1, 0)
	var minimum := INF
	var maximum := -INF
	for i in range(500):
		visual.update_pose(1.0 / 60.0, 0.0, true)
		minimum = minf(minimum, nose_y(head))
		maximum = maxf(maximum, nose_y(head))
	check(visual.care_pose() == &"graze", "Recruited sheep graze inside pasture when stationary")
	check(minimum > 0.03 and minimum < 0.25 and maximum > 0.55, "Grazing cycle lowers and raises the muzzle without clipping")

	animal.position = WATER + Vector3(5, 0.1, 0)
	visual.rotation.y = 0.0
	step_pose(visual, 180, 0.0, true)
	check(visual.care_pose() == &"drink", "Stationary sheep at the actual spring drink")
	check(nose_y(head) > 0.035 and nose_y(head) < 0.25, "Drinking muzzle stays low above the ground")
	var facing := -visual.global_transform.basis.z
	check(facing.dot(Vector3.LEFT) > 0.99, "Drinking sheep face the water")
	var low := INF
	var high := -INF
	for i in range(120):
		visual.update_pose(1.0 / 60.0, 0.0, true)
		low = minf(low, nose_y(head))
		high = maxf(high, nose_y(head))
	check(low > 0.035 and high - low > 0.008 and high < 0.30, "Gentle sustained drinking nods without clipping")

	animal.position = WATER + Vector3(8, 0.1, 0)
	step_pose(visual, 120, 0.0)
	check(visual.care_pose() == &"idle", "Outside visible water radius sheep do not mime drinking")
	check(head.position.y > 0.75, "Leaving water restores upright head")

	animal.position = PEN + Vector3(3, 0.1, 0)
	var hoof_floor := INF
	for i in range(180):
		visual.update_pose(1.0 / 60.0, 0.0, true)
		for j in range(2, 6):
			var leg := visual.get_child(j) as MeshInstance3D
			var foot := leg.transform * Vector3(0, -0.463, -0.019)
			var pitch := leg.rotation.x
			var support := Vector2(0.057 * cos(pitch), 0.115 * sin(pitch)).length()
			hoof_floor = minf(hoof_floor, foot.y - support)
	check(visual.care_pose() == &"rest", "Stationary sheep in pen rest")
	check(body.position.y < -0.19 and head.position.y < 0.59, "Fleece and head settle into resting huddle")
	check(absf(visual.get_child(2).rotation.x) > 1.0 and absf(visual.get_child(5).rotation.x) > 1.0, "Rest pose tucks front and rear legs")
	check(hoof_floor > -0.002, "Folded hooves stay above the ground during rest transitions")

	var before_motion := animal.transform
	visual.update_pose(1.0 / 60.0, 3.2, true)
	check(visual.care_pose() == &"walk", "Moving sheep immediately cancel rest")
	check(body.position.y > -0.03 and absf(visual.get_child(2).rotation.x) < 0.51, "Moving while in pen unfolds the legs")
	step_pose(visual, 60, 3.2, true)
	check(absf(head.rotation.x) < 0.12 and head.position.y > 0.74, "Moving pose lifts the head")
	check(animal.transform == before_motion and animal.velocity == Vector3.ZERO, "Visual poses never write the physical body's transform or velocity")
	check(shape.transform == collision_transform and shape.shape == collision_resource, "Physical collision is untouched")
	check(visual.get_child_count() == 7 and body.mesh == mesh, "No extra geometry or mesh reconstruction")

	animal.position = PASTURE
	step_pose(visual, 30, 0.35)
	check(visual.care_pose() == &"walk", "Walking wins over pasture at slow movement speed")
	animal.position = WATER
	step_pose(visual, 30, 0.35)
	check(visual.care_pose() == &"walk", "Walking wins over drinking at slow movement speed")
	animal.position = PEN
	step_pose(visual, 30, 0.35)
	check(visual.care_pose() == &"walk", "Walking wins over rest at slow movement speed")
	visual.update_pose(0.0, 0.0, true)
	check(visual.care_pose() == &"walk", "Invalid zero delta is ignored")
	animal.queue_free()
	await process_frame
	print("SHEEP CARE POSE RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
