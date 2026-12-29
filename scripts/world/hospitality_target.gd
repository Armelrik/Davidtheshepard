extends Node3D
## One-shot, proximity-gated target. Quest orchestration owns state transitions.
const G := preload("res://scripts/world/geometry.gd")
const Interaction := preload("res://scripts/player/interaction.gd")
signal used(kind: StringName)
var actor: Node3D
var kind: StringName
var caption := ""
var enabled := false:
	set(value):
		enabled = value
		if is_instance_valid(prompt):
			prompt.visible = value
var taken := false
var objects: Node3D
var prompt: Label3D

func _ready() -> void:
	add_to_group(Interaction.TARGET_GROUP)
	objects = Node3D.new()
	add_child(objects)
	match kind:
		&"food":
			G.cylinder(objects,Vector3(0,0.20,0),0.47,0.38,0.4,Color("#946c50"))
			for x in [-0.20,0.20]:
				G.sph(objects,Vector3(x,0.45,0),Vector3(0.48,0.32,0.52),Color("#d0ad76"))
		&"water":
			G.cylinder(objects,Vector3(0,0.28,0),0.29,0.39,0.55,Color("#b28172"),12)
			G.cylinder(objects,Vector3(0,0.63,0),0.15,0.2,0.20,Color("#b28172"),12)
	prompt = Label3D.new()
	prompt.text = caption
	prompt.position.y = 1.5
	prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt.font_size = 34
	prompt.pixel_size = 0.0055
	prompt.outline_size = 8
	prompt.modulate = Color("#f1f5f2")
	add_child(prompt)
	prompt.visible = enabled

func can_interact(candidate: Node3D) -> bool:
	return enabled and not taken and is_inside_tree() and not get_tree().paused and is_instance_valid(candidate) and candidate == actor and candidate.is_inside_tree() and global_position.distance_to(candidate.global_position) <= Interaction.TARGET_RADIUS

func interact(candidate: Node3D) -> bool:
	if not can_interact(candidate):
		return false
	taken = true
	enabled = false
	objects.hide()
	used.emit(kind)
	return true

func interaction_gesture() -> StringName:
	return &"pickup" if kind in [&"food",&"water"] else &""
