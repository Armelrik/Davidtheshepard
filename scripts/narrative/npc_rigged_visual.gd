extends "res://scripts/player/rigged_visual_driver.gd"
## Cosmetic driver for one village character. Gameplay and quest state remain
## with Villager and DialoguePresenter. Only the current speaker animates
## during a dialogue modal; all route and collision logic remains paused.

const DialoguePresenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const DialogueData := preload("res://resources/dialogues/dialogue_data.gd")
const TALK := &"Idle_Talking"

var presenter: DialoguePresenter
var dialogue_resource: DialogueData
var _talk_available := false

func _ready() -> void:
	# The inherited AnimationPlayer advances manually. Keep just this visual
	# adapter alive while the world is paused, not its parent NPC/controller.
	process_mode = Node.PROCESS_MODE_ALWAYS
	super._ready()

func rebuild() -> bool:
	var active := super.rebuild()
	_talk_available = active and _has_valid_animation(_animation, TALK)
	return active

func _process(delta: float) -> void:
	if not get_tree().paused or not is_active() or not is_finite(delta) or delta <= 0.0:
		return
	if not is_instance_valid(presenter) or not presenter.is_active() or presenter.current != dialogue_resource:
		return
	if not _talk_available:
		return
	if _animation.current_animation != String(TALK) or not _animation.is_playing():
		_animation.speed_scale = 1.0
		_play(TALK, blend_seconds if _animation.is_playing() else 0.0)
	_animation.advance(delta)
