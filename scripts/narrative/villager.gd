extends Node3D
## Passive, reusable local NPC; optional dialogue does not advance the chapter.
const DialogueData = preload("res://resources/dialogues/dialogue_data.gd")
const DialoguePresenter = preload("res://scripts/narrative/dialogue_presenter.gd")
const Geometry = preload("res://scripts/world/geometry.gd")
const Interaction = preload("res://scripts/player/interaction.gd")
const MobileControls = preload("res://scripts/ui/mobile_controls.gd")

@export var dialogue_resource: DialogueData
@export var visual_override: PackedScene
var presenter: DialoguePresenter
var actor: Node3D
var _visual: Node3D
var _nameplate: Label3D
var _prompt: Label3D

func _ready() -> void:
	add_to_group(Interaction.TARGET_GROUP)
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	if visual_override != null:
		var model := visual_override.instantiate()
		if model is Node3D:
			_visual.add_child(model)
		else:
			model.free()
			_build_placeholder()
	else:
		_build_placeholder()
	_nameplate = _label(dialogue_resource.speaker_name if dialogue_resource != null else "Villageois", 2.45, 28, Color("#f8edc8"))
	_prompt = _label("Parler" if MobileControls.enabled() else "E : parler", 2.12, 24, Color("#ffe39b"))
	_prompt.hide()
	if not is_instance_valid(actor):
		# Integration normally assigns actor directly; a packed scene can also
		# discover a player sibling through the existing Interaction child.
		for child in get_parent().get_children():
			if child is Node3D and child != self and child.has_node("Interaction"):
				actor = child
				break

func can_interact(candidate: Node3D) -> bool:
	if not is_instance_valid(candidate) or not candidate.is_inside_tree() or not is_instance_valid(presenter):
		return false
	if is_instance_valid(actor) and candidate != actor:
		return false
	var parent := get_parent()
	return parent != null and parent.is_ancestor_of(candidate) and global_position.distance_squared_to(candidate.global_position) <= Interaction.TARGET_RADIUS * Interaction.TARGET_RADIUS and presenter.can_open(dialogue_resource)

func interact(candidate: Node3D) -> bool:
	if not can_interact(candidate):
		return false
	return presenter.open_dialogue(dialogue_resource)

func _process(delta: float) -> void:
	var nearby := can_interact(actor)
	_prompt.visible = nearby
	if is_instance_valid(actor):
		var difference := actor.global_position - global_position
		var distance := difference.length()
		_nameplate.visible = distance < 15.0
		if nearby:
			var yaw := atan2(difference.x, difference.z)
			_visual.rotation.y = lerp_angle(_visual.rotation.y, yaw, clampf(delta * 6.0, 0.0, 1.0))

func _label(caption: String, height: float, font_size: int, color: Color) -> Label3D:
	var text := Label3D.new()
	text.text = caption
	text.position.y = height
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.font_size = font_size
	text.outline_size = 6
	text.modulate = color
	text.pixel_size = 0.0045
	add_child(text)
	return text

func _build_placeholder() -> void:
	# Deliberate temporary original meshes, replace visual_override with an
	# approved rigged model without changing interaction or dialogue identity.
	var elder := dialogue_resource != null and dialogue_resource.dialogue_id == &"jesse_greeting"
	var skin := Color("#b17c56")
	var robe := Color("#c4a26a") if elder else Color("#b76d43")
	var accent := Color("#69533d") if elder else Color("#547a74")
	var hair := Color("#6a5a46") if elder else Color("#453a2d")
	Geometry.cylinder(_visual, Vector3(0, 0.98, 0), 0.29, 0.43, 1.27, robe, 10)
	Geometry.cylinder(_visual, Vector3(0, 1.09, 0), 0.33, 0.35, 0.11, accent, 10)
	Geometry.sph(_visual, Vector3(0, 1.79, 0), Vector3(0.55,0.65,0.52), skin)
	Geometry.sph(_visual, Vector3(0, 2.01,-0.01), Vector3(0.57,0.28,0.54), hair)
	Geometry.sph(_visual, Vector3(0, 1.77,0.26), Vector3(0.12,0.14,0.12), skin.lightened(0.06))
	if elder:
		Geometry.sph(_visual, Vector3(0, 1.58,0.19), Vector3(0.45,0.32,0.27), hair)
	for side in [-1, 1]:
		var shoulder := Geometry.sph(_visual, Vector3(side * 0.31,1.42,0), Vector3(0.25,0.34,0.29), accent)
		shoulder.rotation.z = side * 0.17
		var arm := Geometry.cylinder(_visual, Vector3(side * 0.40,1.12,0.04), 0.095, 0.08, 0.53, skin, 7)
		arm.rotation.z = side * 0.17
		Geometry.sph(_visual, Vector3(side * 0.44,0.86,0.05), Vector3(0.19,0.24,0.18), skin)
		Geometry.sph(_visual, Vector3(side * 0.105,1.83,0.23), Vector3(0.075,0.075,0.042), Color("#302b22"))
		Geometry.box(_visual, Vector3(side * 0.16,0.12,0.02), Vector3(0.21,0.22,0.39), Color("#67503b"))
