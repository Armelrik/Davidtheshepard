extends Node3D
## The instrument is an authored low-poly prop, not an archaeological reconstruction.
const Geometry := preload("res://scripts/world/geometry.gd")
const Interaction := preload("res://scripts/player/interaction.gd")
signal activated
var actor: Node3D
var enabled := false
var taken := false
var pickup_mode := true
var performing := false
var _instrument: Node3D
var _elapsed := 0.0

static func make_instrument(parent: Node3D) -> Node3D:
	var model := Node3D.new()
	parent.add_child(model)
	var wood := Color("#9e6238")
	var gold := Color("#dfb26c")
	Geometry.box(model, Vector3(0,0.22,0), Vector3(0.82,0.38,0.26), wood)
	Geometry.box(model, Vector3(0,0.23,0.14), Vector3(0.64,0.26,0.03), gold)
	for sign_x in [-1,1]:
		var arm := Geometry.box(model, Vector3(sign_x * 0.46,0.70,0), Vector3(0.11,0.88,0.14), wood)
		arm.rotation.z = -sign_x * 0.18
		Geometry.sph(model, Vector3(sign_x * 0.53,1.15,0), Vector3(0.15,0.15,0.14), gold)
	Geometry.box(model, Vector3(0,1.07,0), Vector3(1.05,0.11,0.14), wood)
	for index in range(5):
		Geometry.box(model, Vector3((index-2)*0.13,0.71,0.10), Vector3(0.018,0.74,0.02), Color("#f4daa2"))
	return model

func _ready() -> void:
	add_to_group(Interaction.TARGET_GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_instrument = make_instrument(self)
	_instrument.position.y = 0.54
	if not pickup_mode:
		Geometry.cylinder(self, Vector3(0,0.03,0), 0.68,0.72,0.06,Color("#d2a865"),12)
		_instrument.hide()
	else:
		Geometry.box(self, Vector3(0,0.26,0), Vector3(1.16,0.48,0.62), Color("#705032"))
	var label := Label3D.new()
	label.text = "Lyre" if pickup_mode else "Espace du musicien"
	label.position.y = 1.86
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 30
	add_child(label)

func can_interact(candidate: Node3D) -> bool:
	return enabled and not taken and not performing and is_inside_tree() and not get_tree().paused and is_instance_valid(candidate) and candidate == actor and global_position.distance_to(candidate.global_position) <= Interaction.TARGET_RADIUS

func interact(candidate: Node3D) -> bool:
	if not can_interact(candidate): return false
	if pickup_mode:
		taken = true
		hide()
	activated.emit()
	return true

func interaction_gesture() -> StringName:
	return &"pickup" if pickup_mode else &""

func set_performing(value: bool) -> void:
	if pickup_mode: return
	performing = value
	_elapsed = 0.0
	_instrument.visible = value
	_instrument.rotation.z = 0.0

func _process(delta: float) -> void:
	if not performing: return
	_elapsed += delta
	_instrument.rotation.z = sin(_elapsed * 3.0) * 0.055
