extends Node3D
## Original seated guest visual, no simulated impairment, recovery or movement.
const G := preload("res://scripts/world/geometry.gd")
const Interaction := preload("res://scripts/player/interaction.gd")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Dialogue := preload("res://resources/dialogues/dialogue_data.gd")
var actor: Node3D
var presenter: Presenter
var dialogue_resource: Dialogue
var interaction_enabled := false
var prompt: Label3D
var head_pivot: Node3D
var reaction: GuestReaction

# This tiny visual-only node can react while the dialogue pauses the scene.
# The character, chair and collision remain seated and entirely stationary.
class GuestReaction extends Node:
	var head: Node3D
	var presenter: Presenter
	var resource: Dialogue
	var selected := false
	var _line := -1
	var _elapsed := 0.0

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func clear() -> void:
		selected = false
		_line = -1
		_elapsed = 0.0
		if is_instance_valid(head):
			head.rotation = Vector3.ZERO

	func _process(delta: float) -> void:
		if not selected or not is_instance_valid(head) or not is_instance_valid(presenter) or not get_tree().paused or not presenter.is_active() or presenter.current != resource:
			clear()
			return
		if not is_finite(delta) or delta <= 0.0:
			return
		if _line != presenter.line_index:
			_line = presenter.line_index
			_elapsed = 0.0
		_elapsed = minf(0.9, _elapsed + delta)
		var pulse := sin(PI * _elapsed / 0.9)
		head.rotation.x = 0.12 * pulse * pulse
		head.rotation.z = 0.035 * pulse * pulse

func _ready() -> void:
	add_to_group(Interaction.TARGET_GROUP)
	# Guest faces the player approach. Chair is an ordinary dining seat.
	var wood := Color("#796354")
	for x in [-0.27,0.27]:
		for z in [-0.25,0.25]:
			G.box(self,Vector3(x,0.29,z),Vector3(0.11,0.58,0.11),wood)
	G.box(self,Vector3(0,0.62,0),Vector3(0.72,0.12,0.70),wood)
	G.box(self,Vector3(0,0.98,-0.31),Vector3(0.72,0.65,0.10),wood)
	var skin := Color("#a56f50")
	var robe := Color("#698998")
	G.cylinder(self,Vector3(0,0.99,-0.04),0.255,0.32,0.62,robe,10)
	G.box(self,Vector3(0,0.72,0.19),Vector3(0.57,0.31,0.58),robe)
	head_pivot = Node3D.new()
	head_pivot.name = "SeatedHead"
	head_pivot.position = Vector3(0,1.49,-0.035)
	add_child(head_pivot)
	G.sph(head_pivot,Vector3.ZERO,Vector3(0.50,0.59,0.50),skin)
	G.sph(head_pivot,Vector3(0,0.20,-0.022),Vector3(0.51,0.26,0.50),Color("#443c35"))
	G.sph(head_pivot,Vector3(0,-0.06,0.185),Vector3(0.25,0.22,0.19),Color("#443c35"))
	G.sph(head_pivot,Vector3(0,0.005,0.237),Vector3(0.12,0.13,0.12),skin)
	G.box(head_pivot,Vector3(0,-0.08,0.266),Vector3(0.09,0.015,0.012),Color("#b4886a"))
	G.box(self,Vector3(0,0.77,0.38),Vector3(0.55,0.08,0.035),Color("#c4ad83"))
	G.box(self,Vector3(0,1.10,0.222),Vector3(0.13,0.36,0.034),Color("#bfa881"))
	reaction = GuestReaction.new()
	reaction.name = "GuestReaction"
	reaction.head = head_pivot
	reaction.presenter = presenter
	add_child(reaction)
	for side in [-1,1]:
		G.sph(head_pivot,Vector3(side*0.095,0.03,0.215),Vector3(0.065,0.055,0.03),Color("#302c29"))
		G.box(head_pivot,Vector3(side*0.095,0.087,0.216),Vector3(0.092,0.022,0.025),Color("#443c35"))
		G.sph(head_pivot,Vector3(side*0.238,-0.025,0),Vector3(0.095,0.16,0.09),skin)
		G.cylinder(self,Vector3(side*0.31,0.98,0.04),0.11,0.09,0.44,robe,8)
		G.sph(self,Vector3(side*0.27,0.80,0.29),Vector3(0.25,0.17,0.21),skin)
		G.box(self,Vector3(side*0.17,0.37,0.40),Vector3(0.22,0.54,0.25),robe)
		G.box(self,Vector3(side*0.17,0.13,0.47),Vector3(0.23,0.18,0.34),wood)
	# Keep the narrow dining seat solid without blocking approach from either side.
	var body := StaticBody3D.new()
	body.position = Vector3(0,0.53,0.06)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.78,1.06,0.90)
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	var label := Label3D.new()
	label.position.y = 2.12
	label.text = "Mephibosheth"
	label.font_size = 32
	label.pixel_size = 0.0055
	label.outline_size = 8
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)
	prompt = Label3D.new()
	prompt.position.y = 1.87
	prompt.text = "Parler"
	prompt.font_size = 26
	prompt.pixel_size = 0.0055
	prompt.outline_size = 8
	prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(prompt)
	prompt.hide()

func _process(_delta: float) -> void:
	prompt.visible = can_interact(actor)

func can_interact(candidate: Node3D) -> bool:
	return interaction_enabled and is_inside_tree() and not get_tree().paused and is_instance_valid(candidate) and candidate == actor and candidate.is_inside_tree() and is_instance_valid(presenter) and global_position.distance_to(candidate.global_position) <= Interaction.TARGET_RADIUS and presenter.can_open(dialogue_resource)

func interact(candidate: Node3D) -> bool:
	if not can_interact(candidate) or not presenter.open_dialogue(dialogue_resource):
		return false
	reaction.presenter = presenter
	reaction.resource = dialogue_resource
	reaction.selected = true
	if not presenter.dialogue_closed.is_connected(_on_dialogue_closed):
		presenter.dialogue_closed.connect(_on_dialogue_closed)
	return true

func _on_dialogue_closed(_id: StringName, _completed: bool) -> void:
	if is_instance_valid(reaction):
		reaction.clear()
