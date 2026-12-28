extends Node3D
## Decorative interaction targets, using the existing CC0 rig when available.
const Geometry := preload("res://scripts/world/geometry.gd")
const Interaction := preload("res://scripts/player/interaction.gd")
const MobileControls := preload("res://scripts/ui/mobile_controls.gd")
const NPCVisual := preload("res://scripts/narrative/npc_rigged_visual.gd")
const DialogueData := preload("res://resources/dialogues/dialogue_data.gd")
const MODEL_PATH := "res://assets/models/quaternius/Villager.glb"
enum Role { TRAVELLER, BREAD }
var service: Node
var role: Role
var bread: Node3D
var _visual: Node3D
var _rigged: NPCVisual
var _nameplate: Label3D
var _prompt: Label3D

func _ready() -> void:
	add_to_group(Interaction.TARGET_GROUP)
	_visual = Node3D.new()
	add_child(_visual)
	if role == Role.TRAVELLER:
		_build_traveller()
	_build_mat()
	bread = Node3D.new()
	bread.position = Vector3(0.8 if role == Role.TRAVELLER else 0.0, 0.1, 0.4)
	add_child(bread)
	Geometry.sph(bread, Vector3.ZERO, Vector3(0.55,0.22,0.35), Color("#ae8759"))
	for x in [-0.12,0.0,0.12]:
		Geometry.box(bread, Vector3(x,0.099,0), Vector3(0.035,0.012,0.17), Color("#d0b38a"))
	_nameplate = _label("Le voyageur" if role == Role.TRAVELLER else "Portion de pain", 2.45 if role == Role.TRAVELLER else 0.95)
	_prompt = _label("", 1.99 if role == Role.TRAVELLER else 0.6)

func _build_mat() -> void:
	var at := Vector3(0.8 if role == Role.TRAVELLER else 0.0, 0.035, 0.4)
	Geometry.box(self, at, Vector3(0.95,0.07,0.85), Color("#9c957d"))
	for z in [-0.37,0.37]:
		Geometry.box(self, at + Vector3(0,0.04,z), Vector3(0.95,0.016,0.06), Color("#658577"))

func _build_traveller() -> void:
	if ResourceLoader.exists(MODEL_PATH, "PackedScene"):
		var scene := ResourceLoader.load(MODEL_PATH, "PackedScene") as PackedScene
		if scene != null:
			var driver := NPCVisual.new()
			driver.model_scene = scene
			driver.model_scale = 1.0
			driver.model_yaw_degrees = 0.0
			driver.idle_animation = &"Idle"
			driver.walk_animation = &"Walk"
			driver.run_animation = &""
			driver.call_animation = &""
			driver.presenter = service.presenter
			_visual.add_child(driver)
			if driver.is_active():
				_rigged = driver
				return
			_visual.remove_child(driver)
			driver.queue_free()
	# Original low-poly fallback if the optional model cannot load.
	Geometry.cylinder(_visual, Vector3(0,0.83,0), 0.25,0.34,1.3,Color("#73877d"),8)
	Geometry.sph(_visual, Vector3(0,1.66,0), Vector3(0.48,0.54,0.45),Color("#a77d65"))
	Geometry.sph(_visual, Vector3(0,1.9,0), Vector3(0.54,0.23,0.49),Color("#81796a"))
	for x in [-0.16,0.16]:
		Geometry.box(_visual, Vector3(x,0.16,0.08), Vector3(0.21,0.28,0.34),Color("#574c44"))

func set_speaking_data(data: DialogueData) -> void:
	if is_instance_valid(_rigged):
		_rigged.dialogue_resource = data

func can_interact(candidate: Node3D) -> bool:
	return is_instance_valid(service) and service.can_interact_target(role, candidate)

func interact(candidate: Node3D) -> bool:
	return is_instance_valid(service) and service.interact_target(role, candidate)

func interaction_gesture() -> StringName:
	return &"pickup" if role == Role.BREAD else &"talk"

func interaction_caption() -> String:
	if role == Role.BREAD: return "Prendre"
	return "Partager" if service.phase == service.Phase.SHARE else "Parler"

func _process(delta: float) -> void:
	if not is_instance_valid(service) or not is_instance_valid(service.actor):
		_nameplate.hide()
		_prompt.hide()
		return
	var actor: Node3D = service.actor
	var diff := actor.global_position - global_position
	var available := can_interact(actor)
	var router: Node = actor.get("interaction")
	var selected: bool = available and is_instance_valid(router) and router.nearest_target(actor) == self
	_prompt.text = interaction_caption() if MobileControls.enabled() else "E : " + interaction_caption().to_lower()
	_prompt.visible = selected
	_nameplate.visible = diff.length_squared() < 9.0 * 9.0 and (role == Role.TRAVELLER or bread.visible)
	if role == Role.TRAVELLER and selected and Vector2(diff.x,diff.z).length_squared() > 0.001:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(diff.x,diff.z), clampf(delta*6.0,0,1))
	if is_instance_valid(_rigged):
		_rigged.update_pose(delta, 0.0, 1.0)

func _label(text: String, height: float) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.position.y = height
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 27
	label.outline_size = 6
	label.modulate = Color("#e9f2e7")
	label.pixel_size = 0.0045
	label.visible = false
	add_child(label)
	return label
