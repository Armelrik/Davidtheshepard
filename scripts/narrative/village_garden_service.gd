extends Node3D
## Optional fictional garden care. Purely session-local; no quest/save dependency.
const Target := preload("res://scripts/narrative/village_garden_target.gd")
const DialogueData := preload("res://resources/dialogues/dialogue_data.gd")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Interaction := preload("res://scripts/player/interaction.gd")
const WATER_DIALOGUE := preload("res://resources/dialogues/garden_water_fr.tres")
const CARE_DIALOGUE := preload("res://resources/dialogues/garden_care_fr.tres")

enum Phase { OFFER, WATER, COMPLETE }
signal progress_changed(phase: int)

const WELL_POSITION := Vector3(25.6, 0, 27.8)
const GARDEN_POSITION := Vector3(30.4, 0, 30.1)

var actor: Node3D
var presenter: Presenter
var well: Node3D
var garden: Node3D
var phase: Phase = Phase.OFFER
var _pending_id: StringName = &""
var _pending_phase: Phase = Phase.OFFER

func _ready() -> void:
	name = "VillageGardenService"
	well = _create_target(Target.Role.WELL, "Well", WELL_POSITION)
	garden = _create_target(Target.Role.GARDEN, "Garden", GARDEN_POSITION)
	_sync_props()
	if is_instance_valid(presenter):
		presenter.dialogue_closed.connect(_on_dialogue_closed)

func _create_target(role: Target.Role, node_name: String, at: Vector3) -> Node3D:
	var target := Target.new()
	target.role = role
	target.service = self
	target.actor = actor
	target.name = node_name
	target.position = at
	add_child(target)
	return target

func _dialogue_for(role: Target.Role) -> DialogueData:
	if role == Target.Role.WELL and phase == Phase.OFFER:
		return WATER_DIALOGUE
	if role == Target.Role.GARDEN and phase == Phase.WATER:
		return CARE_DIALOGUE
	return null

func can_interact_target(role: Target.Role, candidate: Node3D) -> bool:
	if not is_instance_valid(actor) or candidate != actor or not actor.is_inside_tree() or not is_instance_valid(presenter):
		return false
	var target := well if role == Target.Role.WELL else garden
	if not is_instance_valid(target) or actor.get_parent() == null or not actor.get_parent().is_ancestor_of(target):
		return false
	if actor.global_position.distance_squared_to(target.global_position) > Interaction.TARGET_RADIUS * Interaction.TARGET_RADIUS:
		return false
	return presenter.can_open(_dialogue_for(role))

func begin_dialogue(role: Target.Role, candidate: Node3D) -> bool:
	if not can_interact_target(role, candidate):
		return false
	var data := _dialogue_for(role)
	_pending_id = data.dialogue_id
	_pending_phase = phase
	if not presenter.open_dialogue(data):
		_pending_id = &""
		return false
	return true

func _on_dialogue_closed(id: StringName, completed: bool) -> void:
	if _pending_id == &"" or id != _pending_id:
		return
	_pending_id = &""
	if not completed or _pending_phase != phase:
		return
	var next := phase
	if phase == Phase.OFFER and id == &"garden_water":
		next = Phase.WATER
	elif phase == Phase.WATER and id == &"garden_care":
		next = Phase.COMPLETE
	if next != phase:
		phase = next
		_sync_props()
		progress_changed.emit(phase)

func _sync_props() -> void:
	well.set_watered(phase != Phase.OFFER)
	garden.set_watered(phase == Phase.COMPLETE)

func status_text() -> String:
	match phase:
		Phase.WATER: return "Facultatif : arroser au sud-est du puits."
		Phase.COMPLETE: return "Facultatif : jardin arrosé. Merci !"
	return ""

func target_hint(role: Target.Role) -> String:
	if role == Target.Role.WELL and phase == Phase.OFFER:
		return "Puiser pour le jardin"
	if role == Target.Role.GARDEN and phase == Phase.WATER:
		return "Arroser le jardin"
	return ""
