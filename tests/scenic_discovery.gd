extends SceneTree

const World := preload("res://scenes/world/world_map.tscn")
const Player := preload("res://scenes/player/player.tscn")
const Controls := preload("res://scripts/core/controls.gd")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Scenic := preload("res://scripts/world/scenic_discovery.gd")
const Router := preload("res://scripts/player/interaction.gd")
const Other := preload("res://resources/dialogues/jesse_fr.tres")
var checks := 0
var failures := 0
var event_count := 0
var flock_calls := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func wait_ticks(count: int) -> void:
	for i in range(count):
		await physics_frame

func press_action() -> void:
	Input.action_press("call_flock")
	await wait_ticks(2)
	Input.action_release("call_flock")
	await process_frame

func count_colliders(node: Node) -> int:
	var count := 1 if node is CollisionObject3D or node is CollisionShape3D else 0
	for child in node.get_children():
		count += count_colliders(child)
	return count

func run() -> void:
	Controls.install()
	var chapter := Node3D.new()
	root.add_child(chapter)
	chapter.add_child(World.instantiate())
	var actor := Player.instantiate()
	actor.position = Vector3(0, 0.1, 25)
	chapter.add_child(actor)
	var presenter := Presenter.new()
	chapter.add_child(presenter)
	var scenic := Scenic.new()
	scenic.actor = actor
	scenic.presenter = presenter
	chapter.add_child(scenic)
	scenic.discovered.connect(func(): event_count += 1)
	actor.flock_called.connect(func(_origin: Vector3): flock_calls += 1)
	await wait_ticks(3)
	check(scenic.position == Scenic.LOCATION and scenic.position.distance_to(Vector3(0, 0, 25)) > 12.0, "Discovery in separate southwest grove, away from pen")
	check(count_colliders(scenic) == 0, "Trail and limestone landmark do not add collisions")
	check(scenic.get_node("OliveTrail") is MeshInstance3D and scenic.get_node("LimestoneLandmark") is MeshInstance3D, "Original two-mesh low-poly scenery")
	var triangle_count := 0
	for mesh_name in ["OliveTrail", "LimestoneLandmark"]:
		var mesh := scenic.get_node(mesh_name) as MeshInstance3D
		var arrays := mesh.mesh.surface_get_arrays(0)
		triangle_count += arrays[Mesh.ARRAY_VERTEX].size() / 3
		check(arrays[Mesh.ARRAY_COLOR].size() == arrays[Mesh.ARRAY_VERTEX].size(), "%s has original per-vertex palette" % mesh_name)
	check(triangle_count > 100 and triangle_count < 500, "Scenery triangle budget: %d" % triangle_count)
	var space := scenic.get_world_3d().direct_space_state
	for i in range(Scenic.WAYPOINTS.size() - 1):
		var from: Vector3 = scenic.global_position + Scenic.WAYPOINTS[i] + Vector3.UP
		var to: Vector3 = scenic.global_position + Scenic.WAYPOINTS[i + 1] + Vector3.UP
		var query := PhysicsRayQueryParameters3D.create(from, to, 1)
		check(space.intersect_ray(query).is_empty(), "Authored route segment %d has no static obstruction" % i)
	check(not scenic.visited and not scenic.can_interact(actor), "Optional discovery inactive at pen")
	check(actor.interaction.nearest_target(actor) == null, "Flock action not intercepted at pen")
	await press_action()
	check(flock_calls == 1, "Normal flock calling retained")
	await wait_ticks(24)
	actor.global_position = Scenic.LOCATION + Vector3(1.7, 0.1, 0.0)
	await wait_ticks(3)
	check(scenic.can_interact(actor) and actor.interaction.nearest_target(actor) == scenic, "Discovery is available through actual action router")
	check(not scenic.can_interact(null), "Invalid or unrelated actor rejected")
	check(scenic.interaction_caption() == "Découvrir", "Contextual mobile action")
	check(presenter.open_dialogue(Other) and not scenic.can_interact(actor), "Unrelated modal blocks reflection")
	presenter.close_dialogue(true)
	check(not scenic.visited and event_count == 0, "Unrelated dialogue never counts discovery")
	await press_action()
	check(presenter.is_active() and presenter.current.dialogue_id == Scenic.REFLECTION_ID and paused, "Action opens existing modal and pauses play")
	check(presenter.current.biblical_reference.contains("Jean 10") and presenter.current.lines[0].contains("imaginée"), "Reflection explicit fiction and later biblical link")
	presenter.close_dialogue(false)
	check(not scenic.visited and event_count == 0 and not paused, "Cancellation is safe; may retry")
	await wait_ticks(24)
	await press_action()
	presenter.advance()
	check(not scenic.visited and event_count == 0, "Intermediate page not complete")
	presenter.advance()
	check(scenic.visited and event_count == 1 and not paused, "Complete reading records once and resumes")
	check(not scenic.can_interact(actor) and actor.interaction.nearest_target(actor) == null, "Completed discovery relinquishes flock action")
	await wait_ticks(24)
	await press_action()
	check(flock_calls == 2 and event_count == 1, "Revisit cannot duplicate discovery or intercept flock")
	check(scenic._hint.text == "Sentier découvert", "Visible local completion feedback")
	chapter.free()
	await process_frame
	print("SCENIC DISCOVERY RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
