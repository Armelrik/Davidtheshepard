extends "res://scripts/player/rigged_visual_driver.gd"
## Cosmetic driver for one village character. Gameplay and quest state remain
## with Villager and DialoguePresenter. Only the current speaker animates
## during a dialogue modal; all route and collision logic remains paused.

const DialoguePresenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const DialogueData := preload("res://resources/dialogues/dialogue_data.gd")
const TALK := &"Idle_Talking"
const NOD_SECONDS := 0.78
const NOD_RADIANS := 0.17

var presenter: DialoguePresenter:
	set(value):
		if presenter == value:
			return
		if is_instance_valid(presenter) and presenter.dialogue_closed.is_connected(_on_presenter_closed):
			presenter.dialogue_closed.disconnect(_on_presenter_closed)
		deselect_dialogue()
		presenter = value
		if is_instance_valid(presenter):
			presenter.dialogue_closed.connect(_on_presenter_closed)
var dialogue_resource: DialogueData
# Standard villagers identify the actual interacting instance, not merely its
# shared dialogue resource. Service actors retain their resource-based binding.
var requires_dialogue_selection := false
var _selected_for_dialogue := false
var _talk_available := false
var _head: Skeleton3D
var _head_index := -1
var _head_base := Quaternion.IDENTITY
var _has_head_offset := false
var _last_line := -1
var _last_dialogue_id: StringName = &""
var _nod_elapsed := 0.0
var _nod_amount := 0.0

func _ready() -> void:
	# The inherited AnimationPlayer advances manually. Keep just this visual
	# adapter alive while the world is paused, not its parent NPC/controller.
	process_mode = Node.PROCESS_MODE_ALWAYS
	super._ready()

func rebuild() -> bool:
	deselect_dialogue()
	_head = null
	_head_index = -1
	_last_line = -1
	var active := super.rebuild()
	_talk_available = active and _has_valid_animation(_animation, TALK)
	# Known CC0 cast only: an unknown model may orient its bones differently.
	if active and _is_studio_cast():
		for node in _mount.find_children("*", "Skeleton3D", true, false):
			var skeleton := node as Skeleton3D
			var index := skeleton.find_bone("Head")
			if index < 0:
				index = skeleton.find_bone("head")
			if index >= 0:
				_head = skeleton
				_head_index = index
				break
		# Village actors sharing an Idle clip begin at different stable offsets.
		# This affects only the visual pose, not their routine, position or dialogue.
		if is_inside_tree():
			var anchor := global_position
			var phase := fposmod(anchor.x * 0.173 + anchor.z * 0.309, 1.0)
			var idle_length := _animation.get_animation(idle_animation).length
			_animation.seek(idle_length * phase, true)
	return active

func select_for_dialogue() -> void:
	_last_line = -1
	_last_dialogue_id = &""
	_selected_for_dialogue = true

func deselect_dialogue() -> void:
	_selected_for_dialogue = false
	_last_line = -1
	_last_dialogue_id = &""
	_nod_elapsed = 0.0
	_clear_nod()

func _on_presenter_closed(_id: StringName, _completed: bool) -> void:
	# Services using resource-based ownership also return to a neutral offset
	# immediately, even when another modal opens before the next process tick.
	deselect_dialogue()

func is_dialogue_reacting() -> bool:
	return _nod_amount > 0.001

## Shared authored easing for the actual head bone and procedural placeholder.
## A single gentle acknowledgement at the start of each dialogue page.
static func acknowledgement(elapsed: float) -> float:
	if not is_finite(elapsed) or elapsed <= 0.0 or elapsed >= NOD_SECONDS:
		return 0.0
	var pulse := sin(PI * elapsed / NOD_SECONDS)
	return pulse * pulse * NOD_RADIANS

## Hand-authored head gestures, not facial animation or a psychological
## inference from words. Stable scene IDs keep gestures consistent across
## translation; changes in dialogue page have small variations. The wave
## returns to exactly neutral and never loops while a page remains visible.
static func expressive_offset(dialogue_id: StringName, line: int, total: int, elapsed: float) -> Vector3:
	var wave := acknowledgement(elapsed) / NOD_RADIANS
	if wave == 0.0:
		return Vector3.ZERO
	var id := String(dialogue_id)
	var alternating := -1.0 if line % 2 == 1 else 1.0
	var final_page := total > 1 and line == total - 1
	var offset := Vector3(NOD_RADIANS, 0.0, 0.0)
	if id.begins_with("nathan_"):
		# Deliberate, restrained dip and a subtle sideways head turn.
		offset = Vector3(0.13 if final_page else 0.10, 0.045 * alternating, -0.035 * alternating)
	elif id.begins_with("solomon_") or id.begins_with("jonathan_"):
		# Slightly more open head tilt to distinguish the conversations.
		offset = Vector3(0.12 if final_page else 0.09, -0.035 * alternating, 0.065 * alternating)
	elif id.begins_with("king_") or id in ["saul_call", "saul_elah", "mercy_saul"]:
		offset = Vector3(0.11 if final_page else 0.085, 0.06 * alternating, 0.03 * alternating)
	return offset * wave

func update_pose(delta: float, planar_speed: float, nominal_speed: float) -> void:
	# Never allow the dialogue overlay into the next locomotion pose or blend.
	_clear_nod()
	super.update_pose(delta, planar_speed, nominal_speed)

func _process(delta: float) -> void:
	var speaking := (
		get_tree().paused and is_active() and is_instance_valid(presenter)
		and presenter.is_active() and presenter.current == dialogue_resource
		and (not requires_dialogue_selection or _selected_for_dialogue)
	)
	if not speaking:
		_last_line = -1
		_last_dialogue_id = &""
		_clear_nod()
		return
	if not is_finite(delta) or delta <= 0.0:
		return
	# Remove our previous additive rotation BEFORE reading the animation blend.
	_clear_nod()
	if _last_line != presenter.line_index or _last_dialogue_id != dialogue_resource.dialogue_id:
		_last_line = presenter.line_index
		_last_dialogue_id = dialogue_resource.dialogue_id
		_nod_elapsed = 0.0
	if _talk_available:
		if _animation.current_animation != String(TALK) or not _animation.is_playing():
			_animation.speed_scale = 1.0
			_play(TALK, blend_seconds if _animation.is_playing() else 0.0)
		_animation.advance(delta)
	_nod_elapsed = minf(NOD_SECONDS, _nod_elapsed + delta)
	if is_instance_valid(_head) and _head_index >= 0:
		var euler := expressive_offset(_last_dialogue_id, _last_line, dialogue_resource.line_count(), _nod_elapsed)
		if euler.length_squared() > 0.00000001:
			var gesture := Quaternion.from_euler(euler).normalized()
			_nod_amount = gesture.angle_to(Quaternion.IDENTITY)
			_head_base = _head.get_bone_pose_rotation(_head_index)
			_head.set_bone_pose_rotation(_head_index, (_head_base * gesture).normalized())
			_has_head_offset = true

func _clear_nod() -> void:
	if _has_head_offset and is_instance_valid(_head):
		_head.set_bone_pose_rotation(_head_index, _head_base)
	_has_head_offset = false
	_nod_amount = 0.0
