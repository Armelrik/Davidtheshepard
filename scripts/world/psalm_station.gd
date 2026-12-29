extends Node3D
## A local readable halt; no state change other than opening the dialogue.
const Interaction := preload("res://scripts/player/interaction.gd")
const Dialogue := preload("res://resources/dialogues/dialogue_data.gd")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
var actor: Node3D
var presenter: Presenter
var dialogue_resource: Dialogue
var caption := ""
var prompt: Label3D
var interaction_enabled := true:
	set(value):
		interaction_enabled = value
		if is_instance_valid(prompt):
			prompt.visible = value

func _ready() -> void:
	add_to_group(Interaction.TARGET_GROUP)
	prompt = Label3D.new()
	prompt.text = caption
	prompt.position.y = 1.65
	prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt.font_size = 34
	prompt.pixel_size = 0.006
	prompt.outline_size = 8
	prompt.modulate = Color("#f1f5f2")
	add_child(prompt)
	prompt.visible = interaction_enabled

func can_interact(candidate: Node3D) -> bool:
	return interaction_enabled and is_inside_tree() and not get_tree().paused and is_instance_valid(candidate) and candidate == actor and candidate.is_inside_tree() and global_position.distance_to(candidate.global_position) <= Interaction.TARGET_RADIUS and is_instance_valid(presenter) and presenter.can_open(dialogue_resource)

func interact(candidate: Node3D) -> bool:
	return can_interact(candidate) and presenter.open_dialogue(dialogue_resource)
