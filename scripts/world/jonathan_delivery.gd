extends Node3D
## A one-use co-operative delivery marker. The chapter owns the two contributions.
const Geometry := preload("res://scripts/world/geometry.gd")
const Interaction := preload("res://scripts/player/interaction.gd")
signal delivered
var actor: Node3D
var enabled := false
var deposited := false
var david_bundle: Node3D
var jonathan_bundle: Node3D

static func make_bundle(parent: Node3D) -> Node3D:
	var bundle := Node3D.new()
	parent.add_child(bundle)
	Geometry.cylinder(bundle, Vector3(0,0.12,0), 0.39, 0.32, 0.24, Color("#86603e"), 8)
	for x in [-0.19, 0.19]:
		Geometry.sph(bundle, Vector3(x,0.29,0), Vector3(0.35,0.22,0.45), Color("#e8bf77"))
	Geometry.box(bundle, Vector3(0,0.24,0), Vector3(0.08,0.1,0.75), Color("#a0764d"))
	return bundle

func _ready() -> void:
	add_to_group(Interaction.TARGET_GROUP)
	Geometry.box(self, Vector3(0,0.65,0), Vector3(2.4,0.21,1.15), Color("#80654f"), true)
	for x in [-0.92, 0.92]:
		Geometry.box(self, Vector3(x,0.27,0), Vector3(0.23,0.55,0.84), Color("#80654f"))
	Geometry.box(self, Vector3(0,0.78,0), Vector3(2.18,0.06,0.98), Color("#738f81"))
	david_bundle = make_bundle(self)
	david_bundle.position = Vector3(0.65,0.8,0)
	david_bundle.hide()
	jonathan_bundle = make_bundle(self)
	jonathan_bundle.position = Vector3(-0.65,0.8,0)
	jonathan_bundle.hide()
	var label := Label3D.new()
	label.text = "Table du partage"
	label.position.y = 1.65
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 30
	label.outline_size = 6
	add_child(label)

func can_interact(candidate: Node3D) -> bool:
	return enabled and not deposited and is_instance_valid(candidate) and candidate == actor and global_position.distance_to(candidate.global_position) <= Interaction.TARGET_RADIUS

func interact(candidate: Node3D) -> bool:
	if not can_interact(candidate):
		return false
	deposited = true
	david_bundle.show()
	delivered.emit()
	return true

func show_companion_bundle() -> void:
	jonathan_bundle.show()

func interaction_gesture() -> StringName:
	return &"pickup"
