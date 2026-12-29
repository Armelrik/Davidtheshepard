extends Node3D
## Neutral physical diorama or choice; no hidden award, just a reading prompt.
const G := preload("res://scripts/world/geometry.gd")
const Interaction := preload("res://scripts/player/interaction.gd")
signal requested(target: Node3D)
var actor: Node3D
var kind: StringName
var caption := ""
var enabled := false:
	set(value):
		enabled = value
		if is_instance_valid(prompt):
			_update_caption()
		if kind in [&"recognize",&"avoid"]:
			visible = value
var seen := false:
	set(value):
		seen = value
		if is_instance_valid(prompt):
			_update_caption()
var prompt: Label3D
const STONE := Color("#a3aea6")
const WOOD := Color("#87776a")
const IVORY := Color("#eee9db")

func _ready() -> void:
	add_to_group(Interaction.TARGET_GROUP)
	if kind in [&"recognize",&"avoid"]:
		G.cylinder(self,Vector3(0,0.09,0),0.74,0.85,0.18,STONE,12)
		G.box(self,Vector3(0,0.55,0),Vector3(1.3,0.9,0.4),STONE.darkened(0.18))
		visible = enabled
	else:
		G.box(self,Vector3(0,0.31,0),Vector3(3.0,0.62,1.65),STONE,true)
		G.box(self,Vector3(0,0.67,0),Vector3(3.1,0.12,1.8),IVORY)
		match kind:
			&"many":
				for x in [-0.95,0.0,0.95]:
					_sheep(Vector3(x,0.73,0))
			&"one":
				_sheep(Vector3(0,0.73,0))
				G.cylinder(self,Vector3(-0.96,0.88,0.12),0.26,0.31,0.3,WOOD)
				G.box(self,Vector3(0.88,0.78,0.1),Vector3(0.65,0.12,0.45),Color("#8da8a9"))
			&"taken":
				# Empty place in the enclosure, and another flock beside it.
				for x in [-1.25,-0.2]:
					G.box(self,Vector3(x,0.96,0.0),Vector3(0.08,0.46,1.04),WOOD)
				G.box(self,Vector3(-0.73,0.96,-0.47),Vector3(1.05,0.46,0.08),WOOD)
				_sheep(Vector3(0.82,0.73,0))
	prompt = Label3D.new()
	prompt.position.y = 1.65 if kind in [&"recognize",&"avoid"] else 1.94
	prompt.font_size = 34
	prompt.pixel_size = 0.0058
	prompt.outline_size = 8
	prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt.modulate = Color("#f1f5f2")
	add_child(prompt)
	_update_caption()

func _sheep(at: Vector3) -> void:
	G.sph(self,at+Vector3(0,0.26,0),Vector3(0.58,0.42,0.77),IVORY)
	G.sph(self,at+Vector3(0,0.35,0.39),Vector3(0.30,0.31,0.29),Color("#867c72"))
	for x in [-0.15,0.15]:
		for z in [-0.23,0.23]:
			G.box(self,at+Vector3(x,0.08,z),Vector3(0.08,0.17,0.08),WOOD)

func _update_caption() -> void:
	prompt.text = caption + (" · lu" if seen else "")
	prompt.visible = enabled or seen

func can_interact(candidate: Node3D) -> bool:
	return enabled and not seen and is_inside_tree() and not get_tree().paused and is_instance_valid(candidate) and candidate == actor and candidate.is_inside_tree() and global_position.distance_to(candidate.global_position) <= Interaction.TARGET_RADIUS

func interact(candidate: Node3D) -> bool:
	if not can_interact(candidate): return false
	requested.emit(self)
	return true
