extends RefCounted
## Versioned, chapter completion flags only. Read legacy v1 and v2 without touching disk.
const Save := preload("res://scripts/core/save_service.gd")
const State := preload("res://scripts/core/chapter_state.gd")
const DEFAULT_PATH := "user://levels_v1.json"
const VERSION := 3
var checkpoint_path: String
var path: String

func _init(checkpoint := Save.DEFAULT_PATH, progress := DEFAULT_PATH) -> void:
	checkpoint_path = checkpoint
	path = progress

func _valid_path() -> bool:
	return path.begins_with("user://") and path.get_base_dir() == "user://" and path.get_file().ends_with(".json") and not path.get_file().begins_with(".") and path != checkpoint_path

func unlocked(level: int) -> bool:
	if level == 1: return true
	if level < 2 or level > 5: return false
	var saved := Save.new(checkpoint_path).load_checkpoint()
	if saved.is_empty() or saved.stage != State.Stage.COMPLETE: return false
	if level == 2: return true
	var data := _read()
	if data.is_empty() or not data.chapter_two_complete: return false
	return level == 3 or (level == 4 and data.chapter_three_complete) or (level == 5 and data.chapter_four_complete)

func _read() -> Dictionary:
	if not _valid_path() or not FileAccess.file_exists(path): return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() > 512: return {}
	var data: Variant = JSON.parse_string(f.get_as_text())
	if not data is Dictionary: return {}
	var version: Variant = data.get("version")
	if typeof(version) != TYPE_INT and typeof(version) != TYPE_FLOAT: return {}
	if not is_finite(float(version)): return {}
	if version == 1 and data.size() == 2 and typeof(data.get("chapter_two_complete")) == TYPE_BOOL and data.chapter_two_complete:
		return {"version": VERSION, "chapter_two_complete": true, "chapter_three_complete": false, "chapter_four_complete": false, "chapter_five_complete": false}
	if version == 2 and data.size() == 4:
		for flag in ["chapter_two_complete", "chapter_three_complete", "chapter_four_complete"]:
			if typeof(data.get(flag)) != TYPE_BOOL: return {}
		data["chapter_five_complete"] = false
		data["version"] = VERSION
		version = VERSION
	if version != VERSION or data.size() != 5: return {}
	for flag in ["chapter_two_complete", "chapter_three_complete", "chapter_four_complete", "chapter_five_complete"]:
		if typeof(data.get(flag)) != TYPE_BOOL: return {}
	if data.chapter_three_complete and not data.chapter_two_complete: return {}
	if data.chapter_four_complete and not data.chapter_three_complete: return {}
	if data.chapter_five_complete and not data.chapter_four_complete: return {}
	return data

func chapter_two_complete() -> bool:
	return bool(_read().get("chapter_two_complete", false))

func chapter_three_complete() -> bool:
	return bool(_read().get("chapter_three_complete", false))

func chapter_four_complete() -> bool:
	return bool(_read().get("chapter_four_complete", false))

func chapter_five_complete() -> bool:
	return bool(_read().get("chapter_five_complete", false))

func mark_five_complete() -> bool:
	return _mark(5)

func mark_two_complete() -> bool:
	return _mark(2)

func mark_three_complete() -> bool:
	return _mark(3)

func mark_four_complete() -> bool:
	return _mark(4)

func _mark(level: int) -> bool:
	if not _valid_path() or not unlocked(level): return false
	var data := _read()
	if data.is_empty():
		data = {"version": VERSION, "chapter_two_complete": false, "chapter_three_complete": false, "chapter_four_complete": false, "chapter_five_complete": false}
	data[["chapter_two_complete", "chapter_three_complete", "chapter_four_complete", "chapter_five_complete"][level - 2]] = true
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
