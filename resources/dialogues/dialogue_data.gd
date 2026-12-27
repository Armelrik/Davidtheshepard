extends Resource
## Locale-specific text; stable dialogue and line identifiers are not UI labels.
## Another locale can supply a Resource with the same identifiers.
@export var dialogue_id: StringName
@export var locale: StringName = &"fr"
@export var speaker_name: String
@export var line_ids: PackedStringArray = []
@export_multiline var lines: PackedStringArray = []
@export var biblical_reference: String

func is_valid() -> bool:
	if dialogue_id == &"" or locale == &"" or speaker_name.strip_edges().is_empty() or line_ids.is_empty():
		return false
	var seen := {}
	for id in line_ids:
		if id.strip_edges().is_empty() or seen.has(id):
			return false
		seen[id] = true
	return true

func line_count() -> int:
	return line_ids.size()

func line_text(index: int) -> String:
	# A missing or empty localized string never crashes or advances a quest.
	if index < 0 or index >= line_ids.size() or index >= lines.size():
		return "Texte non disponible."
	var value := lines[index].strip_edges()
	return "Texte non disponible." if value.is_empty() else value

func line_id(index: int) -> StringName:
	return StringName(line_ids[index]) if index >= 0 and index < line_ids.size() else &""
