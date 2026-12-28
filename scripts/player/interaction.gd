extends Node3D
## Single action router. Contextual targets opt in; otherwise callers request the flock.
signal target_interacted(target: Node3D)

enum Result { IGNORED, FLOCK, TARGET }
const TARGET_GROUP := "david_interactables"
const TARGET_RADIUS := 3.0
const FLOCK_RADIUS := 12.0
const COOLDOWN := 0.30
const FEEDBACK_DURATION := 0.75
const FEEDBACK_HEIGHT := 2.26
var _feedback_left := 0.0
var _remaining := 0.0
var _feedback: Label3D

func _ready() -> void:
	_feedback = Label3D.new()
	_feedback.position = Vector3(0, FEEDBACK_HEIGHT, 0)
	_feedback.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_feedback.font_size = 34
	_feedback.outline_size = 8
	_feedback.modulate = Color("#f1f5f2")
	_feedback.outline_modulate = Color("#263c33")
	_feedback.pixel_size = 0.0055
	_feedback.visible = false
	add_child(_feedback)

func _physics_process(delta: float) -> void:
	_remaining = maxf(0.0, _remaining - delta)
	# Feedback has its own cosmetic lifetime; it cannot delay input.
	if _feedback_left <= 0.0:
		return
	_feedback_left = maxf(0.0, _feedback_left - delta)
	var progress := 1.0 - _feedback_left / FEEDBACK_DURATION
	_feedback.position.y = FEEDBACK_HEIGHT + 0.24 * smoothstep(0.0, 1.0, progress)
	var alpha := 1.0 - smoothstep(0.48, 1.0, progress)
	_feedback.modulate.a = alpha
	_feedback.outline_modulate.a = alpha
	if _feedback_left <= 0.0:
		_feedback.hide()

static func within_flock_range(origin: Vector3, animal: Node3D) -> bool:
	return is_instance_valid(animal) and origin.distance_squared_to(animal.global_position) <= FLOCK_RADIUS * FLOCK_RADIUS

func nearest_target(actor: Node3D) -> Node3D:
	var best: Node3D
	var best_distance := TARGET_RADIUS * TARGET_RADIUS
	if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.get_parent() == null:
		return null
	for node in get_tree().get_nodes_in_group(TARGET_GROUP):
		if not node is Node3D or node == actor or node.is_queued_for_deletion():
			continue
		if not actor.get_parent().is_ancestor_of(node):
			continue
		if not node.has_method("can_interact") or not node.has_method("interact"):
			continue
		var distance := actor.global_position.distance_squared_to(node.global_position)
		if distance > best_distance or not node.can_interact(actor):
			continue
		if best == null or distance < best_distance or str(node.get_path()) < str(best.get_path()):
			best = node
			best_distance = distance
	return best

## A target returns true only after successful interaction. False falls back to calling.
func request(actor: Node3D) -> Result:
	if _remaining > 0.0 or not is_instance_valid(actor):
		return Result.IGNORED
	_remaining = COOLDOWN
	_feedback_left = 0.0
	_feedback.hide()
	var target := nearest_target(actor)
	if is_instance_valid(target) and target.interact(actor):
		var caption := "Action réussie"
		if is_instance_valid(target):
			if target.has_method("interaction_gesture") and target.interaction_gesture() == &"pickup":
				caption = "Objet récupéré"
			target_interacted.emit(target)
		# Modal dialogues already provide action confirmation. Avoid showing a
		# stale world-space label after the player closes the conversation.
		if not get_tree().paused:
			_show_feedback(caption)
		return Result.TARGET
	return Result.FLOCK

func _show_feedback(caption: String) -> void:
	_feedback_left = FEEDBACK_DURATION
	_feedback.text = caption
	_feedback.position.y = FEEDBACK_HEIGHT
	_feedback.modulate.a = 1.0
	_feedback.outline_modulate.a = 1.0
	_feedback.show()
