extends Node3D

const Geometry = preload("res://scripts/world/geometry.gd")
const ObjectiveMarker := preload("res://scripts/world/objective_marker.gd")
const Interaction = preload("res://scripts/player/interaction.gd")
const ChapterPresentation := preload("res://scripts/core/chapter_presentation.gd")
const Transition := preload("res://scripts/ui/chapter_transition.gd")
const Controls = preload("res://scripts/core/controls.gd")
const State = preload("res://scripts/core/chapter_state.gd")
const SaveService = preload("res://scripts/core/save_service.gd")
const FlockNeedsMonitor = preload("res://scripts/animals/flock_needs_monitor.gd")
const ShepherdJournal = preload("res://scripts/narrative/shepherd_journal.gd")
const Steering = preload("res://scripts/animals/flock_controller.gd")
const PlayerScene = preload("res://scenes/player/player.tscn")
const CameraController = preload("res://scripts/player/camera_controller.gd")
const SheepScene = preload("res://scenes/animals/sheep.tscn")
const MobileControls = preload("res://scripts/ui/mobile_controls.gd")
const HUDScene = preload("res://scenes/ui/hud.tscn")
const WorldScene = preload("res://scenes/world/world_map.tscn")
const DialoguePresenter = preload("res://scripts/narrative/dialogue_presenter.gd")
const VillageService = preload("res://scripts/narrative/village_service.gd")
const GardenService := preload("res://scripts/narrative/village_garden_service.gd")
const ScenicDiscovery := preload("res://scripts/world/scenic_discovery.gd")
const Hospitality := preload("res://scripts/narrative/hospitality_service.gd")
const RestCamp := preload("res://scripts/narrative/shepherd_rest_camp.gd")
const ServiceInventoryHud := preload("res://scripts/ui/service_inventory_hud.gd")
const VillagerScene = preload("res://scenes/npc/villager.tscn")
const JesseDialogue = preload("res://resources/dialogues/jesse_fr.tres")
const ArtisanDialogue = preload("res://resources/dialogues/artisan_fr.tres")
const PEN := Vector3(0, 0, 25)
const PASTURE := Vector3(0, 0, -25)
const WATER := Vector3(-27, 0, -4)
const LOST := Vector3(27, 0, -6)
var state = State.new()
var player: CharacterBody3D
var sheep: Array[CharacterBody3D] = []
var needs_monitor: Node
var journal: CanvasLayer
var _needs_summary := ""
var hud: CanvasLayer
var dialogue_presenter: DialoguePresenter
var villagers: Array[Node3D] = []
var village_service: Node3D
var garden_service: Node3D
var scenic_discovery: Node3D
var rest_camp: Node3D
var hospitality: Node3D
var service_inventory: Control
var touch_controls: Control
var camera: Camera3D
var beacon: Node3D
var rng := RandomNumberGenerator.new()

@export var checkpoint_path := SaveService.DEFAULT_PATH
var checkpoint_settings: Dictionary = SaveService.DEFAULT_SETTINGS.duplicate()
var checkpoint_message := ""
var _checkpoint_message_remaining := 0.0
var _save_service: SaveService
var _checkpoint_active := false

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
		animal.visual.configure_care_zones(PASTURE, WATER, PEN)
		sheep.append(animal)
	needs_monitor = FlockNeedsMonitor.new()
	needs_monitor.configure(sheep, PASTURE, WATER, PEN)
	_needs_summary = needs_monitor.summary_text()
	needs_monitor.summary_changed.connect(_on_needs_summary_changed)
	add_child(needs_monitor)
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
		touch_controls = MobileControls.new()
		touch_controls.camera = camera
		touch_layer.add_child(touch_controls)
	_build_village_dialogues()
	village_service = VillageService.new()
	village_service.actor = player
	village_service.presenter = dialogue_presenter
	add_child(village_service)
	garden_service = GardenService.new()
	garden_service.actor = player
	garden_service.presenter = dialogue_presenter
	add_child(garden_service)
	scenic_discovery = ScenicDiscovery.new()
	scenic_discovery.actor = player
	scenic_discovery.presenter = dialogue_presenter
	add_child(scenic_discovery)
	rest_camp = RestCamp.new()
	rest_camp.actor = player
	rest_camp.presenter = dialogue_presenter
	add_child(rest_camp)
	hospitality = Hospitality.new()
	hospitality.actor = player
	hospitality.presenter = dialogue_presenter
	add_child(hospitality)
	service_inventory = ServiceInventoryHud.new()
	service_inventory.configure(village_service, garden_service, hud)
	hud.root.add_child(service_inventory)
	journal = ShepherdJournal.new()
	add_child(journal)
	beacon = ObjectiveMarker.new()
	add_child(beacon)
	# Current scene identity is reliable after insertion; standalone fixtures never touch saves.
	call_deferred("_initialize_checkpoint")
	refresh_hud()

func _build_village_dialogues() -> void:
	# Added after HUD and mobile controls so its modal handles inputs first.
	dialogue_presenter = DialoguePresenter.new()
	dialogue_presenter.name = "DialoguePresenter"
	add_child(dialogue_presenter)
	for spec in [["Jesse", JesseDialogue, Vector3(21, 0, 19)], ["Artisan", ArtisanDialogue, Vector3(28, 0, 25)]]:
		var npc := VillagerScene.instantiate() as Node3D
		npc.name = spec[0]
		npc.dialogue_resource = spec[1]
		npc.position = spec[2]
		npc.presenter = dialogue_presenter
		npc.actor = player
		# Two short authored loops on the open plaza; not a new navigation mesh.
		npc.routine_offsets = PackedVector3Array([Vector3.ZERO, Vector3(-2.5, 0, -1.5), Vector3(-1, 0, -3.5)]) if spec[0] == "Jesse" else PackedVector3Array([Vector3.ZERO, Vector3(3, 0, -1), Vector3(3, 0, -4)])
		add_child(npc)
		villagers.append(npc)

func _initialize_checkpoint() -> void:
	if _checkpoint_active or get_tree().current_scene != self:
		return
	_checkpoint_active = true
	_save_service = SaveService.new(checkpoint_path)
	var saved := _save_service.load_checkpoint()
	_show_checkpoint_message(_save_service.last_message)
	if not saved.is_empty():
		if state.restore_stage(saved.stage):
			checkpoint_settings = saved.settings.duplicate()
			_restore_formation(saved.recruited_ids)
		else:
			_show_checkpoint_message("Sauvegarde invalide : nouvelle partie.")
	state.objective_changed.connect(_save_progress)
	refresh_hud()
	ChapterPresentation.install(self, player, 1)

func _restore_formation(ids: Array) -> void:
	# Deterministic known landmarks, not coordinates from disk. At the end of each
	# objective, resume at that objective's safe anchor with the recruited flock.
	var anchor := PEN
	match state.stage:
		State.Stage.WATER: anchor = PASTURE
		State.Stage.LOST: anchor = WATER
		State.Stage.RETURN: anchor = LOST
	player.global_position = anchor + Vector3.UP * 0.1
	player.velocity = Vector3.ZERO
	for animal in sheep:
		if ids.has(animal.sheep_id):
			animal.global_position = anchor + Steering.formation_offset(animal.sheep_id) + Vector3.UP * 0.1
			animal.velocity = Vector3.ZERO
			animal.recruit(player)
	camera.global_position = player.global_position + Vector3(0, 10.5, 14)
	camera.look_at(player.global_position + Vector3(0, 0.9, 0))

func _save_progress(_previous: int, next: int) -> void:
	if not _checkpoint_active:
		return
	var ids: Array[int] = []
	for animal in sheep:
		if animal.following:
			ids.append(animal.sheep_id)
	var saved := _save_service.save_checkpoint(next, ids, checkpoint_settings)
	_show_checkpoint_message(_save_service.last_message)
	if saved and next == State.Stage.COMPLETE:
		_show_transition.call_deferred(1, "res://scenes/world/chapter_two.tscn", true)

func _show_checkpoint_message(message: String) -> void:
	checkpoint_message = message
	_checkpoint_message_remaining = 4.0
	print("CHECKPOINT: ", message)

func restart_chapter() -> bool:
	if get_tree().current_scene != self:
		return false
	if _checkpoint_active and not _save_service.clear():
		_show_checkpoint_message(_save_service.last_message)
		refresh_hud()
		return false
	get_tree().paused = false
	return get_tree().reload_current_scene() == OK

func call_flock(origin: Vector3) -> void:
	for animal in sheep:
		if not animal.following and Interaction.within_flock_range(origin, animal):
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

func _on_needs_summary_changed(message: String) -> void:
	_needs_summary = message

func refresh_hud() -> void:
	journal.update_stage(state.stage)
	var goal := current_goal()
	var distance := player.global_position.distance_to(goal)
	var diff := goal - player.global_position
	var bearing := "ici"
	if distance > 6.0:
		bearing = ("est" if diff.x > 0 else "ouest") if absf(diff.x) > absf(diff.z) else ("sud" if diff.z > 0 else "nord")
	var direction := "Repère : %s · %.0f m" % [bearing, distance]
	if not _needs_summary.is_empty():
		direction += "\n" + _needs_summary
	var optional_goal := optional_goal_text()
	if not optional_goal.is_empty():
		direction += "\n" + optional_goal
	if _checkpoint_message_remaining > 0.0:
		direction += "\n" + checkpoint_message
	hud.refresh(State.TITLES[state.stage], State.HINTS[state.stage], recruited_count(), direction, state.stage == State.Stage.COMPLETE)
	if is_instance_valid(beacon):
		beacon.position = goal
		beacon.visible = state.stage not in [State.Stage.GATHER, State.Stage.COMPLETE]

## One optional hint at a time: an unfinished service takes priority over
## completed ones, keeping the small-screen HUD compact.
func optional_goal_text() -> String:
	if is_instance_valid(garden_service) and garden_service.phase == GardenService.Phase.WATER:
		return garden_service.status_text()
	if is_instance_valid(village_service) and village_service.phase in [VillageService.Phase.COLLECT, VillageService.Phase.RETURN]:
		return village_service.status_text()
	if is_instance_valid(hospitality) and hospitality.phase in [Hospitality.Phase.FETCH, Hospitality.Phase.SHARE]:
		return hospitality.status_text()
	if is_instance_valid(garden_service) and garden_service.phase == GardenService.Phase.COMPLETE:
		return garden_service.status_text()
	if is_instance_valid(hospitality) and hospitality.phase == Hospitality.Phase.COMPLETE:
		return hospitality.status_text()
	return village_service.status_text() if is_instance_valid(village_service) else ""

func interaction_caption(target: Node3D) -> String:
	if is_instance_valid(scenic_discovery) and target == scenic_discovery: return "Découvrir"
	if is_instance_valid(rest_camp) and target == rest_camp: return "Repos"
	if is_instance_valid(hospitality) and target in [hospitality.traveller, hospitality.provisions]: return target.interaction_caption()
	if is_instance_valid(garden_service):
		if target == garden_service.well: return "Puiser"
		if target == garden_service.garden: return "Arroser"
	return "Parler"

func _physics_process(delta: float) -> void:
	_checkpoint_message_remaining = maxf(0.0, _checkpoint_message_remaining - delta)
	camera.update_follow(delta)
	player.view_yaw = camera.yaw
	if is_instance_valid(touch_controls):
		var target: Node3D = player.interaction.nearest_target(player)
		touch_controls.set_talk_available(is_instance_valid(target), interaction_caption(target))
	advance_objective()
	refresh_hud()
	if Input.is_action_just_pressed("restart"):
		hud.pause_menu.request_restart_from_game()

func _build_world() -> void:
	# The packed chapter includes the map so creators can inspect it in the editor.
	# This fallback preserves the contract if the chapter script is used standalone.
	if get_node_or_null("WorldMap") == null:
		add_child(WorldScene.instantiate())

func _tree(pos: Vector3) -> void:
	Geometry.cylinder(self, pos + Vector3(0,1.3,0), 0.18, 0.31, 2.6, Color("#806447"), 7)
	Geometry.sph(self, pos + Vector3(0,3.0,0), Vector3(3.2,2.5,3.4), Color("#536f43"))
	Geometry.sph(self, pos + Vector3(0.8,3.6,0.3), Vector3(2.2,2.1,2.5), Color("#71864a"))

func return_to_main_menu() -> bool:
	if get_tree().current_scene != self: return false
	get_tree().paused = false
	return get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn") == OK

func _show_transition(chapter_number: int, next_scene_path: String, can_continue: bool) -> void:
	Transition.present(self, chapter_number, next_scene_path, can_continue)
