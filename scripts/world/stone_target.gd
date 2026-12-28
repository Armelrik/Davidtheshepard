extends Node3D
## A collectible stylised brook pebble. The chapter owns the five-stone tally.
const Interaction := preload("res://scripts/player/interaction.gd")
const Geometry := preload("res://scripts/world/geometry.gd")
signal activated

var actor: Node3D
var enabled := false:
	set(value):
		enabled = value
		if is_instance_valid(_hint):
			_hint.visible = enabled and not taken
		if is_instance_valid(_marker):
			_marker.visible = enabled and not taken
var taken := false
var _hint: Label3D
var _marker: Node3D

func _ready() -> void:
	add_to_group(Interaction.TARGET_GROUP)
	Geometry.sph(self,Vector3(0,0.14,0),Vector3(0.48,0.29,0.40),Color("#aaa591"))
	_marker = Geometry.cylinder(self,Vector3(0,0.025,0),0.37,0.37,0.04,Color("#d2b46d"),12)
	_marker.visible = enabled and not taken
	_hint = Label3D.new()
	_hint.text = "Pierre"
	_hint.position.y = 0.85
	_hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hint.font_size = 24
	_hint.outline_size = 7
	_hint.modulate = Color("#fff1c7")
	_hint.visible = enabled and not taken
	add_child(_hint)

func can_interact(candidate: Node3D) -> bool:
	return enabled and not taken and is_inside_tree() and not get_tree().paused and is_instance_valid(candidate) and candidate == actor and candidate.is_inside_tree() and global_position.distance_to(candidate.global_position) <= Interaction.TARGET_RADIUS

func interact(candidate: Node3D) -> bool:
	if not can_interact(candidate):
		return false
	taken = true
	hide()
	activated.emit()
	return true

func interaction_gesture() -> StringName:
	return &"pickup"
