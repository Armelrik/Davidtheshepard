extends Node3D
## Chapter 6, after Éla: fictional helping activity inspired by 1 Samuel 18:1–4.
## Neither an attested incident nor a literal dialogue. No spiritual score.
const ChapterPresentation := preload("res://scripts/core/chapter_presentation.gd")
const Transition := preload("res://scripts/ui/chapter_transition.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Player := preload("res://scenes/player/player.tscn")
const CameraController := preload("res://scripts/player/camera_controller.gd")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Dialogue := preload("res://resources/dialogues/dialogue_data.gd")
const Villager := preload("res://scenes/npc/villager.tscn")
const Companion := preload("res://scripts/world/jonathan_companion.gd")
const Delivery := preload("res://scripts/world/jonathan_delivery.gd")
const Pickup := preload("res://scripts/world/story_pickup.gd")
const ObjectiveMarker := preload("res://scripts/world/objective_marker.gd")
const Mobile := preload("res://scripts/ui/mobile_controls.gd")
const Pause := preload("res://scripts/ui/pause_menu.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const Inventory := preload("res://scripts/core/mission_inventory.gd")
const InventoryHUD := preload("res://scripts/ui/inventory_hud.gd")
const Geometry := preload("res://scripts/world/geometry.gd")
const NEXT_SCENE := "res://scenes/world/chapter_seven.tscn"
const FIRST_ID := &"jonathan_friendship_meeting"
const WORKER_ID := &"jonathan_friendship_worker"
const FINAL_ID := &"jonathan_friendship_final"
const SOURCE_POINT := Vector3(-3.0,0,9.0)
const DROP_POINT := Vector3(-2.2,0,0.3)
const OBJECTIVES := [
	"Rencontre Jonathan dans la cour",
	"Prends un panier de provisions",
	"Dépose ton panier sur la table",
	"Parle au serviteur",
	"Retrouve Jonathan",
]
@export var checkpoint_path := Progress.Save.DEFAULT_PATH
@export var progress_path := Progress.DEFAULT_PATH
var step := 0
var complete := false
var companion_arrived := false
var player: CharacterBody3D
var camera: Camera3D
var presenter: Presenter
var inventory := Inventory.new()
var jonathan: Companion
var worker: Node3D
var supply: Pickup
var delivery: Delivery
var carried_bundle: Node3D
var companion_supply: Node3D
var marker: Node3D
var objective: Label
var touch: Control
var pause_menu: CanvasLayer

func _ready() -> void:
	Controls.install()
	player = Player.instantiate()
	player.position = Vector3(0,0.1,17)
	add_child(player)
	camera = CameraController.new()
	add_child(camera)
	camera.current = true
	camera.set_target(player)
	camera.position = player.position + Vector3(0,10.5,14)
	camera.look_at(player.position + Vector3(0,0.9,0))
	presenter = Presenter.new()
	add_child(presenter)
	presenter.dialogue_closed.connect(_dialogue_closed)

	jonathan = Companion.new()
	jonathan.name = "Jonathan"
	jonathan.actor = player
	jonathan.presenter = presenter
	jonathan.dialogue_resource = _dialogue(FIRST_ID,"Jonathan",[
		"Notre amitié peut se voir dans nos actes. Préparons ensemble de quoi accueillir ceux qui ont travaillé.",
		"Prends un panier à droite de la cour. Je porterai l’autre jusqu’à la table. Nous finirons ensemble."
	], "1 Samuel 18:1–4 — le récit décrit l’attachement et l’alliance de Jonathan avec David (paraphrase). L’activité de la cour est inventée.")
	jonathan.position = Vector3(-3,0,13)
	add_child(jonathan)
	supply = Pickup.new()
	supply.name = "DavidProvisions"
	supply.actor = player
	supply.position = Vector3(3.0,0,9)
	add_child(supply)
	supply.collected.connect(_pickup_collected)
	companion_supply = Delivery.make_bundle(self)
	companion_supply.position = SOURCE_POINT
	jonathan.arrived.connect(_companion_delivered)
	carried_bundle = Delivery.make_bundle(player.visual)
	carried_bundle.position = Vector3(-0.46,0.65,0.23)
	carried_bundle.scale = Vector3.ONE * 0.6
	carried_bundle.hide()
	delivery = Delivery.new()
	delivery.name = "SharingTable"
	delivery.actor = player
	delivery.position = Vector3(0.0,0,0.3)
	add_child(delivery)
	delivery.delivered.connect(_player_delivered)

	worker = Villager.instantiate()
	worker.name = "Serviteur"
	worker.actor = player
	worker.presenter = presenter
	worker.position = Vector3(3.6,0,-1.2)
	worker.dialogue_resource = _dialogue(WORKER_ID, "Le serviteur", [
		"Deux paniers ! Merci à tous les deux. Grâce à votre entraide, la table est prête.",
		"Votre amitié n’est pas seulement une parole : vous avez aussi pensé aux autres."
	], "Mise en scène pédagogique inventée ; l’amitié fidèle de Jonathan et David est relatée en 1 Samuel 18:1–4.")
	add_child(worker)
	_build_court()
	marker = ObjectiveMarker.new()
	add_child(marker)
	_build_hud()
	move_child(presenter, -1)
	_refresh()
	call_deferred("_check_access")

func _build_court() -> void:
	# Quiet gathering area within the existing, bounded court. Props do not
	# block either lane; only the table has its own solid collision.
	Geometry.box(self, Vector3(0,0.045,0.3), Vector3(5.2,0.025,3.8), Color("#829489"))
	for x in [-2.4, 2.4]:
		Geometry.box(self, Vector3(x,0.062,0.3), Vector3(0.10,0.02,3.8), Color("#ddd0b6"))
	for x in [-4.6,4.6]:
		Geometry.cylinder(self, Vector3(x,0.32,2.4), 0.32,0.40,0.64,Color("#a5826c"))
		Geometry.cylinder(self, Vector3(x,0.66,2.4), 0.39,0.32,0.1,Color("#d4c2a8"))
	for x in [-3.0, 3.0]:
		Geometry.box(self, Vector3(x,0.038,9.0), Vector3(1.7,0.026,1.7), Color("#b9aa8d"))

func _check_access() -> void:
	if get_tree().current_scene == self and not Progress.new(checkpoint_path,progress_path).unlocked(6):
		return_to_main_menu()
		return
	ChapterPresentation.install(self, player, 6)

func _dialogue(id: StringName, speaker: String, lines: Array[String], reference: String) -> Dialogue:
	var data := Dialogue.new()
	data.dialogue_id = id
	data.speaker_name = speaker
	data.lines = PackedStringArray(lines)
	for i in range(lines.size()):
		data.line_ids.append("line_%d" % i)
	data.biblical_reference = reference
	return data

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	layer.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	panel.offset_left = 12
	panel.offset_right = -12
	panel.offset_top = 8
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#18372de9")
	style.set_corner_radius_all(8)
	for side in [SIDE_TOP,SIDE_BOTTOM,SIDE_LEFT,SIDE_RIGHT]:
		style.set_content_margin(side, 10)
	panel.add_theme_stylebox_override("panel",style)
	objective = Label.new()
	objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective.add_theme_font_size_override("font_size", 18)
	objective.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(objective)
	var inventory_hud := InventoryHUD.new()
	inventory_hud.configure(inventory, Inventory.PROVISIONS)
	layer.add_child(inventory_hud)
	panel.resized.connect(func(): inventory_hud.position.y = maxf(62.0, panel.position.y + panel.size.y + 6.0))
	if Mobile.enabled():
		var touch_layer := CanvasLayer.new()
		touch_layer.layer = 2
		add_child(touch_layer)
		touch = Mobile.new()
		touch.camera = camera
		touch_layer.add_child(touch)
	pause_menu = Pause.new()
	pause_menu.chapter = self
	add_child(pause_menu)

func _dialogue_closed(id: StringName, completed: bool) -> void:
	if not completed or complete:
		return
	if step == 0 and id == FIRST_ID:
		_advance()
	elif step == 3 and companion_arrived and id == WORKER_ID:
		# Preserve the resource identity bound to Jonathan's rig driver.
		var data := jonathan.dialogue_resource
		data.dialogue_id = FINAL_ID
		data.lines = PackedStringArray([
			"Merci, David. Aujourd’hui, nous avons servi ensemble. Une amitié fidèle cherche le bien de l’autre.",
			"Souviens-toi : la loyauté se voit aussi dans les moments difficiles, pas seulement quand tout va bien."
		])
		data.line_ids = PackedStringArray(["line_0", "line_1"])
		data.biblical_reference = "1 Samuel 18:1–4 ; 20:42 — le texte évoque l’alliance et la fidélité entre Jonathan et David (paraphrase). Dialogue inventé."
		_advance()
	elif step == 4 and id == FINAL_ID:
		_advance()

func _pickup_collected() -> void:
	if step != 1 or complete:
		return
	inventory.add_item(Inventory.PROVISIONS)
	carried_bundle.show()
	jonathan.start_delivery(SOURCE_POINT, DROP_POINT, companion_supply)
	_advance()

func _player_delivered() -> void:
	if step != 2 or complete or not inventory.has_item(Inventory.PROVISIONS):
		return
	inventory.remove_item(Inventory.PROVISIONS)
	carried_bundle.hide()
	_advance()

func _companion_delivered() -> void:
	if companion_arrived or complete:
		return
	companion_arrived = true
	delivery.show_companion_bundle()
	_refresh()

func _advance() -> void:
	step += 1
	complete = step == OBJECTIVES.size()
	_refresh()
	if complete and get_tree().current_scene == self:
		if Progress.new(checkpoint_path,progress_path).mark_six_complete():
			_show_transition.call_deferred()
		else:
			objective.text = "Mission accomplie · sauvegarde impossible, réessaie ce chapitre."

func _refresh() -> void:
	jonathan.interaction_enabled = not complete and step in [0,4]
	supply.enabled = not complete and step == 1
	delivery.enabled = not complete and step == 2 and inventory.has_item(Inventory.PROVISIONS)
	worker.interaction_enabled = not complete and step == 3 and companion_arrived
	marker.visible = not complete
	if complete:
		objective.text = "Chapitre 7 débloqué ! · Grandir dans la fidélité · Pause → Menu principal"
		return
	match step:
		0,4: marker.global_position = jonathan.global_position
		1: marker.global_position = supply.global_position
		2: marker.global_position = delivery.global_position
		3: marker.global_position = worker.global_position if companion_arrived else delivery.global_position
	var objective_text: String = OBJECTIVES[step]
	if step == 3 and not companion_arrived:
		objective_text = "Attends Jonathan : il apporte le deuxième panier"
	var count := int(delivery.deposited) + int(companion_arrived)
	objective.text = "Chapitre 6 · %d/%d — %s%s" % [step + 1,OBJECTIVES.size(),objective_text, " · %d/2 paniers" % count if step in [2,3] else ""]

func _physics_process(delta: float) -> void:
	camera.update_follow(delta)
	player.view_yaw = camera.yaw
	if is_instance_valid(touch):
		var target: Node3D = player.interaction.nearest_target(player)
		var caption := "Prendre" if target == supply else ("Déposer" if target == delivery else "Parler")
		touch.set_talk_available(is_instance_valid(target), caption)

func restart_chapter() -> bool:
	if get_tree().current_scene != self: return false
	get_tree().paused = false
	return get_tree().reload_current_scene() == OK

func return_to_main_menu() -> bool:
	if get_tree().current_scene != self: return false
	get_tree().paused = false
	return get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn") == OK

func _show_transition() -> void:
	Transition.present(self, 6, NEXT_SCENE, true)
