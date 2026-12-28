extends Node3D
## An imagined act of welcome: see a need, take a portion, share it.
## No reward, penalty, persistence, spiritual score or main quest dependency.
const Target := preload("res://scripts/narrative/hospitality_target.gd")
const DialogueData := preload("res://resources/dialogues/dialogue_data.gd")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Interaction := preload("res://scripts/player/interaction.gd")

enum Phase { OFFER, FETCH, SHARE, COMPLETE }
signal progress_changed(phase: int)

const TRAVELLER_POSITION := Vector3(10, 0, 15)
const BREAD_POSITION := Vector3(14, 0, 9)
const OFFER_ID := &"hospitality_offer"
const SHARE_ID := &"hospitality_share"
var actor: Node3D
var presenter: Presenter
var traveller: Node3D
var provisions: Node3D
var phase: Phase = Phase.OFFER
var _offer: DialogueData
var _share: DialogueData
var _pending := &""

func _ready() -> void:
	name = "HospitalityService"
	_offer = _dialogue(OFFER_ID, ["J’ai marché longtemps et je n’ai plus de pain. Tu pourrais m’en partager un morceau ?", "Il y a une portion de pain sur la petite natte, le long du chemin. Tu peux aussi continuer ta route."],
		"Scène imaginée. Psaume 145:8–9 rappelle la bonté et la compassion de Dieu (paraphrase).")
	_share = _dialogue(SHARE_ID, ["Merci d’avoir pris le temps de venir jusqu’à moi.", "Tu m’as accueilli alors que nous ne nous connaissions pas. Ton geste m’encourage."],
		"Réflexion chrétienne hors récit : Jésus enseigne à aimer son prochain, même un inconnu (Luc 10:25–37, paraphrase).")
	traveller = _target(Target.Role.TRAVELLER, "Traveller", TRAVELLER_POSITION)
	provisions = _target(Target.Role.BREAD, "Bread", BREAD_POSITION)
	_sync_props()
	if is_instance_valid(presenter):
		presenter.dialogue_closed.connect(_closed)

func _dialogue(id: StringName, lines: Array[String], reference: String) -> DialogueData:
	var data := DialogueData.new()
	data.dialogue_id = id
	data.speaker_name = "Le voyageur"
	data.line_ids = PackedStringArray(["first", "second"])
	data.lines = PackedStringArray(lines)
	data.biblical_reference = reference
	return data

func _target(role: Target.Role, node_name: String, at: Vector3) -> Node3D:
	var target := Target.new()
	target.role = role
	target.service = self
	target.name = node_name
	target.position = at
	add_child(target)
	return target

func can_interact_target(role: Target.Role, candidate: Node3D) -> bool:
	if not is_instance_valid(actor) or candidate != actor or not actor.is_inside_tree() or not is_instance_valid(presenter) or get_tree().paused:
		return false
	var node := provisions if role == Target.Role.BREAD else traveller
	if not is_instance_valid(node) or actor.get_parent() == null or not actor.get_parent().is_ancestor_of(node):
		return false
	if actor.global_position.distance_squared_to(node.global_position) > Interaction.TARGET_RADIUS * Interaction.TARGET_RADIUS:
		return false
	if role == Target.Role.BREAD:
		return phase == Phase.FETCH and not presenter.is_active()
	if phase == Phase.OFFER:
		return presenter.can_open(_offer)
	if phase == Phase.SHARE:
		return presenter.can_open(_share)
	return false

func interact_target(role: Target.Role, candidate: Node3D) -> bool:
	if not can_interact_target(role, candidate):
		return false
	if role == Target.Role.BREAD:
		_advance(Phase.SHARE)
		return true
	var dialogue := _offer if phase == Phase.OFFER else _share
	_pending = dialogue.dialogue_id
	if not presenter.open_dialogue(dialogue):
		_pending = &""
		return false
	traveller.set_speaking_data(dialogue)
	return true

func _closed(id: StringName, completed: bool) -> void:
	if _pending == &"" or id != _pending:
		return
	_pending = &""
	if not completed:
		return
	if phase == Phase.OFFER and id == OFFER_ID:
		_advance(Phase.FETCH)
	elif phase == Phase.SHARE and id == SHARE_ID:
		_advance(Phase.COMPLETE)

func _advance(next: Phase) -> void:
	phase = next
	_sync_props()
	progress_changed.emit(phase)

func _sync_props() -> void:
	provisions.bread.visible = phase in [Phase.OFFER, Phase.FETCH]
	traveller.bread.visible = phase == Phase.COMPLETE

func status_text() -> String:
	match phase:
		Phase.FETCH: return "Accueil : prendre du pain au nord-est du voyageur."
		Phase.SHARE: return "Accueil : pain dans le sac, à partager."
		Phase.COMPLETE: return "Accueil : pain partagé. Merci !"
	return ""
