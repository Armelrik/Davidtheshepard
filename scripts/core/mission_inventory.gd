extends RefCounted
## Small, chapter-local inventory of quest objects. Each object is unique.
signal changed(item_id: StringName, quantity: int)

const PROVISIONS: StringName = &"provisions"
const LYRE: StringName = &"lyre"
var _items: Dictionary = {}

static func is_known(id: StringName) -> bool:
	return id == PROVISIONS or id == LYRE

func count(id: StringName) -> int:
	return 1 if _items.has(id) else 0

func has_item(id: StringName) -> bool:
	return count(id) == 1

func add_item(id: StringName) -> bool:
	if not is_known(id) or has_item(id):
		return false
	_items[id] = true
	changed.emit(id, 1)
	return true

func remove_item(id: StringName) -> bool:
	if not has_item(id):
		return false
	_items.erase(id)
	changed.emit(id, 0)
	return true
