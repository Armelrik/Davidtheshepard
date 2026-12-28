extends Node3D
const Interaction := preload("res://scripts/player/interaction.gd")
const Geometry := preload("res://scripts/world/geometry.gd")
signal collected
var actor: Node3D
var enabled := false
var taken := false

func _ready() -> void:
	add_to_group(Interaction.TARGET_GROUP)
	Geometry.cylinder(self, Vector3(0,0.25,0), 0.55, 0.42, 0.5, Color("#99643c"))
	for x in [-0.25, 0.25]:
		Geometry.sph(self, Vector3(x,0.56,0), Vector3(0.52,0.28,0.62), Color("#e8bf77"))
	var label := Label3D.new()
	label.text = "Provisions"
	label.position.y = 1.2
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 30
	add_child(label)

func can_interact(candidate: Node3D) -> bool:
	return enabled and not taken and is_instance_valid(candidate) and candidate == actor and global_position.distance_to(candidate.global_position) <= Interaction.TARGET_RADIUS

func interact(candidate: Node3D) -> bool:
	if not can_interact(candidate):
		return false
	taken = true
	hide()
	collected.emit()
	return true

func interaction_gesture() -> StringName:
	return &"pickup"
