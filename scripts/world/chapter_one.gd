extends Node3D

const Geometry = preload("res://scripts/world/geometry.gd")
const Controls = preload("res://scripts/core/controls.gd")
const State = preload("res://scripts/core/chapter_state.gd")
const PlayerScene = preload("res://scenes/player/player.tscn")
const SheepScene = preload("res://scenes/animals/sheep.tscn")
const HUDScene = preload("res://scenes/ui/hud.tscn")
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
	camera = Camera3D.new()
	add_child(camera)
	camera.current = true
	camera.fov = 52.0
	camera.position = player.position + Vector3(0, 10.5, 14)
	camera.look_at(player.position + Vector3(0, 0.9, 0))
	hud = HUDScene.instantiate()
	add_child(hud)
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
	camera.position = camera.position.lerp(player.global_position + Vector3(0, 10.5, 14), minf(delta * 6.0, 1.0))
	camera.look_at(player.global_position + Vector3(0, 0.9, 0))
	advance_objective()
	refresh_hud()
	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()

func _build_world() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#6a9cbb")
	sky_mat.sky_horizon_color = Color("#d5dac0")
	sky_mat.ground_bottom_color = Color("#96a37a")
	sky_mat.ground_horizon_color = Color("#d5dac0")
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e2e4d7")
	env.ambient_light_energy = 0.65
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -40, 0)
	sun.light_color = Color("#fff1cc")
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)
	Geometry.box(self, Vector3(0, -0.5, 0), Vector3(84, 1, 84), Color("#819655"), true)
	for x in [-42.0, 42.0]:
		Geometry.box(self, Vector3(x, 1, 0), Vector3(1, 2, 84), Color("#8b8b68"), true)
	for z in [-42.0, 42.0]:
		Geometry.box(self, Vector3(0, 1, z), Vector3(84, 2, 1), Color("#8b8b68"), true)
	# Four distinct goal landmarks, clear walking space.
	Geometry.cylinder(self, PEN + Vector3(0, 0.02, 0), 7.0, 7.0, 0.04, Color("#c4a679"), 16)
	Geometry.cylinder(self, PASTURE + Vector3(0, 0.02, 0), 8.0, 8.0, 0.04, Color("#668e4c"), 16)
	Geometry.cylinder(self, WATER + Vector3(0, 0.025, 0), 6.0, 6.0, 0.05, Color("#699fad"), 16)
	Geometry.cylinder(self, LOST + Vector3(0, 0.025, 0), 6.0, 6.0, 0.05, Color("#b7a481"), 12)
	for i in range(-3, 4):
		Geometry.box(self, PEN + Vector3(i * 2.0, 0.5, 7.0), Vector3(0.21, 1.0, 0.21), Color("#79563c"))
	Geometry.box(self, PEN + Vector3(0, 0.67, 7), Vector3(12.4, 0.17, 0.23), Color("#a27d50"))
	# Small stone shelter and pasture trees.
	Geometry.box(self, PEN + Vector3(-10, 1.0, 4), Vector3(4, 2, 4), Color("#c9b388"), true)
	Geometry.box(self, PEN + Vector3(-10, 2.14, 4), Vector3(4.5, 0.35, 4.5), Color("#ab7751"))
	for offset in [Vector3(-8,0,-6), Vector3(8,0,1), Vector3(5,0,-8)]:
		_tree(PASTURE + offset)
	for i in range(15):
		var pos := LOST + Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6))
		if pos.distance_to(LOST) > 3.0:
			Geometry.sph(self, pos + Vector3(0,0.35,0), Vector3(rng.randf_range(0.8,2.4),rng.randf_range(0.6,1.3),rng.randf_range(0.8,2.4)), Color("#9d927c"))
	for i in range(110):
		var pos := Vector3(rng.randf_range(-39,39), 0.04, rng.randf_range(-39,39))
		if [PEN, PASTURE, WATER, LOST].any(func(p): return pos.distance_to(p) < 9.0):
			continue
		var tint := Color("#6e8746") if i % 2 == 0 else Color("#a2a563")
		Geometry.cylinder(self, pos, rng.randf_range(0.4,1.5), 1.0, 0.035, tint, 6)
	for i in range(18):
		var angle := i * TAU / 18.0
		var pos := Vector3(cos(angle)*52, 1.5, sin(angle)*52)
		Geometry.sph(self, pos, Vector3(16, 5 + rng.randf_range(0,7), 12), Color("#88936b"))

func _tree(pos: Vector3) -> void:
	Geometry.cylinder(self, pos + Vector3(0,1.3,0), 0.18, 0.31, 2.6, Color("#806447"), 7)
	Geometry.sph(self, pos + Vector3(0,3.0,0), Vector3(3.2,2.5,3.4), Color("#536f43"))
	Geometry.sph(self, pos + Vector3(0.8,3.6,0.3), Vector3(2.2,2.1,2.5), Color("#71864a"))
