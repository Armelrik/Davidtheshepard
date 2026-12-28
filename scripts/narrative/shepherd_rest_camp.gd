extends Node3D
## Optional contemplative rest beside the existing shepherd shelter. Fiction,
## no simulation time skip, rewards, need or save mutation. Presenter owns pause.
const Geometry := preload("res://scripts/world/geometry.gd")
const Interaction := preload("res://scripts/player/interaction.gd")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const MobileControls := preload("res://scripts/ui/mobile_controls.gd")
const REFLECTION := preload("res://resources/dialogues/rest_camp_fr.tres")
const CAMP_POSITION := Vector3(-10.0, 0.0, 34.5)
const HINT_RADIUS := 8.0

var actor: Node3D
var presenter: Presenter
var _prompt: Label3D
var _hint: Label3D

func _ready() -> void:
	name = "ShepherdRestCamp"
	position = CAMP_POSITION
	add_to_group(Interaction.TARGET_GROUP)
	_build_decoration()
	_hint = _label("Halte du berger", 1.65, 30)
	_prompt = _label("Se reposer" if MobileControls.enabled() else "E : se reposer", 1.22, 24)

func can_interact(candidate: Node3D) -> bool:
	if not is_instance_valid(actor) or candidate != actor or not actor.is_inside_tree() or not is_instance_valid(presenter):
		return false
	if actor.get_parent() == null or not actor.get_parent().is_ancestor_of(self):
		return false
	return actor.global_position.distance_squared_to(global_position) <= Interaction.TARGET_RADIUS * Interaction.TARGET_RADIUS and presenter.can_open(REFLECTION)

func interact(candidate: Node3D) -> bool:
	return can_interact(candidate) and presenter.open_dialogue(REFLECTION)

func _process(_delta: float) -> void:
	if not is_instance_valid(actor) or not actor.is_inside_tree():
		_hint.hide()
		_prompt.hide()
		return
	var distance2 := actor.global_position.distance_squared_to(global_position)
	var router: Node = actor.get("interaction")
	var selected: bool = can_interact(actor) and is_instance_valid(router) and router.nearest_target(actor) == self
	_prompt.visible = selected
	_hint.visible = distance2 < HINT_RADIUS * HINT_RADIUS and (selected or distance2 > Interaction.TARGET_RADIUS * Interaction.TARGET_RADIUS)

func _label(text_value: String, height: float, font_size: int) -> Label3D:
	var label := Label3D.new()
	label.text = text_value
	label.position.y = height
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = font_size
	label.outline_size = 6
	label.modulate = Color("#f1f5f2")
	label.pixel_size = 0.0045
	label.visible = false
	add_child(label)
	return label

func _build_decoration() -> void:
	# A low woven mat and simple supplies: no fire, collisions or hazards.
	# Kept small and offset to the west/south, leaving an open approach.
	var props := Node3D.new()
	props.name = "RestDecor"
	add_child(props)
	Geometry.box(props, Vector3(-0.2, 0.025, 0.05), Vector3(1.65, 0.05, 2.15), Color("#b7a486"))
	for z in [-0.88, -0.75, 0.85, 0.98]:
		Geometry.box(props, Vector3(-0.2, 0.056, z), Vector3(1.67, 0.012, 0.085), Color("#917c64"))
	for x in [-0.78, -0.68, 0.28, 0.38]:
		Geometry.box(props, Vector3(x, 0.058, 0.05), Vector3(0.055, 0.014, 2.13), Color("#c9b799"))
	var roll := Geometry.cylinder(props, Vector3(-0.2, 0.16, -0.87), 0.13, 0.13, 1.13, Color("#819986"), 8)
	roll.rotation.z = PI / 2.0
	var jar_at := Vector3(-1.36, 0.22, 0.53)
	Geometry.sph(props, jar_at, Vector3(0.37, 0.42, 0.37), Color("#a17b68"))
	Geometry.cylinder(props, jar_at + Vector3(0, 0.21, 0), 0.085, 0.11, 0.16, Color("#ac8570"), 8)
	Geometry.cylinder(props, jar_at + Vector3(0, 0.3, 0), 0.105, 0.105, 0.04, Color("#bd987f"), 8)
	Geometry.cylinder(props, Vector3(-1.26, 0.06, 0.08), 0.15, 0.11, 0.11, Color("#897b66"), 7)
	Geometry.box(props, Vector3(-1.28, 0.09, -0.4), Vector3(0.37, 0.18, 0.28), Color("#9b8d7a"))
