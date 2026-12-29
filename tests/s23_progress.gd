extends SceneTree
const Save := preload("res://scripts/core/save_service.gd")
const State := preload("res://scripts/core/chapter_state.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const CHECKPOINT := "user://test_s23_progress_checkpoint.json"
const LEVELS := "user://test_s23_progress_levels.json"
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
	check(not progress.unlocked(10) and not progress.unlocked(11) and not progress.unlocked(12), "New chapters locked")
	check(not progress.mark_ten_complete() and not progress.mark_eleven_complete() and not progress.mark_twelve_complete(), "Cannot skip")
	check(save.save_checkpoint(State.Stage.COMPLETE, range(10)), "Seed shepherd completion")
	var legacy := {"version":5}
	for flag in Progress.FLAGS.slice(0,8):
		legacy[flag] = true
	seed_progress(legacy)
	var original := FileAccess.get_file_as_string(LEVELS)
	check(progress.unlocked(10) and not progress.unlocked(11), "V5 unlocks chapter 10 only")
	check(not progress.chapter_ten_complete() and not progress.chapter_eleven_complete() and not progress.chapter_twelve_complete(), "Legacy defaults")
	check(FileAccess.get_file_as_string(LEVELS) == original, "V5 read is non-destructive")
	check(not progress.mark_eleven_complete() and not progress.mark_twelve_complete(), "Cannot complete ahead")
	check(progress.mark_ten_complete() and progress.unlocked(11), "Ten unlocks eleven")
	check(progress._read().version == 6 and progress.chapter_nine_complete(), "Version 6 preserves prior flags")
	check(progress.mark_eleven_complete() and progress.unlocked(12), "Eleven unlocks twelve")
	check(progress.mark_twelve_complete() and progress.chapter_twelve_complete(), "Twelve completes")
	check(not progress.unlocked(13) and not progress.unlocked(0), "No nonexistent chapters")
	check(progress.mark_two_complete() and progress.chapter_twelve_complete(), "Replay preserves twelve")
	var malformed := progress._read()
	malformed["chapter_eleven_complete"] = false
	seed_progress(malformed)
	check(not progress.chapter_twelve_complete() and not progress.unlocked(12), "Reject nonsequential version 6")
	malformed["chapter_eleven_complete"] = true
	malformed["chapter_twelve_complete"] = "true"
	seed_progress(malformed)
	check(not progress.chapter_twelve_complete(), "Reject type mismatch")
	check(progress.clear() and save.clear(), "Cleanup")
	print("S23 PROGRESS RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
