extends SceneTree
const Save := preload("res://scripts/core/save_service.gd")
const State := preload("res://scripts/core/chapter_state.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const CHECKPOINT := "user://test_s21_progress_checkpoint.json"
const LEVELS := "user://test_s21_progress_levels.json"
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + label)
func seed_progress(data: Dictionary) -> void:
	var f := FileAccess.open(LEVELS, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()

func bytes() -> String:
	return FileAccess.get_file_as_string(LEVELS)

func run() -> void:
	var save := Save.new(CHECKPOINT)
	var progress := Progress.new(CHECKPOINT, LEVELS)
	save.clear()
	progress.clear()
	check(not progress.unlocked(6) and not progress.unlocked(7), "New chapters locked")
	check(not progress.mark_six_complete() and not progress.mark_seven_complete(), "Cannot skip")
	check(save.save_checkpoint(State.Stage.COMPLETE, range(10)), "Seed shepherd completion")
	for version in [1,2,3]:
		var data := {"version": version, "chapter_two_complete": true}
		if version >= 2:
			data["chapter_three_complete"] = true
			data["chapter_four_complete"] = true
		if version >= 3: data["chapter_five_complete"] = true
		seed_progress(data)
		var original := bytes()
		check(progress.chapter_two_complete() and progress.unlocked(3), "Legacy version %d readable" % version)
		check(progress.unlocked(6) == (version == 3), "Only completed Goliath unlocks chapter six")
		check(not progress.unlocked(7) and not progress.chapter_six_complete(), "No invented legacy flags")
		check(bytes() == original, "Read is non-destructive")
	check(progress.mark_six_complete() and progress.unlocked(7), "Jonathan unlocks mercy")
	check(progress._read().version == Progress.VERSION and progress.chapter_five_complete(), "Migration preserves older completions")
	check(progress.mark_seven_complete() and progress.chapter_seven_complete(), "Mercy completion saved")
	check(progress.unlocked(8) and not progress.unlocked(9) and not progress.unlocked(0), "Mercy unlocks chapter eight only")
	check(progress.mark_two_complete() and progress.chapter_seven_complete(), "Replay preserves newest flags")
	seed_progress({"version":4,"chapter_two_complete":true,"chapter_three_complete":false,"chapter_four_complete":true,"chapter_five_complete":true,"chapter_six_complete":true,"chapter_seven_complete":true})
	check(not progress.unlocked(6) and not progress.chapter_seven_complete(), "Nonsequential flags rejected")
	seed_progress({"version":3,"chapter_two_complete":true,"chapter_three_complete":true,"chapter_four_complete":true,"chapter_five_complete":true,"chapter_six_complete":true})
	check(not progress.unlocked(6), "Malformed legacy extra flag rejected")
	seed_progress({"version":4,"chapter_two_complete":true,"chapter_three_complete":true,"chapter_four_complete":true,"chapter_five_complete":true,"chapter_six_complete":"true","chapter_seven_complete":true})
	check(not progress.unlocked(6), "Invalid type rejected")
	check(progress.clear() and save.clear(), "Cleanup")
	print("S21 PROGRESS RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
