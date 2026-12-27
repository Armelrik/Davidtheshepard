extends SceneTree

const Needs := preload("res://scripts/animals/sheep_needs.gd")
const Monitor := preload("res://scripts/animals/flock_needs_monitor.gd")

class TestSheep extends CharacterBody3D:
	var sheep_id := 0
	var commanded_speed := 0.0
	func _physics_process(_delta: float) -> void:
		velocity = Vector3(commanded_speed, 0.0, 0.0)
		move_and_slide()

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func _run() -> void:
	_test_state()
	await _test_monitor()
	print("SHEEP NEEDS RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _test_state() -> void:
	var model := Needs.new()
	var starting := model.snapshot()
	model.advance(0.0, true, true, true, 0.0)
	model.advance(-10.0, true, true, true, 0.0)
	model.advance(INF, true, true, true, 0.0)
	model.advance(10.0, true, true, true, NAN)
	check(model.snapshot() == starting, "Invalid deltas/speeds must have no effect")
	model.advance(120.0, false, false, false, 3.0)
	var worn := model.snapshot()
	check(worn.satiety < starting.satiety and worn.hydration < starting.hydration and worn.energy < starting.energy,
		"Time away from landmarks reduces well-being")
	model.advance(5.0, true, false, false, 0.0)
	var fed := model.snapshot()
	check(fed.satiety > worn.satiety and fed.hydration < worn.hydration and fed.energy < worn.energy,
		"Pasture improves only satiety")
	model.advance(5.0, false, true, false, 0.0)
	var watered := model.snapshot()
	check(watered.hydration > fed.hydration and watered.satiety < fed.satiety and watered.energy < fed.energy,
		"Water improves only hydration")
	model.advance(5.0, false, false, true, 3.0)
	var running := model.snapshot()
	check(running.energy < watered.energy, "Running at the pen is not rest")
	model.advance(5.0, false, false, true, 0.2)
	var rested := model.snapshot()
	check(rested.energy > running.energy and rested.satiety < running.satiety and rested.hydration < running.hydration,
		"Slow movement at the pen restores only energy")
	model.advance(10000.0, false, false, false, 3.0)
	check(model.snapshot() == {"satiety": 0.0, "hydration": 0.0, "energy": 0.0}, "All needs clamp to zero")
	model.advance(10000.0, true, true, true, 0.0)
	check(model.snapshot() == {"satiety": 100.0, "hydration": 100.0, "energy": 100.0}, "All needs clamp to 100 and recover from zero")
	var copy := model.snapshot()
	copy.satiety = -1.0
	check(model.snapshot().satiety == 100.0, "Snapshot must not expose mutable state")

func _ticks(count: int) -> void:
	for i in range(count):
		await physics_frame
	# Physics frame signal occurs before the body's _physics_process.
	await process_frame

func _test_monitor() -> void:
	var fixture := Node3D.new()
	root.add_child(fixture)
	var pasture := Vector3(24.0, 0.0, 0.0)
	var water := Vector3(-24.0, 0.0, 0.0)
	var pen := Vector3(0.0, 0.0, 24.0)
	var a := TestSheep.new()
	a.sheep_id = 4
	a.position = pasture + Vector3(0.0, 10.0, 0.0)
	fixture.add_child(a)
	var b := TestSheep.new()
	b.sheep_id = 9
	b.position = water
	fixture.add_child(b)
	var duplicate := TestSheep.new()
	duplicate.sheep_id = 4
	fixture.add_child(duplicate)
	var animals: Array[CharacterBody3D] = [a, b, duplicate]
	var monitor := Monitor.new()
	monitor.configure(animals, pasture, water, pen)
	fixture.add_child(monitor)
	check(monitor.process_mode == Node.PROCESS_MODE_PAUSABLE, "Monitor must be pausable")
	check(monitor.snapshot().count == 2, "Duplicate IDs must not create another state")
	var start_a := monitor.needs_for(4)
	var start_b := monitor.needs_for(9)
	check(start_a == start_b and not start_a.is_empty(), "Every unique ID starts healthy")
	check(monitor.needs_for(0).is_empty(), "Unknown ID returns empty state")
	await _ticks(30)
	check(monitor.needs_for(4) == start_a, "No needs update at half a second")
	await _ticks(40)
	var fed: Dictionary = monitor.needs_for(4)
	var watered: Dictionary = monitor.needs_for(9)
	check(fed.satiety > start_a.satiety and fed.hydration < start_a.hydration,
		"Actual pasture proximity restores satiety independently of height")
	check(watered.hydration > start_b.hydration and watered.satiety < start_b.satiety,
		"Water proximity restores hydration for only the separate ID")
	check(is_equal_approx(fed.satiety - start_a.satiety, Needs.SATIETY_RECOVERY), "One complete physics sample")
	var info := monitor.snapshot()
	info.count = 999
	var individual := monitor.needs_for(9)
	individual.energy = -100
	check(monitor.snapshot().count == 2 and monitor.needs_for(9).energy >= 0.0, "Both query snapshots are independent")
	check(monitor.summary_text().contains("couverts"), "Healthy summary is understandable")
	paused = true
	await _ticks(150)
	check(monitor.needs_for(4) == fed and monitor.needs_for(9) == watered,
		"Needs are unchanged throughout an actual SceneTree pause")
	paused = false
	a.global_position = pen
	b.global_position = pen
	b.commanded_speed = 3.0
	await _ticks(70)
	check(a.get_real_velocity().length() < 0.1 and b.get_real_velocity().length() > 2.0, "Fixture has measured rest and movement")
	check(monitor.needs_for(4).energy > fed.energy and monitor.needs_for(9).energy < watered.energy,
		"Rest restoration uses actual planar body speed, not pen proximity alone")
	# Simulate a prolonged walk without waiting real time. Both bodies are at pen.
	# Neither pasture nor water supplies them; moving body cannot rest.
	var feedback: Array[String] = []
	monitor.summary_changed.connect(func(message: String): feedback.append(message))
	monitor._physics_process(200.0)
	var depleted := monitor.snapshot()
	check(depleted.hungry_count == 2 and depleted.thirsty_count == 2 and depleted.tired_count == 1,
		"Aggregate feedback counts individual needs below threshold, not just averages")
	check(monitor.summary_text().contains("faim 2") and monitor.summary_text().contains("soif 2") and monitor.summary_text().contains("fatigue 1"),
		"Summary names the concrete needs and number of sheep")
	check(feedback.size() == 1 and feedback[0] == monitor.summary_text(), "Changes publish new summary")
	monitor._physics_process(1.0)
	check(feedback.size() == 1, "Identical summaries are not re-emitted")
	check(is_instance_valid(a) and is_instance_valid(b) and not a.is_queued_for_deletion() and not b.is_queued_for_deletion(),
		"Unmet needs never remove sheep")
	# A second independently configured monitor must not share per-ID needs.
	var separate := Monitor.new()
	separate.configure(animals, pasture, water, pen)
	fixture.add_child(separate)
	check(separate.needs_for(4) == start_a and monitor.needs_for(4) != start_a, "Separate monitor starts fresh")
	duplicate.queue_free()
	a.queue_free()
	await process_frame
	check(monitor.needs_for(4).is_empty() and monitor.snapshot().count == 1, "Freed animal safely excluded")
	fixture.queue_free()
	await process_frame
