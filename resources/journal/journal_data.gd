extends Resource
## Localized optional reflections indexed by the existing chapter stage.
@export var titles: PackedStringArray
@export var reflections: PackedStringArray
@export var references: PackedStringArray
@export var applications: PackedStringArray

func is_valid(expected_count: int) -> bool:
	if titles.size() != expected_count or reflections.size() != expected_count or references.size() != expected_count or applications.size() != expected_count:
		return false
	for i in range(expected_count):
		if titles[i].strip_edges().is_empty() or reflections[i].strip_edges().is_empty() or references[i].strip_edges().is_empty() or applications[i].strip_edges().is_empty():
			return false
	return true
