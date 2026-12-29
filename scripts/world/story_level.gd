extends Node3D
## Short authored chapters using the same controller, map and interaction router.
const ChapterPresentation := preload("res://scripts/core/chapter_presentation.gd")
const Transition := preload("res://scripts/ui/chapter_transition.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Player := preload("res://scenes/player/player.tscn")
const CameraController := preload("res://scripts/player/camera_controller.gd")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Dialogue := preload("res://resources/dialogues/dialogue_data.gd")
const Villager := preload("res://scenes/npc/villager.tscn")
const Pickup := preload("res://scripts/world/story_pickup.gd")
const Geometry := preload("res://scripts/world/geometry.gd")
const ObjectiveMarker := preload("res://scripts/world/objective_marker.gd")
const Mobile := preload("res://scripts/ui/mobile_controls.gd")
const Pause := preload("res://scripts/ui/pause_menu.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const MissionInventory := preload("res://scripts/core/mission_inventory.gd")
const InventoryHUD := preload("res://scripts/ui/inventory_hud.gd")
@export_range(2, 3) var level := 2
@export var checkpoint_path := Progress.Save.DEFAULT_PATH
@export var progress_path := Progress.DEFAULT_PATH
var step := 0
var complete := false
var carrying := false
var inventory := MissionInventory.new()
var inventory_hud: PanelContainer
var player: CharacterBody3D
var camera: Camera3D
var presenter: Presenter
var targets: Array[Node3D] = []
var marker: Node3D
var bag: Node3D
var objective: Label
var touch: Control
var pickup: Node3D
var pause_menu: CanvasLayer
var objectives: Array[String] = []

func _ready() -> void:
	Controls.install()
	player = Player.instantiate()
	player.position = Vector3(15, 0.1, 21)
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
	if level == 2:
		objectives = ["Parle à Isaï", "Va retrouver tes frères", "Rencontre Samuel"]
		_npc("jesse_call", "Isaï", Vector3(17,0,23), ["David, viens retrouver tes frères.", "Quelqu’un est venu à notre maison. Va avec simplicité, comme tu es."], "1 Samuel 16:11 — David est appelé depuis le troupeau (paraphrase).")
		_npc("brother_call", "Un frère", Vector3(21,0,19), ["Samuel t’attend. Tu viens des champs, où tu as servi sans être remarqué."], "1 Samuel 16:11–13 — rencontre de David avec Samuel (dialogue imaginé).")
		_npc("samuel_call", "Samuel", Vector3(28,0,25), ["Le récit rapporte que Samuel oint David devant ses frères.", "[Réflexion] Accueillir une responsabilité avec humilité, sans chercher les honneurs."], "1 Samuel 16:7,12–13 — Dieu regarde au cœur, au-delà des apparences (paraphrase).")
	else:
		objectives = ["Reçois la mission d’Isaï", "Ramasse les provisions", "Apporte-les à ton frère"]
		_npc("jesse_food", "Isaï", Vector3(17,0,23), ["David, porte ces provisions à tes frères. Ils ont besoin de nourriture.", "Prends le panier et retrouve ton frère. Sers avec un cœur généreux."], "1 Samuel 17:17–18 — Isaï confie des provisions à David (paraphrase).")
		pickup = Pickup.new()
		pickup.actor = player
		pickup.position = Vector3(21,0,19)
		add_child(pickup)
		targets.append(pickup)
		pickup.collected.connect(_pickup_collected)
		_npc("brother_food", "Un frère", Vector3(28,0,25), ["Merci pour ces provisions, David. Tu as pris soin de nous.", "Tu peux reprendre ton chemin. Un service discret compte aussi."], "1 Samuel 17:17–18 ; Marc 10:45 — Jésus enseigne le service (paraphrases, hors récit).")
		bag = Node3D.new()
		player.add_child(bag)
		Geometry.box(bag, Vector3(0.43,0.9,0.26), Vector3(0.38,0.45,0.28), Color("#a57542"))
		bag.hide()
	marker = ObjectiveMarker.new()
	add_child(marker)
	_build_hud()
	move_child(presenter, -1)
	_refresh()
	# Direct scene launches cannot bypass chapter unlocks in the shipped game.
	call_deferred("_check_access")

func _check_access() -> void:
	if get_tree().current_scene == self and not Progress.new(checkpoint_path,progress_path).unlocked(level):
		return_to_main_menu()
		return
	ChapterPresentation.install(self, player, level)

func _npc(id: String, speaker: String, pos: Vector3, lines: Array[String], reference: String) -> void:
	var data := Dialogue.new()
	data.dialogue_id = StringName(id)
	data.speaker_name = speaker
	data.lines = PackedStringArray(lines)
	for i in range(lines.size()):
		data.line_ids.append("line_%d" % i)
	data.biblical_reference = reference
	var npc := Villager.instantiate()
	npc.dialogue_resource = data
	npc.presenter = presenter
	npc.actor = player
	npc.position = pos
	add_child(npc)
	targets.append(npc)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	layer.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	panel.offset_left = 12
	panel.offset_right = -12
	panel.offset_top = 8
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
	panel.add_child(objective)
	if level == 3:
		inventory_hud = InventoryHUD.new()
		inventory_hud.configure(inventory, MissionInventory.PROVISIONS)
		layer.add_child(inventory_hud)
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
	if not completed or complete or step >= targets.size() or targets[step] == pickup:
		return
	if targets[step].dialogue_resource.dialogue_id != id:
		return
	if level == 3 and step == 2:
		if not carrying or not inventory.remove_item(MissionInventory.PROVISIONS): return
		carrying = false
		bag.hide()
	_advance()

func _pickup_collected() -> void:
	if level != 3 or step != 1 or complete: return
	if not inventory.add_item(MissionInventory.PROVISIONS): return
	carrying = true
	bag.show()
	_advance()

func _advance() -> void:
	step += 1
	complete = step == targets.size()
	_refresh()

func _refresh() -> void:
	for i in range(targets.size()):
		if targets[i] == pickup:
			pickup.enabled = not complete and i == step
		else:
			targets[i].interaction_enabled = not complete and i == step
	marker.visible = not complete
	if not complete:
		marker.global_position = targets[step].global_position
		objective.text = "Chapitre %d · %d/%d — %s" % [level,step + 1,targets.size(),objectives[step]]
	else:
		var message := "Mission accomplie ! · Pause → Menu principal"
		if get_tree().current_scene == self:
			var progress := Progress.new(checkpoint_path, progress_path)
			var saved := progress.mark_two_complete() if level == 2 else progress.mark_three_complete()
			if saved:
				message = "Chapitre %d débloqué ! · Pause → Menu principal" % (level + 1)
				var next_path := "res://scenes/world/chapter_three.tscn" if level == 2 else "res://scenes/world/chapter_four.tscn"
				_show_transition.call_deferred(level, next_path, true)
			else:
				message = "Sauvegarde impossible · réessaie ce chapitre."
		objective.text = message

func _physics_process(delta: float) -> void:
	camera.update_follow(delta)
	player.view_yaw = camera.yaw
	if is_instance_valid(touch):
		var target: Node3D = player.interaction.nearest_target(player)
		touch.set_talk_available(is_instance_valid(target), "Prendre" if target != null and target == pickup else "Parler")

func restart_chapter() -> bool:
	if get_tree().current_scene != self: return false
	get_tree().paused = false
	return get_tree().reload_current_scene() == OK

func return_to_main_menu() -> bool:
	if get_tree().current_scene != self: return false
	get_tree().paused = false
	return get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn") == OK

func _show_transition(chapter_number: int, next_scene_path: String, can_continue: bool) -> void:
	Transition.present(self, chapter_number, next_scene_path, can_continue)
