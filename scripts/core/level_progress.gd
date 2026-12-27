extends RefCounted
## Separate optional level progress; the original save_v1 schema is untouched.
const Save := preload("res://scripts/core/save_service.gd")
const State := preload("res://scripts/core/chapter_state.gd")
const DEFAULT_PATH := "user://levels_v1.json"
var checkpoint_path: String
var path: String

func _init(checkpoint := Save.DEFAULT_PATH, progress := DEFAULT_PATH) -> void:
	checkpoint_path = checkpoint
	path = progress

func _valid_path() -> bool:
	return path.begins_with("user://") and path.get_base_dir() == "user://" and path.get_file().ends_with(".json") and path != checkpoint_path

func unlocked(level: int) -> bool:
	if level == 1: return true
	var saved := Save.new(checkpoint_path).load_checkpoint()
	if saved.is_empty() or saved.stage != State.Stage.COMPLETE: return false
	if level == 2: return true
	return level == 3 and chapter_two_complete()

func chapter_two_complete() -> bool:
	if not _valid_path() or not FileAccess.file_exists(path): return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() > 256: return false
	var data: Variant = JSON.parse_string(f.get_as_text())
	return data is Dictionary and data.size() == 2 and data.get("version") == 1 and typeof(data.get("chapter_two_complete")) == TYPE_BOOL and data.get("chapter_two_complete") == true

func mark_two_complete() -> bool:
	if not _valid_path() or not unlocked(2): return false
	var temp := path + ".tmp"
	var f := FileAccess.open(temp, FileAccess.WRITE)
	if f == null: return false
	f.store_string(JSON.stringify({"version": 1, "chapter_two_complete": true}))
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
