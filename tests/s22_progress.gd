extends SceneTree
const Save := preload("res://scripts/core/save_service.gd")
const State := preload("res://scripts/core/chapter_state.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const CHECKPOINT := "user://test_s22_progress_checkpoint.json"
const LEVELS := "user://test_s22_progress_levels.json"
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + label)

func seed_progress(data: Dictionary) -> void:
	var file := FileAccess.open(LEVELS, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

func run() -> void:
	var save := Save.new(CHECKPOINT)
	var progress := Progress.new(CHECKPOINT, LEVELS)
	save.clear()
	progress.clear()
	check(not progress.unlocked(8) and not progress.unlocked(9), "New chapters locked")
	check(not progress.mark_eight_complete() and not progress.mark_nine_complete(), "Cannot skip")
	check(save.save_checkpoint(State.Stage.COMPLETE, range(10)), "Seed shepherd completion")
	var legacy := {"version":4}
	for flag in Progress.FLAGS.slice(0,6):
		legacy[flag] = true
	seed_progress(legacy)
	var original := FileAccess.get_file_as_string(LEVELS)
	check(progress.unlocked(8) and not progress.unlocked(9), "V4 unlocks chapter 8 only")
	check(not progress.chapter_eight_complete() and not progress.chapter_nine_complete(), "Legacy defaults")
	check(FileAccess.get_file_as_string(LEVELS) == original, "V4 read is non-destructive")
	check(not progress.mark_nine_complete(), "Cannot complete nine before eight")
	check(progress.mark_eight_complete() and progress.unlocked(9), "Eight unlocks nine")
	check(progress._read().version == Progress.VERSION and progress.chapter_seven_complete(), "Version 5 preserves prior flags")
	check(progress.mark_nine_complete() and progress.chapter_nine_complete(), "Nine completes")
	check(progress.unlocked(10) and not progress.unlocked(11) and not progress.unlocked(0), "Nine unlocks chapter ten only")
	check(progress.mark_two_complete() and progress.chapter_nine_complete(), "Replay preserves nine")
	var malformed := progress._read()
	malformed["chapter_eight_complete"] = false
	seed_progress(malformed)
	check(not progress.chapter_nine_complete() and not progress.unlocked(9), "Reject nonsequential new version")
	malformed["chapter_eight_complete"] = true
	malformed["chapter_nine_complete"] = "true"
	seed_progress(malformed)
	check(not progress.chapter_nine_complete(), "Reject type mismatch")
	check(progress.clear() and save.clear(), "Cleanup")
	print("S22 PROGRESS RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
