extends Node3D
## Original sample objects. A target requests a transfer; only the chapter takes ownership.
const G := preload("res://scripts/world/geometry.gd")
const Interaction := preload("res://scripts/player/interaction.gd")
const STONE := 0
const WOOD := 1
const BRONZE := 2
const PLAN := 3
const DEPOT := 4
signal requested(target: Node3D)
var actor: Node3D
var kind := STONE
var enabled := false
var caption := ""
var label: Label3D
var sample: Node3D

func _ready() -> void:
	add_to_group(Interaction.TARGET_GROUP)
	if kind < PLAN:
		G.box(self,Vector3(0,0.12,0),Vector3(2.15,0.24,1.35),Color("#8b8070"))
		sample = make_sample(self,kind)
		sample.position.y = 0.24
	elif kind == PLAN:
		# A symbolic rolled plan (not a historical artefact).
		sample = make_sample(self,PLAN)
		sample.position = Vector3(0,0.91,-0.65)
	label = Label3D.new()
	label.position.y = 1.65 if kind < PLAN else 1.8
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 34
	label.pixel_size = 0.0058
	label.outline_size = 8
	label.modulate = Color("#f1f5ee")
	add_child(label)
	update_caption()

func update_caption() -> void:
	if is_instance_valid(label):
		label.text = caption
		label.visible = enabled or (kind < PLAN and is_instance_valid(sample) and sample.visible)

static func make_sample(parent: Node3D, material_kind: int) -> Node3D:
	var item := Node3D.new()
	parent.add_child(item)
	match material_kind:
		STONE:
			for x in [-0.31,0.31]:
				G.box(item,Vector3(x,0.21,0),Vector3(0.58,0.42,0.64),Color("#b8beb9"))
				G.box(item,Vector3(x,0.43,0),Vector3(0.52,0.04,0.59),Color("#cfd0c6"))
		WOOD:
			for i in range(3):
				var beam := G.cylinder(item,Vector3(-0.31+i*0.31,0.16,0),0.14,0.14,1.16,Color("#94775c"),8)
				beam.rotation.x = PI/2.0
				for z in [-0.58,0.58]:
					var cap := G.cylinder(item,Vector3(-0.31+i*0.31,0.16,z),0.11,0.11,0.015,Color("#c4ab80"),8)
					cap.rotation.x = PI/2.0
			for z in [-0.32,0.32]:
				G.box(item,Vector3(0,0.32,z),Vector3(0.95,0.07,0.1),Color("#585f55"))
		BRONZE:
			for x in [-0.25,0.25]:
				G.box(item,Vector3(x,0.12,0),Vector3(0.46,0.24,0.66),Color("#a87d54"))
				G.box(item,Vector3(x,0.24,0),Vector3(0.38,0.08,0.58),Color("#bc9872"))
		PLAN:
			var scroll := G.cylinder(item,Vector3(0,0.13,0),0.13,0.13,0.84,Color("#e2d3ab"),12)
			scroll.rotation.z = PI/2.0
			var tie := G.cylinder(item,Vector3(0,0.13,0),0.137,0.137,0.10,Color("#667872"),12)
			tie.rotation.z = PI/2.0
	return item

func can_interact(candidate: Node3D) -> bool:
	return enabled and is_inside_tree() and not get_tree().paused and is_instance_valid(candidate) and candidate == actor and candidate.is_inside_tree() and global_position.distance_to(candidate.global_position) <= Interaction.TARGET_RADIUS

func interact(candidate: Node3D) -> bool:
	if not can_interact(candidate):
		return false
	requested.emit(self)
	return true

func interaction_gesture() -> StringName:
	return &"deposit" if kind == DEPOT else &"pickup"
