extends Node3D

const Geometry = preload("res://scripts/world/geometry.gd")
const Controls = preload("res://scripts/core/controls.gd")
const State = preload("res://scripts/core/chapter_state.gd")
const PlayerScene = preload("res://scenes/player/player.tscn")
const CameraController = preload("res://scripts/player/camera_controller.gd")
const SheepScene = preload("res://scenes/animals/sheep.tscn")
const MobileControls = preload("res://scripts/ui/mobile_controls.gd")
const HUDScene = preload("res://scenes/ui/hud.tscn")
const WorldScene = preload("res://scenes/world/world_map.tscn")
const PEN := Vector3(0, 0, 25)
const PASTURE := Vector3(0, 0, -25)
const WATER := Vector3(-27, 0, -4)
const LOST := Vector3(27, 0, -6)
var state = State.new()
var player: CharacterBody3D
var sheep: Array[CharacterBody3D] = []
var hud: CanvasLayer
var camera: Camera3D
var beacon: Node3D
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	Controls.install()
	rng.seed = 11016
	_build_world()
	player = PlayerScene.instantiate()
	player.position = PEN + Vector3(0, 0.1, 0)
	add_child(player)
	player.flock_called.connect(call_flock)
	for id in range(10):
		var animal = SheepScene.instantiate()
		animal.sheep_id = id
		var angle := float(id) * TAU / 9.0
		animal.position = (PEN + Vector3(cos(angle) * 5.2, 0.1, sin(angle) * 5.2)) if id < 9 else LOST + Vector3(0, 0.1, 0)
		add_child(animal)
		sheep.append(animal)
	camera = CameraController.new()
	add_child(camera)
	camera.current = true
	camera.set_target(player)
	# First collision query happens on the physics tick, when the space is ready.
	camera.position = player.position + Vector3(0, 10.5, 14)
	camera.look_at(player.position + Vector3(0, 0.9, 0))
	hud = HUDScene.instantiate()
	add_child(hud)
	if MobileControls.enabled():
		var touch_layer := CanvasLayer.new()
		touch_layer.layer = 2
		add_child(touch_layer)
		var touch := MobileControls.new()
		touch.camera = camera
		touch_layer.add_child(touch)
	beacon = Node3D.new()
	add_child(beacon)
	Geometry.cylinder(beacon, Vector3(0, 3.5, 0), 0.09, 0.17, 7.0, Color("#f7d56f"), 6)
	Geometry.sph(beacon, Vector3(0, 7.1, 0), Vector3(0.7, 0.7, 0.7), Color("#e7b54e"))
	refresh_hud()

func call_flock(origin: Vector3) -> void:
	for animal in sheep:
		if animal.global_position.distance_to(origin) <= 12.0:
			animal.recruit(player)
	refresh_hud()

func recruited_count() -> int:
	var count := 0
	for animal in sheep:
		if animal.following:
			count += 1
	return count

func current_goal() -> Vector3:
	match state.stage:
		State.Stage.PASTURE: return PASTURE
		State.Stage.WATER: return WATER
		State.Stage.LOST: return LOST
		_: return PEN

func advance_objective() -> bool:
	var goal := current_goal()
	var near_count := 0
	for animal in sheep:
		if animal.following and animal.global_position.distance_to(goal) <= 12.0:
			near_count += 1
	return state.evaluate(recruited_count(), near_count, player.global_position.distance_to(goal) <= 6.0)

func refresh_hud() -> void:
	var goal := current_goal()
	var distance := player.global_position.distance_to(goal)
	var diff := goal - player.global_position
	var bearing := "ici"
	if distance > 6.0:
		bearing = ("est" if diff.x > 0 else "ouest") if absf(diff.x) > absf(diff.z) else ("sud" if diff.z > 0 else "nord")
	hud.refresh(State.TITLES[state.stage], State.HINTS[state.stage], recruited_count(), "Repère : %s · %.0f m" % [bearing, distance], state.stage == State.Stage.COMPLETE)
	if is_instance_valid(beacon):
		beacon.position = goal
		beacon.visible = state.stage not in [State.Stage.GATHER, State.Stage.COMPLETE]

func _physics_process(delta: float) -> void:
	camera.update_follow(delta)
	player.view_yaw = camera.yaw
	advance_objective()
	refresh_hud()
	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()

func _build_world() -> void:
	# The packed chapter includes the map so creators can inspect it in the editor.
	# This fallback preserves the contract if the chapter script is used standalone.
	if get_node_or_null("WorldMap") == null:
		add_child(WorldScene.instantiate())

func _tree(pos: Vector3) -> void:
	Geometry.cylinder(self, pos + Vector3(0,1.3,0), 0.18, 0.31, 2.6, Color("#806447"), 7)
	Geometry.sph(self, pos + Vector3(0,3.0,0), Vector3(3.2,2.5,3.4), Color("#536f43"))
	Geometry.sph(self, pos + Vector3(0.8,3.6,0.3), Vector3(2.2,2.1,2.5), Color("#71864a"))
