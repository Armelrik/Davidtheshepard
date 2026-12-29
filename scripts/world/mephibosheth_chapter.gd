extends Node3D
## 2 Samuel 9. A welcome quest, not a reconstruction or a measure of spirituality.
const ChapterPresentation := preload("res://scripts/core/chapter_presentation.gd")
const Transition := preload("res://scripts/ui/chapter_transition.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Player := preload("res://scenes/player/player.tscn")
const CameraController := preload("res://scripts/player/camera_controller.gd")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Dialogue := preload("res://resources/dialogues/dialogue_data.gd")
const Guest := preload("res://scripts/world/hospitality_guest.gd")
const Target := preload("res://scripts/world/hospitality_target.gd")
const Court := preload("res://scripts/world/hospitality_court_map.gd")
const ObjectiveMarker := preload("res://scripts/world/objective_marker.gd")
const Mobile := preload("res://scripts/ui/mobile_controls.gd")
const Pause := preload("res://scripts/ui/pause_menu.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
enum Stage { MEET, CLEAR_PATH, COLLECT, SET_TABLE, WELCOME, COMPLETE }
@export var checkpoint_path := Progress.Save.DEFAULT_PATH
@export var progress_path := Progress.DEFAULT_PATH
var step := Stage.MEET
var complete := false
var food := false
var water := false
var player: CharacterBody3D
var camera: Camera3D
var presenter: Presenter
var guest: Guest
var path_target: Target
var food_target: Target
var water_target: Target
var table_target: Target
var final_dialogue: Dialogue
var marker: Node3D
var objective: Label
var touch: Control
var pause_menu: CanvasLayer
var court: Court
var save_failed := false

func _ready() -> void:
	Controls.install()
	court = $HospitalityCourt
	player = Player.instantiate()
	player.life_stage = 1
	player.position = Vector3(0,0.1,15)
	add_child(player)
	camera = CameraController.new()
	add_child(camera)
	camera.current = true
	camera.set_target(player)
	camera.position = player.position + Vector3(0,10.5,14)
	camera.look_at(player.position + Vector3.UP)
	presenter = Presenter.new()
	add_child(presenter)
	presenter.dialogue_closed.connect(_dialogue_closed)
	guest = Guest.new()
	guest.actor = player
	guest.presenter = presenter
	guest.position = Vector3(-2.85,0,-10)
	guest.rotation.y = PI/2.0
	guest.dialogue_resource = _dialogue(&"meph_meet","Mephibosheth",[
		"Je suis Mephibosheth, le fils de Jonathan. Tu m’as fait venir.",
		"Dans le récit, David tient à témoigner de la bonté à la famille de son ami Jonathan.",
		"[Mission imaginée] Prépare une allée libre et un repas à partager, afin que chacun puisse être accueilli."
	],"2 Samuel 9:1–7 — David fait venir Mephibosheth et le rassure (paraphrase).")
	add_child(guest)
	final_dialogue = _dialogue(&"meph_welcome","Mephibosheth",[
		"Merci de cet accueil. Tu n’as pas oublié ton amitié avec mon père.",
		"[Récit] David rend à Mephibosheth les terres de Saül et l’invite à manger toujours à sa table.",
		"[Réflexion] Dieu est fidèle et bon. David illustre ici une bonté qui restaure les droits et accorde une place, sans attendre de récompense."
	],"2 Samuel 9:7–13 — les terres rendues et la place à table (paraphrase). Le repas préparé est une fiction.")
	path_target = _target(&"path","Dégager l’allée",Vector3(0,0,-2))
	food_target = _target(&"food","Prendre le pain",Vector3(-10,0,1))
	water_target = _target(&"water","Prendre l’eau",Vector3(10,0,1))
	table_target = _target(&"table","Servir le repas",Vector3(0,0,-8.4))
	marker = ObjectiveMarker.new()
	add_child(marker)
	_build_hud()
	move_child(presenter,-1)
	_refresh()
	call_deferred("_check_access")

func _check_access() -> void:
	if get_tree().current_scene == self and not Progress.new(checkpoint_path,progress_path).unlocked(9):
		return_to_main_menu()
		return
	ChapterPresentation.install(self,player,9)

func _dialogue(id: StringName, speaker: String, lines: Array[String], reference: String) -> Dialogue:
	var data := Dialogue.new()
	data.dialogue_id = id
	data.speaker_name = speaker
	data.lines = PackedStringArray(lines)
	for i in range(lines.size()):
		data.line_ids.append("line_%d" % i)
	data.biblical_reference = reference
	return data

func _target(kind: StringName, caption: String, pos: Vector3) -> Target:
	var token := Target.new()
	token.actor = player
	token.kind = kind
	token.caption = caption
	token.position = pos
	add_child(token)
	token.used.connect(_target_used)
	return token

func _target_used(kind: StringName) -> void:
	if complete or get_tree().paused:
		return
	match kind:
		&"path":
			if step != Stage.CLEAR_PATH: return
			court.clear_path()
			step = Stage.COLLECT
		&"food":
			if step != Stage.COLLECT or food: return
			food = true
		&"water":
			if step != Stage.COLLECT or water: return
			water = true
		&"table":
			if step != Stage.SET_TABLE or not food or not water: return
			court.set_meal()
			step = Stage.WELCOME
			guest.dialogue_resource = final_dialogue
	if step == Stage.COLLECT and food and water:
		step = Stage.SET_TABLE
	_refresh()

func _dialogue_closed(id: StringName, completed: bool) -> void:
	if complete or not completed:
		return
	if step == Stage.MEET and id == &"meph_meet":
		step = Stage.CLEAR_PATH
	elif step == Stage.WELCOME and id == &"meph_welcome":
		if get_tree().current_scene == self and not Progress.new(checkpoint_path,progress_path).mark_nine_complete():
			save_failed = true
			_refresh()
			return
		complete = true
		step = Stage.COMPLETE
		_refresh()
		if get_tree().current_scene == self:
			_show_final_transition.call_deferred()
		return
	_refresh()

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
		style.set_content_margin(side,10)
	panel.add_theme_stylebox_override("panel",style)
	objective = Label.new()
	objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective.add_theme_font_size_override("font_size",18)
	objective.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(objective)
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

func _refresh() -> void:
	guest.interaction_enabled = step in [Stage.MEET,Stage.WELCOME]
	path_target.enabled = step == Stage.CLEAR_PATH
	food_target.enabled = step == Stage.COLLECT and not food
	water_target.enabled = step == Stage.COLLECT and not water
	table_target.enabled = step == Stage.SET_TABLE
	marker.visible = not complete
	match step:
		Stage.MEET:
			marker.global_position = guest.global_position
			objective.text = "Chapitre 9 · Rencontre Mephibosheth dans la cour"
		Stage.CLEAR_PATH:
			marker.global_position = path_target.global_position
			objective.text = "Chapitre 9 · Déplace les caisses pour libérer l’allée"
		Stage.COLLECT:
			marker.global_position = water_target.global_position if food else food_target.global_position
			objective.text = "Chapitre 9 · Pain : %s · Eau : %s · Prends ce qui manque" % ["pris" if food else "à prendre","prise" if water else "à prendre"]
		Stage.SET_TABLE:
			marker.global_position = table_target.global_position
			objective.text = "Chapitre 9 · Apporte le pain et l’eau à la table"
		Stage.WELCOME:
			marker.global_position = guest.global_position
			objective.text = "Chapitre 9 · Accueille Mephibosheth" if not save_failed else "Sauvegarde impossible · Reprends le dialogue pour réessayer"
		Stage.COMPLETE:
			objective.text = "Chapitre terminé · La bonté et la fidélité · 2 Samuel 9"

func _show_final_transition() -> void:
	Transition.present(self,9,"res://scenes/world/chapter_ten.tscn",true)

func _physics_process(delta: float) -> void:
	camera.update_follow(delta)
	player.view_yaw = camera.yaw
	if is_instance_valid(touch):
		var target: Node3D = player.interaction.nearest_target(player)
		var caption := "Parler"
		if target == path_target: caption = "Dégager"
		elif target == food_target or target == water_target: caption = "Prendre"
		elif target == table_target: caption = "Servir"
		touch.set_talk_available(is_instance_valid(target),caption)

func restart_chapter() -> bool:
	if get_tree().current_scene != self: return false
	get_tree().paused = false
	return get_tree().reload_current_scene() == OK

func return_to_main_menu() -> bool:
	if get_tree().current_scene != self: return false
	get_tree().paused = false
	return get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn") == OK
