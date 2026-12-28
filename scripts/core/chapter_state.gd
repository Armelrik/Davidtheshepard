extends RefCounted
enum Stage { GATHER, PASTURE, WATER, LOST, RETURN, COMPLETE }
const QuestRules = preload("res://resources/quests/quest_rules.gd")
const DEFAULT_RULES = preload("res://resources/quests/chapter_one_rules.tres")
const FLOCK_SIZE := 10

signal objective_changed(previous_stage: int, next_stage: int)
signal chapter_completed

# Keep the original public property for integrations; invalid writes cannot corrupt the HUD.
var stage: int = Stage.GATHER:
	set(value):
		if is_valid_stage(value):
			stage = value

var _steps: Array[Dictionary] = []
var _rules_valid := false
const TITLES := [
	"Rassemble le troupeau",
	"Conduis les brebis au pâturage",
	"Conduis-les à l’eau",
	"Retrouve la brebis égarée",
	"Ramène les dix brebis à l’enclos",
	"Chapitre terminé !",
]
const HINTS := [
	"Approche les neuf brebis, puis appuie sur E ou ESPACE.",
	"Rejoins les grands arbres au nord avec les neuf brebis.",
	"Rejoins le bassin bleu à l’ouest avec ton troupeau.",
	"Explore les rochers à l’est. Appelle la brebis avec E.",
	"Retourne à l’enclos ocre au sud avec les dix brebis.",
	"Fidèle dans les petites choses. Pause → Menu principal pour le chapitre 2.",
]

func _init(definition: QuestRules = DEFAULT_RULES) -> void:
	if definition != null and definition.is_valid(Stage.COMPLETE + 1, FLOCK_SIZE):
		# Copy dictionaries so separate chapters or editor changes cannot alter a running model.
		_steps = definition.steps.duplicate(true)
		_rules_valid = true

static func is_valid_stage(value: int) -> bool:
	return value >= Stage.GATHER and value <= Stage.COMPLETE

func has_valid_rules() -> bool:
	return _rules_valid

func restore_stage(saved_stage: int) -> bool:
	# Restoring a checkpoint is not a newly achieved objective; do not replay signals.
	if not _rules_valid or not is_valid_stage(saved_stage):
		return false
	stage = saved_stage
	return true

func evaluate(recruited: int, nearby: int, at_goal: bool) -> bool:
	if not _rules_valid or stage == Stage.COMPLETE:
		return false
	# Both counts refer to the current flock. A nearby follower must be recruited.
	if recruited < 0 or recruited > FLOCK_SIZE or nearby < 0 or nearby > recruited:
		return false
	var step: Dictionary = _steps[stage]
	if recruited < step.minimum_recruited or nearby < step.minimum_nearby:
		return false
	if step.requires_goal and not at_goal:
		return false
	var previous := stage
	stage = step.next_stage
	objective_changed.emit(previous, stage)
	if stage == Stage.COMPLETE:
		chapter_completed.emit()
	return true
