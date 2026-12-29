extends Node3D
## A visual choice token. It only emits a selection, never mutates quest state.
const G := preload("res://scripts/world/geometry.gd")
const Interaction := preload("res://scripts/player/interaction.gd")
signal selected(merciful: bool)
var actor: Node3D
var merciful := false
var enabled := false:
	set(value):
		enabled = value
		visible = value

func _ready() -> void:
	add_to_group(Interaction.TARGET_GROUP)
	# Both choices share the same neutral palette; no good/bad scoring.
	G.cylinder(self,Vector3(0,0.10,0),0.62,0.80,0.20,Color("#b4b8a7"),12)
	G.box(self,Vector3(0,0.61,0),Vector3(1.1,1.0,0.35),Color("#828d81"))
	var label := Label3D.new()
	label.text = "Épargner Saül" if merciful else "Rester dans la rancœur"
	label.position.y = 1.65
	label.font_size = 36
	label.pixel_size = 0.0065
	label.outline_size = 8
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color("#f3f5ea")
	add_child(label)
	visible = enabled

func can_interact(candidate: Node3D) -> bool:
	return enabled and is_inside_tree() and not get_tree().paused and is_instance_valid(candidate) and candidate == actor and candidate.is_inside_tree() and global_position.distance_to(candidate.global_position) <= Interaction.TARGET_RADIUS

func interact(candidate: Node3D) -> bool:
	if not can_interact(candidate):
		return false
	selected.emit(merciful)
	return true
