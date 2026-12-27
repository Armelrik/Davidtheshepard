extends Resource
## Ordered quest rules. Each entry describes one stage, including the terminal stage.
## No access to nodes, input, rendering or scene state.

@export var steps: Array[Dictionary] = []

func is_valid(stage_count: int, flock_size: int) -> bool:
	if stage_count < 2 or flock_size < 1 or steps.size() != stage_count:
		return false
	var seen_ids: Dictionary = {}
	for i in range(steps.size()):
		var step: Dictionary = steps[i]
		if not step.has_all(["id", "minimum_recruited", "minimum_nearby", "requires_goal", "next_stage"]):
			return false
		if typeof(step.id) != TYPE_STRING or step.id.is_empty() or seen_ids.has(step.id):
			return false
		seen_ids[step.id] = true
		if typeof(step.minimum_recruited) != TYPE_INT or typeof(step.minimum_nearby) != TYPE_INT or typeof(step.requires_goal) != TYPE_BOOL or typeof(step.next_stage) != TYPE_INT:
			return false
		if step.minimum_recruited < 0 or step.minimum_recruited > flock_size or step.minimum_nearby < 0 or step.minimum_nearby > step.minimum_recruited:
			return false
		# Sequential progression only: no skip, cycle or transition out of COMPLETE.
		if i == stage_count - 1:
			if step.next_stage != -1 or step.minimum_recruited != 0 or step.minimum_nearby != 0 or step.requires_goal:
				return false
		elif step.next_stage != i + 1:
			return false
	return true
