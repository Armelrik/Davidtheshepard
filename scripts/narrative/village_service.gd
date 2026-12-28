extends Node3D
## A session-local, optional act of service. No main quest, score, or save dependency.
const Target := preload("res://scripts/narrative/village_service_target.gd")
const DialogueData := preload("res://resources/dialogues/dialogue_data.gd")
const DialoguePresenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Interaction := preload("res://scripts/player/interaction.gd")
const OFFER := preload("res://resources/dialogues/service_offer_fr.tres")
const REMINDER := preload("res://resources/dialogues/service_reminder_fr.tres")
const COLLECT := preload("res://resources/dialogues/service_collect_fr.tres")
const RETURN := preload("res://resources/dialogues/service_return_fr.tres")
enum Phase { OFFER, COLLECT, RETURN, COMPLETE }

signal progress_changed(phase: int)

const REQUESTER_POSITION := Vector3(17, 0, 23)
const NEIGHBOR_POSITION := Vector3(23, 0, 31)
var actor: Node3D
var presenter: DialoguePresenter
var requester: Node3D
var neighbor: Node3D
var phase: Phase = Phase.OFFER
var _pending_id: StringName = &""
var _pending_phase: Phase = Phase.OFFER

func _ready() -> void:
	name = "VillageService"
	requester = _create_target(Target.Role.REQUESTER, "Potter", REQUESTER_POSITION)
	neighbor = _create_target(Target.Role.NEIGHBOR, "Neighbor", NEIGHBOR_POSITION)
	_sync_props()
	if is_instance_valid(presenter):
		presenter.dialogue_closed.connect(_on_dialogue_closed)

func _create_target(role: Target.Role, node_name: String, at: Vector3) -> Node3D:
	var target := Target.new()
	target.name = node_name
	target.service = self
	target.role = role
	target.actor = actor
	target.position = at
	add_child(target)
	return target

func _dialogue_for(role: Target.Role) -> DialogueData:
	match role:
		Target.Role.REQUESTER:
			match phase:
				Phase.OFFER: return OFFER
				Phase.COLLECT: return REMINDER
				Phase.RETURN: return RETURN
		Target.Role.NEIGHBOR:
			if phase == Phase.COLLECT:
				return COLLECT
	return null

func can_interact_target(role: Target.Role, candidate: Node3D) -> bool:
	if not is_instance_valid(actor) or not is_instance_valid(candidate) or candidate != actor or not candidate.is_inside_tree() or not is_instance_valid(presenter):
		return false
	var target := requester if role == Target.Role.REQUESTER else neighbor
	if not is_instance_valid(target) or candidate.get_parent() == null or not candidate.get_parent().is_ancestor_of(target):
		return false
	if candidate.global_position.distance_squared_to(target.global_position) > Interaction.TARGET_RADIUS * Interaction.TARGET_RADIUS:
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
	# Only a fully read, matching service conversation can advance. Closing it
	# early, other NPC dialogue, and repeated interactions do not count.
	if id != _pending_id or _pending_id == &"":
		return
	_pending_id = &""
	if not completed or _pending_phase != phase:
		return
	var next := phase
	match id:
		&"service_offer":
			if phase == Phase.OFFER: next = Phase.COLLECT
		&"service_collect":
			if phase == Phase.COLLECT: next = Phase.RETURN
		&"service_return":
			if phase == Phase.RETURN: next = Phase.COMPLETE
	if next != phase:
		phase = next
		_sync_props()
		progress_changed.emit(phase)

func _sync_props() -> void:
	requester.basket.visible = phase == Phase.COMPLETE
	neighbor.basket.visible = phase in [Phase.OFFER, Phase.COLLECT]

func status_text() -> String:
	match phase:
		Phase.COLLECT: return "Service facultatif : parler à la voisine, au sud du hameau."
		Phase.RETURN: return "Service facultatif : ramener le panier à la potière, entrée ouest."
		Phase.COMPLETE: return "Service facultatif : panier rapporté. Merci !"
	return ""

func target_hint(role: Target.Role) -> String:
	if role == Target.Role.REQUESTER:
		match phase:
			Phase.OFFER: return "Service facultatif"
			Phase.RETURN: return "Rapporter le panier"
	elif phase == Phase.COLLECT:
		return "Panier à récupérer"
	return ""
