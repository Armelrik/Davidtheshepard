extends Node3D
## 1 Samuel 24, pedagogical adaptation: no combat, no faith score.
const ChapterPresentation := preload("res://scripts/core/chapter_presentation.gd")
const Transition := preload("res://scripts/ui/chapter_transition.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Player := preload("res://scenes/player/player.tscn")
const CameraController := preload("res://scripts/player/camera_controller.gd")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Dialogue := preload("res://resources/dialogues/dialogue_data.gd")
const Villager := preload("res://scenes/npc/villager.tscn")
const Choice := preload("res://scripts/world/mercy_choice_target.gd")
const ObjectiveMarker := preload("res://scripts/world/objective_marker.gd")
const Mobile := preload("res://scripts/ui/mobile_controls.gd")
const Pause := preload("res://scripts/ui/pause_menu.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const REFUGE := Vector3(0,0,-6)
const REFUGE_RADIUS := 2.4
const REFLECTION_ID := &"mercy_reflect"
@export var checkpoint_path := Progress.Save.DEFAULT_PATH
@export var progress_path := Progress.DEFAULT_PATH
var step := 0
var complete := false
var player: CharacterBody3D
var camera: Camera3D
var presenter: Presenter
var guide: Node3D
var companion: Node3D
var king: Node3D
var mercy_choice: Choice
var anger_choice: Choice
var marker: Node3D
var objective: Label
var touch: Control
var pause_menu: CanvasLayer
var reflection: Dialogue
var revisiting := false

func _ready() -> void:
	Controls.install()
	player = Player.instantiate()
	player.position = Vector3(0,0.1,19)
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
	guide = _npc(&"mercy_guide", "Un compagnon", Vector3(0,0,14), [
		"Du temps a passé depuis ton amitié avec Jonathan. La jalousie de Saül t’a obligé à fuir.",
		"Dans cette adaptation, rejoins le refuge par le sentier de pierre. Tu pourras y réfléchir à une décision importante."
	], "1 Samuel 18:8–9 ; 23:14 ; 24:1–4 — jalousie, fuite et refuge (paraphrases). La progression résume plusieurs épisodes.")
	companion = _npc(&"mercy_companion", "Un compagnon du refuge", Vector3(0,0,-11), [
		"Saül nous poursuit. Dans le récit, des compagnons de David pensent que le moment est venu de répondre au mal.",
		"Mais David refuse de faire du mal à Saül. La fidélité à Dieu peut se manifester par la retenue. Approche l’une des deux pierres de réflexion."
	], "1 Samuel 24:5–8 — le récit montre le refus de David de faire du mal (paraphrase). Les deux pierres sont inventées pour le jeu.")
	king = _npc(&"mercy_saul", "Saül", Vector3(12,0,-6), [
		"Tu as refusé de me rendre le mal que je t’ai fait. Je reconnais que ton attitude est plus juste que la mienne.",
		"[Réflexion] David ne cherche pas à se venger. La bonté de Dieu nous invite à agir avec miséricorde, sans effacer le mal subi."
	], "1 Samuel 24:17–22 — Saül reconnaît la justice de David ; la poursuite ne se termine pas définitivement ici (paraphrase).")
	mercy_choice = _choice(true,Vector3(-3.5,0,-8))
	anger_choice = _choice(false,Vector3(3.5,0,-8))
	reflection = _dialogue(REFLECTION_ID,"Un instant de réflexion",[
		"Quand on nous fait du mal, la rancœur peut apparaître. Ce sentiment ne décide pas à notre place.",
		"David refuse la vengeance dans le récit. Prends ton temps et essaie de choisir la miséricorde. Il n’y a ni perte de points ni sanction."
	], "1 Samuel 24:12–16 — David refuse la vengeance (paraphrase et réflexion pédagogique).")
	marker = ObjectiveMarker.new()
	add_child(marker)
	_build_hud()
	move_child(presenter,-1)
	_refresh()
	call_deferred("_check_access")

func _check_access() -> void:
	if get_tree().current_scene == self and not Progress.new(checkpoint_path,progress_path).unlocked(7):
		return_to_main_menu()
		return
	ChapterPresentation.install(self,player,7)

func _dialogue(id: StringName, speaker: String, lines: Array[String], reference: String) -> Dialogue:
	var data := Dialogue.new()
	data.dialogue_id = id
	data.speaker_name = speaker
	data.lines = PackedStringArray(lines)
	for i in range(lines.size()):
		data.line_ids.append("line_%d" % i)
	data.biblical_reference = reference
	return data

func _npc(id: StringName, speaker: String, pos: Vector3, lines: Array[String], reference: String) -> Node3D:
	var npc := Villager.instantiate()
	npc.dialogue_resource = _dialogue(id,speaker,lines,reference)
	npc.presenter = presenter
	npc.actor = player
	npc.position = pos
	add_child(npc)
	return npc

func _choice(merciful: bool, pos: Vector3) -> Choice:
	var token := Choice.new()
	token.actor = player
	token.merciful = merciful
	token.position = pos
	add_child(token)
	token.selected.connect(_choice_selected)
	return token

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

func _dialogue_closed(id: StringName, completed: bool) -> void:
	if complete or not completed: return
	if step == 0 and id == &"mercy_guide":
		step = 1
	elif step == 2 and id == &"mercy_companion":
		step = 3
	elif step == 4 and id == &"mercy_saul":
		step = 5
		complete = true
		_refresh()
		_finish()
		return
	_refresh()

func _choice_selected(merciful: bool) -> void:
	if step != 3 or complete or get_tree().paused: return
	if merciful:
		step = 4
		_refresh()
	else:
		revisiting = true
		_refresh()
		presenter.open_dialogue(reflection)

func _refresh() -> void:
	guide.interaction_enabled = step == 0
	companion.interaction_enabled = step == 2
	king.interaction_enabled = step == 4
	mercy_choice.enabled = step == 3
	anger_choice.enabled = step == 3
	marker.visible = not complete
	match step:
		0:
			marker.global_position = guide.global_position
			objective.text = "Chapitre 7 · Écoute ton compagnon"
		1:
			marker.global_position = REFUGE
			objective.text = "Chapitre 7 · Suis le sentier jusqu’au refuge"
		2:
			marker.global_position = companion.global_position
			objective.text = "Chapitre 7 · Écoute le conseil au refuge"
		3:
			marker.global_position = Vector3(0,0,-8)
			objective.text = "Chapitre 7 · %s" % ("Prends ton temps et choisis à nouveau" if revisiting else "Approche une pierre de réflexion pour faire ton choix")
		4:
			marker.global_position = king.global_position
			objective.text = "Chapitre 7 · Sors du refuge et rencontre Saül dans la clairière"
		5:
			objective.text = "Chapitre terminé · La miséricorde · 1 Samuel 24"

func _finish() -> void:
	if get_tree().current_scene != self: return
	if Progress.new(checkpoint_path, progress_path).mark_seven_complete():
		_show_final_transition.call_deferred()
	else:
		objective.text = "Chapitre terminé · Sauvegarde impossible, réessaie."

func _show_final_transition() -> void:
	Transition.present(self,7,"res://scenes/world/chapter_eight.tscn",true)

func _physics_process(delta: float) -> void:
	camera.update_follow(delta)
	player.view_yaw = camera.yaw
	if step == 1 and player.global_position.distance_to(REFUGE) <= REFUGE_RADIUS:
		step = 2
		_refresh()
	if is_instance_valid(touch):
		var target: Node3D = player.interaction.nearest_target(player)
		touch.set_talk_available(is_instance_valid(target), "Choisir" if target in [mercy_choice,anger_choice] else "Parler")

func restart_chapter() -> bool:
	if get_tree().current_scene != self: return false
	get_tree().paused = false
	return get_tree().reload_current_scene() == OK

func return_to_main_menu() -> bool:
	if get_tree().current_scene != self: return false
	get_tree().paused = false
	return get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn") == OK
