extends Node3D
## A small, non-solid village interaction target; service owns its state.
const Geometry := preload("res://scripts/world/geometry.gd")
const Interaction := preload("res://scripts/player/interaction.gd")
const MobileControls := preload("res://scripts/ui/mobile_controls.gd")
const NPCVisual := preload("res://scripts/narrative/npc_rigged_visual.gd")
const MODEL_PATH := "res://assets/models/quaternius/Villageoise.glb"

enum Role { REQUESTER, NEIGHBOR }
var service: Node
var role: Role = Role.REQUESTER
var actor: Node3D
var basket: Node3D
@export var use_character_model := true
var _visual: Node3D
var _rigged: NPCVisual
var _nameplate: Label3D
var _hint: Label3D
var _prompt: Label3D

func _ready() -> void:
	add_to_group(Interaction.TARGET_GROUP)
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	if not _try_character_model():
		_build_placeholder()
	basket = Node3D.new()
	basket.name = "Basket"
	basket.position = Vector3(0.82, 0.02, 0)
	add_child(basket)
	_build_basket()
	_nameplate = _label("La potière" if role == Role.REQUESTER else "La voisine", 2.45, 28, Color("#f8edc8"))
	_hint = _label("", 2.87, 30, Color("#ffe39b"))
	_prompt = _label("Parler" if MobileControls.enabled() else "E : parler", 2.02, 24, Color("#ffe39b"))
	_nameplate.hide()
	_hint.hide()
	_prompt.hide()

func character_model_path() -> String:
	return MODEL_PATH

func has_rigged_visual() -> bool:
	return is_instance_valid(_rigged) and _rigged.is_active()

func rigged_clip() -> StringName:
	return _rigged.current_clip() if has_rigged_visual() else &""

func _try_character_model() -> bool:
	if not use_character_model or not ResourceLoader.exists(MODEL_PATH, "PackedScene"):
		return false
	var scene := ResourceLoader.load(MODEL_PATH, "PackedScene") as PackedScene
	if scene == null:
		return false
	var driver := NPCVisual.new()
	driver.name = "RiggedModel"
	driver.model_scene = scene
	driver.model_scale = 1.0 if role == Role.REQUESTER else 0.96
	driver.model_yaw_degrees = 0.0
	driver.idle_animation = &"Idle"
	driver.walk_animation = &"Walk"
	driver.run_animation = &""
	driver.call_animation = &""
	if is_instance_valid(service):
		driver.presenter = service.presenter
	_visual.add_child(driver)
	if not driver.is_active():
		_visual.remove_child(driver)
		driver.queue_free()
		return false
	_rigged = driver
	return true

func can_interact(candidate: Node3D) -> bool:
	return is_instance_valid(service) and service.can_interact_target(role, candidate)

func interact(candidate: Node3D) -> bool:
	if not is_instance_valid(service) or not service.begin_dialogue(role, candidate):
		return false
	if has_rigged_visual() and is_instance_valid(service.presenter):
		# Service may present an offer, reminder, or delivery conversation.
		# Bind the successful interaction's resource, never the other target.
		_rigged.presenter = service.presenter
		_rigged.dialogue_resource = service.presenter.current
	return true

func _process(delta: float) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(service):
		_nameplate.hide()
		_hint.hide()
		_prompt.hide()
		return
	var diff := actor.global_position - global_position
	var nearby := can_interact(actor)
	_nameplate.visible = diff.length_squared() < 15.0 * 15.0
	_hint.text = service.target_hint(role)
	_hint.visible = _nameplate.visible and not _hint.text.is_empty()
	_prompt.visible = nearby
	if nearby and Vector2(diff.x, diff.z).length_squared() > 0.001:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(diff.x, diff.z), clampf(delta * 6.0, 0.0, 1.0))
	if has_rigged_visual():
		_rigged.update_pose(delta, 0.0, 1.0)

func _label(caption: String, height: float, font_size: int, color: Color) -> Label3D:
	var text := Label3D.new()
	text.text = caption
	text.position.y = height
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.font_size = font_size
	text.outline_size = 6
	text.modulate = color
	text.pixel_size = 0.0045
	add_child(text)
	return text

func _build_placeholder() -> void:
	# Original temporary low-poly tunics; no outside models or reconstruction claim.
	var skin := Color("#a97c57") if role == Role.REQUESTER else Color("#bc8d66")
	var robe := Color("#8d704d") if role == Role.REQUESTER else Color("#698577")
	var shawl := Color("#daab78") if role == Role.REQUESTER else Color("#d9c49a")
	Geometry.cylinder(_visual, Vector3(0, 0.95, 0), 0.25, 0.40, 1.31, robe, 8)
	Geometry.cylinder(_visual, Vector3(0, 1.03, 0), 0.29, 0.31, 0.11, shawl.darkened(0.15), 8)
	Geometry.sph(_visual, Vector3(0, 1.72, 0), Vector3(0.58, 0.63, 0.53), shawl)
	Geometry.sph(_visual, Vector3(0, 1.67, 0.13), Vector3(0.42, 0.48, 0.39), skin)
	Geometry.sph(_visual, Vector3(0, 1.41, -0.07), Vector3(0.58, 0.34, 0.42), shawl)
	for side in [-1, 1]:
		var arm := Geometry.cylinder(_visual, Vector3(side * 0.32, 1.16, 0.02), 0.10, 0.085, 0.55, robe, 7)
		arm.rotation.z = side * 0.19
		Geometry.sph(_visual, Vector3(side * 0.37, 0.86, 0.04), Vector3(0.17, 0.22, 0.17), skin)
		Geometry.sph(_visual, Vector3(side * 0.09, 1.74, 0.29), Vector3(0.05, 0.05, 0.03), Color("#302b22"))
		Geometry.box(_visual, Vector3(side * 0.15, 0.10, 0.04), Vector3(0.18, 0.20, 0.34), Color("#67503b"))

func _build_basket() -> void:
	var wicker := Color("#b68a51")
	Geometry.cylinder(basket, Vector3(0, 0.23, 0), 0.39, 0.29, 0.46, wicker, 10)
	Geometry.cylinder(basket, Vector3(0, 0.46, 0), 0.40, 0.40, 0.075, wicker.lightened(0.16), 10)
	Geometry.cylinder(basket, Vector3(0, 0.50, 0), 0.34, 0.34, 0.02, wicker.darkened(0.36), 10)
	# A compact arched handle made of short segments.
	for index in range(6):
		var a := PI * float(index) / 6.0
		var b := PI * float(index + 1) / 6.0
		var left := Vector3(cos(a) * 0.32, 0.5 + sin(a) * 0.36, 0)
		var right := Vector3(cos(b) * 0.32, 0.5 + sin(b) * 0.36, 0)
		var bar := Geometry.box(basket, (left + right) * 0.5, Vector3(0.085, left.distance_to(right) + 0.022, 0.075), wicker.darkened(0.12))
		bar.rotation.z = atan2(-(right - left).x, (right - left).y)
