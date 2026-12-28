extends RefCounted
## Versioned chapter checkpoint, intentionally no arbitrary coordinates or personal data.
const State = preload("res://scripts/core/chapter_state.gd")
const VERSION := 1
const CHAPTER_ID := "chapter_one"
const DEFAULT_PATH := "user://save_v1.json"
const MAX_BYTES := 4096
const DEFAULT_SETTINGS := {"master_volume": 1.0}

var _path: String
var last_message := ""

func _init(path: String = DEFAULT_PATH) -> void:
	_path = path

func _valid_path() -> bool:
	# A caller may use an isolated filename in user:// but never another filesystem location.
	return _path.begins_with("user://") and _path.get_base_dir() == "user://" and _path.get_file().ends_with(".json") and not _path.get_file().begins_with(".")

static func _integer_in_range(value: Variant, lower: int, upper: int) -> bool:
	# JSON decoders may represent integral numbers as floats.
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	var number := float(value)
	return is_finite(number) and number >= lower and number <= upper and number == floorf(number)

static func _valid_settings(value: Variant) -> bool:
	if not value is Dictionary or value.size() != 1 or not value.has("master_volume"):
		return false
	var volume: Variant = value.master_volume
	if typeof(volume) != TYPE_INT and typeof(volume) != TYPE_FLOAT:
		return false
	return is_finite(float(volume)) and float(volume) >= 0.0 and float(volume) <= 1.0

static func _normalize(data: Variant) -> Dictionary:
	if not data is Dictionary or not data.has_all(["version", "chapter", "stage", "recruited_ids", "settings"]) or data.size() != 5:
		return {}
	if not _integer_in_range(data.version, VERSION, VERSION) or data.chapter != CHAPTER_ID:
		return {}
	if not _integer_in_range(data.stage, State.Stage.GATHER, State.Stage.COMPLETE) or not data.recruited_ids is Array or not _valid_settings(data.settings):
		return {}
	var stage := int(data.stage)
	var ids: Array[int] = []
	for id in data.recruited_ids:
		if not _integer_in_range(id, 0, State.FLOCK_SIZE - 1) or ids.has(int(id)):
			return {}
		ids.append(int(id))
	if stage == State.Stage.GATHER and ids.size() >= 9:
		return {}
	if stage >= State.Stage.PASTURE and ids.size() < 9:
		return {}
	if stage >= State.Stage.RETURN and ids.size() != State.FLOCK_SIZE:
		return {}
	ids.sort()
	return {
		"version": VERSION,
		"chapter": CHAPTER_ID,
		"stage": stage,
		"recruited_ids": ids,
		"settings": {"master_volume": float(data.settings.master_volume)}
	}

func load_checkpoint() -> Dictionary:
	if not _valid_path():
		last_message = "Sauvegarde indisponible : nouvelle partie."
		return {}
	if not FileAccess.file_exists(_path):
		last_message = "Nouvelle partie."
		return {}
	var file := FileAccess.open(_path, FileAccess.READ)
	if file == null:
		last_message = "Sauvegarde indisponible : nouvelle partie."
		return {}
	if file.get_length() > MAX_BYTES:
		file.close()
		last_message = "Sauvegarde invalide : nouvelle partie."
		return {}
	var json := JSON.new()
	var result := json.parse(file.get_as_text())
	file.close()
	if result != OK:
		last_message = "Sauvegarde illisible : nouvelle partie."
		return {}
	var data := _normalize(json.data)
	last_message = "Progression retrouvée." if not data.is_empty() else "Sauvegarde invalide : nouvelle partie."
	return data

func save_checkpoint(stage: int, recruited_ids: Array, settings: Dictionary = DEFAULT_SETTINGS) -> bool:
	last_message = "Sauvegarde indisponible."
	if not _valid_path():
		return false
	var data := _normalize({
		"version": VERSION,
		"chapter": CHAPTER_ID,
		"stage": stage,
		"recruited_ids": recruited_ids,
		"settings": settings
	})
	if data.is_empty():
		return false
	var temp := _path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		DirAccess.remove_absolute(temp)
		return false
	# Same filesystem, atomic replacement. Never delete the previous checkpoint first.
	if DirAccess.rename_absolute(temp, _path) != OK:
		DirAccess.remove_absolute(temp)
		return false
	last_message = "Progression sauvegardée."
	return true

func clear() -> bool:
	if not _valid_path():
		last_message = "Impossible d’effacer la sauvegarde."
		return false
	var temp := _path + ".tmp"
	if FileAccess.file_exists(temp) and DirAccess.remove_absolute(temp) != OK:
		last_message = "Impossible d’effacer la sauvegarde."
		return false
	if FileAccess.file_exists(_path) and DirAccess.remove_absolute(_path) != OK:
		last_message = "Impossible d’effacer la sauvegarde."
		return false
	last_message = "Nouvelle partie."
	return true
