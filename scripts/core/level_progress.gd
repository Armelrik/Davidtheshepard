extends RefCounted
## Versioned, sequential completion flags. Read legacy v1–v5 without touching disk.
const Save := preload("res://scripts/core/save_service.gd")
const State := preload("res://scripts/core/chapter_state.gd")
const DEFAULT_PATH := "user://levels_v1.json"
const VERSION := 6
const MAX_CHAPTER := 12
const FLAGS := ["chapter_two_complete", "chapter_three_complete", "chapter_four_complete", "chapter_five_complete", "chapter_six_complete", "chapter_seven_complete", "chapter_eight_complete", "chapter_nine_complete", "chapter_ten_complete", "chapter_eleven_complete", "chapter_twelve_complete"]
var checkpoint_path: String
var path: String

func _init(checkpoint := Save.DEFAULT_PATH, progress := DEFAULT_PATH) -> void:
	checkpoint_path = checkpoint
	path = progress

func _valid_path() -> bool:
	return path.begins_with("user://") and path.get_base_dir() == "user://" and path.get_file().ends_with(".json") and not path.get_file().begins_with(".") and path != checkpoint_path

func unlocked(level: int) -> bool:
	if level == 1: return true
	if level < 2 or level > MAX_CHAPTER: return false
	var saved := Save.new(checkpoint_path).load_checkpoint()
	if saved.is_empty() or saved.stage != State.Stage.COMPLETE: return false
	if level == 2: return true
	return bool(_read().get(FLAGS[level - 3], false))

func _empty_progress() -> Dictionary:
	var data := {"version": VERSION}
	for flag in FLAGS:
		data[flag] = false
	return data

func _read() -> Dictionary:
	if not _valid_path() or not FileAccess.file_exists(path): return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() > 512: return {}
	var raw: Variant = JSON.parse_string(f.get_as_text())
	if not raw is Dictionary: return {}
	var version: Variant = raw.get("version")
	if typeof(version) != TYPE_INT and typeof(version) != TYPE_FLOAT: return {}
	if not is_finite(float(version)) or float(version) != floorf(float(version)): return {}
	var flag_count := 0
	match int(version):
		1: flag_count = 1
		2: flag_count = 3
		3: flag_count = 4
		4: flag_count = 6
		5: flag_count = 8
		6: flag_count = FLAGS.size()
		_: return {}
	if raw.size() != flag_count + 1: return {}
	var data := _empty_progress()
	var previous := true
	for i in range(flag_count):
		var value: Variant = raw.get(FLAGS[i])
		if typeof(value) != TYPE_BOOL or (value and not previous): return {}
		data[FLAGS[i]] = value
		previous = value
	if version == 1 and not data.chapter_two_complete: return {}
	return data

func chapter_two_complete() -> bool:
	return bool(_read().get(FLAGS[0], false))

func chapter_three_complete() -> bool:
	return bool(_read().get(FLAGS[1], false))

func chapter_four_complete() -> bool:
	return bool(_read().get(FLAGS[2], false))

func chapter_five_complete() -> bool:
	return bool(_read().get(FLAGS[3], false))

func chapter_six_complete() -> bool:
	return bool(_read().get(FLAGS[4], false))

func chapter_seven_complete() -> bool:
	return bool(_read().get(FLAGS[5], false))

func chapter_eight_complete() -> bool:
	return bool(_read().get(FLAGS[6], false))

func chapter_nine_complete() -> bool:
	return bool(_read().get(FLAGS[7], false))

func chapter_ten_complete() -> bool:
	return bool(_read().get(FLAGS[8], false))

func chapter_eleven_complete() -> bool:
	return bool(_read().get(FLAGS[9], false))

func chapter_twelve_complete() -> bool:
	return bool(_read().get(FLAGS[10], false))

func mark_two_complete() -> bool:
	return _mark(2)

func mark_three_complete() -> bool:
	return _mark(3)

func mark_four_complete() -> bool:
	return _mark(4)

func mark_five_complete() -> bool:
	return _mark(5)

func mark_six_complete() -> bool:
	return _mark(6)

func mark_seven_complete() -> bool:
	return _mark(7)

func mark_eight_complete() -> bool:
	return _mark(8)

func mark_nine_complete() -> bool:
	return _mark(9)

func mark_ten_complete() -> bool:
	return _mark(10)

func mark_eleven_complete() -> bool:
	return _mark(11)

func mark_twelve_complete() -> bool:
	return _mark(12)

func _mark(level: int) -> bool:
	if not _valid_path() or level < 2 or level > MAX_CHAPTER or not unlocked(level): return false
	var data := _read()
	if data.is_empty():
		data = _empty_progress()
	data[FLAGS[level - 2]] = true
	var temp := path + ".tmp"
	var f := FileAccess.open(temp, FileAccess.WRITE)
	if f == null: return false
	f.store_string(JSON.stringify(data))
	f.flush()
	var error := f.get_error()
	f.close()
	if error != OK or DirAccess.rename_absolute(temp, path) != OK:
		DirAccess.remove_absolute(temp)
		return false
	return true

func clear() -> bool:
	if not _valid_path(): return false
	for file in [path + ".tmp", path]:
		if FileAccess.file_exists(file) and DirAccess.remove_absolute(file) != OK: return false
	return true
