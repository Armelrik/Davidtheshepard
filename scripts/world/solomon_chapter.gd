extends Node3D
## 1 Chronicles 28–29 and 1 Kings 2:1–4. This yard is a pedagogical fiction.
## David prepares; Solomon will build. Material logistics do not measure faith.
const ChapterPresentation := preload("res://scripts/core/chapter_presentation.gd")
const Transition := preload("res://scripts/ui/chapter_transition.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Player := preload("res://scenes/player/player.tscn")
const CameraController := preload("res://scripts/player/camera_controller.gd")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Dialogue := preload("res://resources/dialogues/dialogue_data.gd")
const Villager := preload("res://scenes/npc/villager.tscn")
const Target := preload("res://scripts/world/solomon_material_target.gd")
const ObjectiveMarker := preload("res://scripts/world/objective_marker.gd")
const Mobile := preload("res://scripts/ui/mobile_controls.gd")
const Pause := preload("res://scripts/ui/pause_menu.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const MATERIALS := ["Pierre","Cèdre","Bronze"]
const FIRST_ID := &"solomon_meet"
const FINAL_ID := &"solomon_handover"
enum Stage { MEET, MATERIALS, TAKE_PLAN, HANDOVER, COMPLETE }
@export var checkpoint_path := Progress.Save.DEFAULT_PATH
@export var progress_path := Progress.DEFAULT_PATH
var step := Stage.MEET
var complete := false
var carry_kind := -1
var delivered: Array[bool] = [false,false,false]
var player: CharacterBody3D
var camera: Camera3D
var presenter: Presenter
var solomon: Node3D
var material_targets: Array[Target] = []
var depot: Target
var plan_target: Target
var delivered_visuals: Array[Node3D] = []
var carry_visuals: Array[Node3D] = []
var received_plan: Node3D
var marker: Node3D
var objective: Label
var bag_label: Label
var touch: Control
var pause_menu: CanvasLayer
var save_failed := false

func _ready() -> void:
	Controls.install()
	player = Player.instantiate()
	player.life_stage = 2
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
	solomon = Villager.instantiate()
	solomon.name = "Solomon"
	solomon.actor = player
	solomon.presenter = presenter
	solomon.position = Vector3(0,0,9)
	solomon.dialogue_resource = _dialogue(FIRST_ID,[
		"David est maintenant âgé. Son fils Salomon s’apprête à poursuivre une mission que David ne réalisera pas lui-même.",
		"[Récit] David prépare les ressources pour la maison de Dieu. C’est Salomon qui doit la construire.",
		"[Mission imaginée] Apporte un échantillon de pierre, de cèdre et de bronze près de la table des plans, un à la fois."
	],"1 Chroniques 22:2–5 ; 28:2–6,11–19 ; 29:2 — préparatifs et transmission (paraphrases). La cour et les échantillons sont inventés.")
	add_child(solomon)
	for i in range(3):
		var positions := [Vector3(-12,0,3),Vector3(12,0,3),Vector3(0,0,-12)]
		var station := _target(i,String(MATERIALS[i]),positions[i])
		material_targets.append(station)
		var sample := Target.make_sample(self,i)
		sample.position = Vector3(-1.45+i*1.45,0.44,-1.7)
		delivered_visuals.append(sample)
	depot = _target(Target.DEPOT,"Déposer ici",Vector3(0,0,-3))
	plan_target = _target(Target.PLAN,"Prendre le plan",Vector3(0,0,-3))
	for i in range(4):
		var sample := Target.make_sample(player.visual,i)
		sample.position = Vector3(-0.5,0.75,0.22)
		sample.scale = Vector3.ONE*0.55
		carry_visuals.append(sample)
	received_plan = Target.make_sample(solomon,Target.PLAN)
	received_plan.position = Vector3(0.47,0.85,0.16)
	received_plan.scale = Vector3.ONE*0.58
	received_plan.hide()
	marker = ObjectiveMarker.new()
	add_child(marker)
	_build_hud()
	move_child(presenter,-1)
	_refresh()
	call_deferred("_check_access")

func _check_access() -> void:
	if get_tree().current_scene == self and not Progress.new(checkpoint_path,progress_path).unlocked(12):
		return_to_main_menu()
		return
	ChapterPresentation.install(self,player,12)

func _dialogue(id: StringName, lines: Array[String], reference: String) -> Dialogue:
	var data := Dialogue.new()
	data.dialogue_id = id
	data.speaker_name = "Salomon"
	data.lines = PackedStringArray(lines)
	for i in range(lines.size()):
		data.line_ids.append("line_%d" % i)
	data.biblical_reference = reference
	return data

func _target(kind: int, caption: String, pos: Vector3) -> Target:
	var token := Target.new()
	token.actor = player
	token.kind = kind
	token.caption = caption
	token.position = pos
	add_child(token)
	token.requested.connect(_target_used)
	return token

func _target_used(token: Node3D) -> void:
	if complete or get_tree().paused or not is_instance_valid(token) or not token.can_interact(player):
		return
	if step == Stage.MATERIALS and carry_kind == -1 and token in material_targets:
		if delivered[token.kind]:
			return
		carry_kind = token.kind
	elif step == Stage.MATERIALS and token == depot and carry_kind >= 0 and carry_kind < 3 and not delivered[carry_kind]:
		delivered[carry_kind] = true
		carry_kind = -1
		if delivered.all(func(value: bool) -> bool: return value):
			step = Stage.TAKE_PLAN
	elif step == Stage.TAKE_PLAN and token == plan_target and carry_kind == -1:
		carry_kind = Target.PLAN
		step = Stage.HANDOVER
		_prepare_final()
	else:
		return
	_refresh()

func _prepare_final() -> void:
	# Keep resource identity for the original NPC expression driver.
	var data: Dialogue = solomon.dialogue_resource
	data.dialogue_id = FINAL_ID
	data.lines = PackedStringArray([
		"Merci pour ce que tu as préparé. À mon tour de prendre mes responsabilités ; le travail n’est pas terminé.",
		"[Récit] David remet les plans à Salomon et l’encourage à servir Dieu de tout son cœur avec courage et fidélité. Il lui confie une responsabilité nouvelle.",
		"[Réflexion] Transmettre, c’est laisser de la place à celui qui vient après nous. Ce que nous accomplissons ne nous rend pas parfaits et ne nous fait pas mériter l’amour de Dieu.",
		"[Réflexion chrétienne] Bien après David, Jésus révèle pleinement le cœur du Bon Berger. Laissons-nous guider par lui pour prendre soin des autres et les servir."
	])
	data.line_ids = PackedStringArray(["line_0","line_1","line_2","line_3"])
	data.biblical_reference = "1 Chroniques 28:9–11,19–20 ; 1 Rois 2:1–4 (paraphrases) ; Jean 10:11–18 (réflexion chrétienne hors du récit de David)."

func _dialogue_closed(id: StringName, completed: bool) -> void:
	if complete or not completed:
		return
	if step == Stage.MEET and id == FIRST_ID:
		step = Stage.MATERIALS
	elif step == Stage.HANDOVER and id == FINAL_ID:
		if get_tree().current_scene == self and not Progress.new(checkpoint_path,progress_path).mark_twelve_complete():
			save_failed = true
			_refresh()
			return
		carry_kind = -1
		received_plan.show()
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
	for side in [SIDE_TOP,SIDE_BOTTOM]:
		style.set_content_margin(side,5)
	for side in [SIDE_LEFT,SIDE_RIGHT]:
		style.set_content_margin(side,8)
	panel.add_theme_stylebox_override("panel",style)
	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation",1)
	panel.add_child(rows)
	objective = _label(rows,18)
	bag_label = _label(rows,15)
	panel.resized.connect(func():
		var compact := panel.size.x < 600
		objective.add_theme_font_size_override("font_size",15 if compact else 18)
		bag_label.add_theme_font_size_override("font_size",13 if compact else 15)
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

func _label(parent: Control, font_size: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _refresh() -> void:
	solomon.interaction_enabled = step in [Stage.MEET,Stage.HANDOVER]
	for i in range(3):
		var token := material_targets[i]
		token.enabled = step == Stage.MATERIALS and carry_kind == -1 and not delivered[i]
		token.sample.visible = not delivered[i] and carry_kind != i
		token.update_caption()
		delivered_visuals[i].visible = delivered[i]
	depot.enabled = step == Stage.MATERIALS and carry_kind >= 0 and carry_kind < 3
	depot.update_caption()
	plan_target.enabled = step == Stage.TAKE_PLAN
	plan_target.sample.visible = step < Stage.HANDOVER
	plan_target.update_caption()
	for i in range(4):
		carry_visuals[i].visible = carry_kind == i
	marker.visible = not complete
	bag_label.visible = step == Stage.MATERIALS
	bag_label.text = "Préparé : %d / 3 · Transport : %s" % [delivered.count(true),"vide" if carry_kind < 0 else MATERIALS[mini(carry_kind,2)]]
	match step:
		Stage.MEET:
			marker.global_position = solomon.global_position
			objective.text = "Chapitre 12 · Rencontre Salomon"
		Stage.MATERIALS:
			if carry_kind >= 0:
				marker.global_position = depot.global_position
				objective.text = "Dépose l’échantillon près du plan"
			else:
				for i in range(3):
					if not delivered[i]:
						marker.global_position = material_targets[i].global_position
						break
				objective.text = "Rassemble les trois matériaux, un à la fois"
		Stage.TAKE_PLAN:
			marker.global_position = plan_target.global_position
			objective.text = "Prends le plan à transmettre"
		Stage.HANDOVER:
			marker.global_position = solomon.global_position
			objective.text = "Remets le plan à Salomon" if not save_failed else "Sauvegarde impossible · Reparle à Salomon"
		Stage.COMPLETE:
			objective.text = "Chapitre terminé · Fidélité et transmission"

func _show_final_transition() -> void:
	Transition.present(self,12,"",false)

func _physics_process(delta: float) -> void:
	camera.update_follow(delta)
	player.view_yaw = camera.yaw
	if is_instance_valid(touch):
		var target: Node3D = player.interaction.nearest_target(player)
		var caption := "Parler"
		if target is Target:
			caption = "Déposer" if target == depot else "Prendre"
		touch.set_talk_available(is_instance_valid(target),caption)

func restart_chapter() -> bool:
	if get_tree().current_scene != self: return false
	get_tree().paused = false
	return get_tree().reload_current_scene() == OK

func return_to_main_menu() -> bool:
	if get_tree().current_scene != self: return false
	get_tree().paused = false
	return get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn") == OK
