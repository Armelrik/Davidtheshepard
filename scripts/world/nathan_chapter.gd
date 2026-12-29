extends Node3D
## 2 Samuel 11–12:1–13. Listening, examining a parable and acknowledging wrongdoing.
## The wrongdoing is narrated soberly, never enacted by the player.
const ChapterPresentation := preload("res://scripts/core/chapter_presentation.gd")
const Transition := preload("res://scripts/ui/chapter_transition.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Player := preload("res://scenes/player/player.tscn")
const CameraController := preload("res://scripts/player/camera_controller.gd")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Dialogue := preload("res://resources/dialogues/dialogue_data.gd")
const Villager := preload("res://scenes/npc/villager.tscn")
const StoryTarget := preload("res://scripts/world/nathan_story_target.gd")
const ObjectiveMarker := preload("res://scripts/world/objective_marker.gd")
const Mobile := preload("res://scripts/ui/mobile_controls.gd")
const Pause := preload("res://scripts/ui/pause_menu.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const NEXT_SCENE := "res://scenes/world/chapter_eleven.tscn"
const FIRST_ID := &"nathan_visit"
const PANEL_IDS := [&"nathan_many",&"nathan_one",&"nathan_taken"]
const CONFRONT_ID := &"nathan_confront"
const REFLECTION_ID := &"nathan_reflect"
const FINAL_ID := &"nathan_acknowledge"
enum Stage { LISTEN, EXAMINE, CONFRONT, CHOOSE, CONCLUDE, COMPLETE }

@export var checkpoint_path := Progress.Save.DEFAULT_PATH
@export var progress_path := Progress.DEFAULT_PATH
var step := Stage.LISTEN
var complete := false
var player: CharacterBody3D
var camera: Camera3D
var presenter: Presenter
var nathan: Node3D
var panels: Array[StoryTarget] = []
var panel_dialogues: Array[Dialogue] = []
var recognize_choice: StoryTarget
var avoid_choice: StoryTarget
var reflection: Dialogue
var confront: Dialogue
var conclusion: Dialogue
var marker: Node3D
var objective: Label
var touch: Control
var pause_menu: CanvasLayer
var revisiting := false
var save_failed := false

func _ready() -> void:
	Controls.install()
	player = Player.instantiate()
	player.life_stage = 1
	player.position = Vector3(0,0.1,17)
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
	nathan = Villager.instantiate()
	nathan.name = "Nathan"
	nathan.position = Vector3(0,0,9)
	nathan.actor = player
	nathan.presenter = presenter
	nathan.dialogue_resource = _dialogue(FIRST_ID,"Nathan",[
		"Dans le récit, David a gravement abusé de son pouvoir : il a fait du tort à Bath-Shéba, et a organisé la mort de son mari Urie, qui est mort au combat.",
		"Dieu envoie le prophète Nathan pour reprendre David. Nathan lui raconte l’histoire de deux hommes et d’une petite brebis.",
		"[Activité imaginée] Examine les trois tableaux de la parabole, puis reviens écouter Nathan."
	],"2 Samuel 11 ; 12:1–4 (paraphrases). La cour et les tableaux sont imaginés ; les faits graves ne sont pas rejoués.")
	add_child(nathan)
	var captions := ["Le troupeau abondant","La brebis aimée","La brebis prise"]
	var kinds := [&"many",&"one",&"taken"]
	var positions := [Vector3(-7,0,0),Vector3(0,0,-6),Vector3(7,0,0)]
	var lines: Array = [
		["Un homme riche possédait beaucoup de brebis et de bœufs. Il avait de quoi recevoir un invité."],
		["Un homme pauvre avait une seule petite brebis, qu’il nourrissait et aimait comme un membre de sa famille."],
		["Le riche refusa de prendre une bête de son propre troupeau pour son visiteur. Il prit la brebis du pauvre. La parabole montre une profonde injustice."]
	]
	for i in range(3):
		panels.append(_target(kinds[i],captions[i],positions[i]))
		var panel_lines: Array[String] = []
		panel_lines.assign(lines[i])
		panel_dialogues.append(_dialogue(PANEL_IDS[i],"Tableau de la parabole",panel_lines,"2 Samuel 12:1–4 — paraphrase ; représentation pédagogique du récit de Nathan."))
	confront = _dialogue(CONFRONT_ID,"Nathan",[
		"Dans le récit, David est indigné par l’injustice commise par l’homme riche. Nathan lui fait alors comprendre qu’il parle de David lui-même.",
		"David est responsable de ses choix et des torts qu’il a causés. Le pouvoir ne donne pas le droit de faire du mal aux autres.",
		"[Réflexion] Approche une pierre : reconnaître sa faute ou chercher à l’excuser."
	],"2 Samuel 12:5–9 (paraphrase) ; les deux pierres représentent un choix pédagogique, non un dialogue biblique.")
	reflection = _dialogue(REFLECTION_ID,"Un instant de réflexion",[
		"Il peut être difficile d’admettre qu’on a mal agi. Mais chercher à excuser le mal ne rend pas justice aux personnes blessées.",
		"Prends ton temps. Dans le récit, David reconnaît sa faute devant Dieu. Tu peux reprendre le choix sans sanction."
	],"2 Samuel 12:13 — David reconnaît son péché (paraphrase et réflexion pédagogique).")
	conclusion = _dialogue(FINAL_ID,"Nathan",[
		"Dans le récit, David reconnaît avoir péché contre le Seigneur.",
		"Nathan lui annonce que Dieu lui pardonne. Ce pardon n’efface ni la gravité du mal ni ses conséquences.",
		"[Réflexion] Dieu est juste et miséricordieux. Reconnaître la vérité est une première étape ; sa grâce ne s’achète pas."
	],"2 Samuel 12:13 — aveu de David et pardon annoncé (paraphrase). La suite du récit comporte aussi des conséquences.")
	recognize_choice = _target(&"recognize","Reconnaître sa faute",Vector3(-4,0,-12))
	avoid_choice = _target(&"avoid","Chercher des excuses",Vector3(4,0,-12))
	marker = ObjectiveMarker.new()
	add_child(marker)
	_build_hud()
	move_child(presenter,-1)
	_refresh()
	call_deferred("_check_access")

func _check_access() -> void:
	if get_tree().current_scene == self and not Progress.new(checkpoint_path,progress_path).unlocked(10):
		return_to_main_menu()
		return
	ChapterPresentation.install(self,player,10)

func _dialogue(id: StringName, speaker: String, lines: Array[String], reference: String) -> Dialogue:
	var data := Dialogue.new()
	data.dialogue_id = id
	data.speaker_name = speaker
	data.lines = PackedStringArray(lines)
	for i in range(lines.size()):
		data.line_ids.append("line_%d" % i)
	data.biblical_reference = reference
	return data

func _set_nathan_dialogue(source: Dialogue) -> void:
	# Keep resource identity so the existing NPC expression driver stays bound.
	var data: Dialogue = nathan.dialogue_resource
	data.dialogue_id = source.dialogue_id
	data.lines = source.lines.duplicate()
	data.line_ids = source.line_ids.duplicate()
	data.biblical_reference = source.biblical_reference

func _target(kind: StringName, caption: String, pos: Vector3) -> StoryTarget:
	var token := StoryTarget.new()
	token.actor = player
	token.kind = kind
	token.caption = caption
	token.position = pos
	add_child(token)
	token.requested.connect(_target_requested)
	return token

func _target_requested(token: Node3D) -> void:
	if complete or get_tree().paused or not token.can_interact(player):
		return
	if step == Stage.EXAMINE:
		var index := panels.find(token)
		if index >= 0:
			presenter.open_dialogue(panel_dialogues[index])
	elif step == Stage.CHOOSE:
		if token == recognize_choice:
			step = Stage.CONCLUDE
			_set_nathan_dialogue(conclusion)
			_refresh()
		elif token == avoid_choice:
			revisiting = true
			_refresh()
			presenter.open_dialogue(reflection)

func _dialogue_closed(id: StringName, completed: bool) -> void:
	if complete or not completed:
		return
	if step == Stage.LISTEN and id == FIRST_ID:
		step = Stage.EXAMINE
	elif step == Stage.EXAMINE and id in PANEL_IDS:
		panels[PANEL_IDS.find(id)].seen = true
		if _all_read():
			step = Stage.CONFRONT
			_set_nathan_dialogue(confront)
	elif step == Stage.CONFRONT and id == CONFRONT_ID:
		step = Stage.CHOOSE
	elif step == Stage.CONCLUDE and id == FINAL_ID:
		if get_tree().current_scene == self and not Progress.new(checkpoint_path,progress_path).mark_ten_complete():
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

func _all_read() -> bool:
	for panel in panels:
		if not panel.seen: return false
	return true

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
	panel.resized.connect(func():
		objective.add_theme_font_size_override("font_size",15 if panel.size.x < 600 else 18)
	)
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
	nathan.interaction_enabled = step in [Stage.LISTEN,Stage.CONFRONT,Stage.CONCLUDE]
	for panel in panels:
		panel.enabled = step == Stage.EXAMINE and not panel.seen
	recognize_choice.enabled = step == Stage.CHOOSE
	avoid_choice.enabled = step == Stage.CHOOSE
	marker.visible = not complete
	match step:
		Stage.LISTEN:
			marker.global_position = nathan.global_position
			objective.text = "Chapitre 10 · Rencontre Nathan"
		Stage.EXAMINE:
			var count := 0
			for panel in panels:
				if panel.seen: count += 1
			for panel in panels:
				if not panel.seen:
					marker.global_position = panel.global_position
					break
			objective.text = "Chapitre 10 · Tableaux de la parabole : %d / 3" % count
		Stage.CONFRONT:
			marker.global_position = nathan.global_position
			objective.text = "Chapitre 10 · Reviens écouter Nathan"
		Stage.CHOOSE:
			marker.global_position = Vector3(0,0,-12)
			objective.text = "Chapitre 10 · Prends ton temps et choisis à nouveau" if revisiting else "Chapitre 10 · Approche une pierre de réflexion"
		Stage.CONCLUDE:
			marker.global_position = nathan.global_position
			objective.text = "Sauvegarde impossible · Reprends le dialogue" if save_failed else "Chapitre 10 · Reviens auprès de Nathan"
		Stage.COMPLETE:
			objective.text = "Chapitre terminé · Reconnaître la vérité · 2 Samuel 12"

func _show_final_transition() -> void:
	Transition.present(self,10,NEXT_SCENE,true)

func _physics_process(delta: float) -> void:
	camera.update_follow(delta)
	player.view_yaw = camera.yaw
	if is_instance_valid(touch):
		var target: Node3D = player.interaction.nearest_target(player)
		var caption := "Parler"
		if target in panels: caption = "Examiner"
		elif target in [recognize_choice,avoid_choice]: caption = "Choisir"
		touch.set_talk_available(is_instance_valid(target),caption)

func restart_chapter() -> bool:
	if get_tree().current_scene != self: return false
	get_tree().paused = false
	return get_tree().reload_current_scene() == OK

func return_to_main_menu() -> bool:
	if get_tree().current_scene != self: return false
	get_tree().paused = false
	return get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn") == OK
