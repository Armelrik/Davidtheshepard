extends SceneTree
const Chapter := preload("res://scenes/world/chapter_one.tscn")
const State := preload("res://scripts/core/chapter_state.gd")
const Marker := preload("res://scripts/world/objective_marker.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
func run() -> void:
	var chapter := Chapter.instantiate()
	root.add_child(chapter)
	await process_frame
	chapter.set_physics_process(false)
	check(chapter.beacon is Marker, "Chapter one uses compact marker")
	check(not chapter.beacon.visible, "Gather marker hidden")
	for stage in [State.Stage.PASTURE, State.Stage.WATER, State.Stage.LOST, State.Stage.RETURN]:
		chapter.state.restore_stage(stage)
		chapter.refresh_hud()
		check(chapter.beacon.visible and chapter.beacon.position.is_equal_approx(chapter.current_goal()), "Destination unchanged for stage %d" % stage)
	chapter.state.restore_stage(State.Stage.COMPLETE)
	chapter.refresh_hud()
	check(not chapter.beacon.visible, "Complete marker hidden")
	chapter.free()
	print("CHAPTER ONE MARKER: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
