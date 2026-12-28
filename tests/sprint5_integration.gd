extends SceneTree
# Integration on the actual chapter; never becomes current_scene, so no save is written.
const Chapter := preload("res://scenes/world/chapter_one.tscn")
const State := preload("res://scripts/core/chapter_state.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		failures += 1

func run() -> void:
	var chapter := Chapter.instantiate()
	root.add_child(chapter)
	for i in range(65):
		await physics_frame
	var monitor = chapter.needs_monitor
	var journal = chapter.journal
	check(monitor.snapshot().count == 10, "Monitor observes ten real chapter sheep")
	check(chapter.hud.direction_label.text.contains(monitor.summary_text()), "HUD shows current care summary")
	check(journal.unlocked_page_count() == 1, "Initial journal page only")
	var original: Dictionary = monitor.snapshot()
	check(journal.open_journal() and paused, "Journal opens and pauses actual chapter")
	for i in range(65):
		await physics_frame
	check(monitor.snapshot() == original, "Care simulation pauses while journal is open")
	check(chapter.state.stage == State.Stage.GATHER, "Journal does not advance quest")
	journal.close_journal()
	check(not paused, "Journal returns to play")
	chapter.call_flock(chapter.player.global_position)
	for i in range(5):
		await physics_frame
	check(chapter.recruited_count() == 9, "Initial flock call still works")
	check(chapter.state.stage == State.Stage.PASTURE and journal.unlocked_page_count() == 2, "Real milestone unlocks the next page")
	check(chapter.state.restore_stage(State.Stage.RETURN), "Valid checkpoint stage restore")
	chapter.refresh_hud()
	check(journal.unlocked_page_count() == 5, "Restored checkpoint updates journal")
	check(chapter.state.restore_stage(State.Stage.GATHER), "Earlier stage restore")
	chapter.refresh_hud()
	check(journal.unlocked_page_count() == 1, "Earlier restore removes later pages")
	chapter.queue_free()
	await process_frame
	print("SPRINT5 INTEGRATION RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
