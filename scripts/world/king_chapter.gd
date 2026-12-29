extends Node3D
## 2 Samuel 5:1–5 — a recognition of kingship followed by an imagined
## civic service exercise. Inventory measures only material resources.
const ChapterPresentation := preload("res://scripts/core/chapter_presentation.gd")
const Transition := preload("res://scripts/ui/chapter_transition.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Player := preload("res://scenes/player/player.tscn")
const CameraController := preload("res://scripts/player/camera_controller.gd")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Dialogue := preload("res://resources/dialogues/dialogue_data.gd")
const Villager := preload("res://scenes/npc/villager.tscn")
const Supply := preload("res://scripts/world/king_supply_target.gd")
const ObjectiveMarker := preload("res://scripts/world/objective_marker.gd")
const Mobile := preload("res://scripts/ui/mobile_controls.gd")
const Pause := preload("res://scripts/ui/pause_menu.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const NEXT_SCENE := "res://scenes/world/chapter_nine.tscn"
const FIRST_ID := &"king_recognition"
const GRAIN_ID := &"king_grain_need"
const WATER_ID := &"king_water_need"
const FINAL_ID := &"king_responsibility"
const GRAIN := Supply.GRAIN
const WATER := Supply.WATER
const CAPACITY := 2
const NEED := 2
@export var checkpoint_path := Progress.Save.DEFAULT_PATH
@export var progress_path := Progress.DEFAULT_PATH
var step := 0
var complete := false
var heard: Array[bool] = [false,false]
var stock: Array[int] = [NEED,NEED]
var inventory: Array[int] = [0,0]
var delivered: Array[int] = [0,0]
var player: CharacterBody3D
var camera: Camera3D
var presenter: Presenter
var elder: Node3D
var grain_resident: Node3D
var water_resident: Node3D
var grain_stock: Supply
var water_stock: Supply
var grain_site: Supply
var water_site: Supply
var carried: Array[Node3D] = []
var marker: Node3D
var objective: Label
var bag_label: Label
var delivery_label: Label
var touch: Control
var pause_menu: CanvasLayer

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
	elder = _npc(FIRST_ID,"Un ancien",Vector3(0,0,12),[
		"Les années ont passé depuis la fuite devant Saül. David a d’abord régné sur Juda ; les tribus d’Israël viennent maintenant le reconnaître comme roi.",
		"Auparavant tu prenais soin d’un troupeau. La charge d’un roi est de veiller sur tout un peuple. Dans cette activité imaginée, écoute les besoins des deux habitants."
	],"2 Samuel 5:1–5 — les anciens reconnaissent David à Hébron, après son règne sur Juda (paraphrase). La cour et les tâches suivantes sont fictives.")
	grain_resident = _npc(GRAIN_ID,"La villageoise",Vector3(-10,0,3),[
		"Les repas seront plus faciles à préparer si nous avons de quoi partager. Il manque deux paniers de grain sur la table commune.",
		"Merci de prendre notre besoin au sérieux. Le grain se trouve dans la réserve au nord de la cour."
	],"Besoin et dialogue inventés pour illustrer la responsabilité confiée à David (2 Samuel 5:2, paraphrase).")
	water_resident = _npc(WATER_ID,"Un villageois",Vector3(10,0,3),[
		"Nous avons aussi besoin d’eau. Deux cruches rempliront le petit bassin de la cour.",
		"Les ressources sont prévues pour les deux besoins. Ton sac peut porter deux objets à la fois ; tu peux les répartir dans l’ordre que tu veux."
	],"Besoin et dialogue inventés pour illustrer la responsabilité du roi, non un événement attesté.")
	grain_stock = _station("GrainStock",GRAIN,true,Vector3(-2.2,0,-10))
	water_stock = _station("WaterStock",WATER,true,Vector3(2.2,0,-10))
	grain_site = _station("SharingTable",GRAIN,false,Vector3(-10,0,-6))
	water_site = _station("WaterBasin",WATER,false,Vector3(10,0,-6))
	for resource in [GRAIN,WATER]:
		for i in range(CAPACITY):
			var item := Supply.make_unit(player.visual,resource)
			item.position = Vector3(-0.44 if resource == GRAIN else 0.44,0.75+0.36*i,0.20)
			item.scale = Vector3.ONE*0.52
			carried.append(item)
	marker = ObjectiveMarker.new()
	add_child(marker)
	_build_hud()
	move_child(presenter,-1)
	_refresh()
	call_deferred("_check_access")

func _check_access() -> void:
	if get_tree().current_scene == self and not Progress.new(checkpoint_path,progress_path).unlocked(8):
		return_to_main_menu()
		return
	ChapterPresentation.install(self,player,8)

func _npc(id: StringName, speaker: String, pos: Vector3, lines: Array[String], reference: String) -> Node3D:
	var data := Dialogue.new()
	data.dialogue_id = id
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
	return npc

func _station(node_name: String, kind: int, is_stock: bool, pos: Vector3) -> Supply:
	var target := Supply.new()
	target.name = node_name
	target.actor = player
	target.kind = kind
	target.is_stock = is_stock
	target.position = pos
	target.amount = NEED if is_stock else 0
	add_child(target)
	target.requested.connect(_station_requested)
	return target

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
		style.set_content_margin(side,4)
	for side in [SIDE_LEFT,SIDE_RIGHT]:
		style.set_content_margin(side,8)
	panel.add_theme_stylebox_override("panel",style)
	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation",1)
	panel.add_child(rows)
	objective = _label(rows,18)
	bag_label = _label(rows,15)
	delivery_label = _label(rows,15)
	panel.resized.connect(func():
		var compact := panel.size.x < 600
		objective.add_theme_font_size_override("font_size",15 if compact else 18)
		bag_label.add_theme_font_size_override("font_size",13 if compact else 15)
		delivery_label.add_theme_font_size_override("font_size",13 if compact else 15)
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

func bag_count() -> int:
	return inventory[GRAIN]+inventory[WATER]

func _dialogue_closed(id: StringName, completed: bool) -> void:
	if complete or not completed:
		return
	if step == 0 and id == FIRST_ID:
		step = 1
	elif step == 1 and id in [GRAIN_ID,WATER_ID]:
		heard[GRAIN if id == GRAIN_ID else WATER] = true
		if heard[GRAIN] and heard[WATER]:
			step = 2
	elif step == 3 and id == FINAL_ID:
		_finish()
		return
	_refresh()

func _can_collect(kind: int) -> bool:
	return step == 2 and stock[kind] > 0 and bag_count() < CAPACITY and not complete

func _can_deliver(kind: int) -> bool:
	return step == 2 and inventory[kind] > 0 and delivered[kind] < NEED and not complete

func _station_requested(target: Node3D) -> void:
	if get_tree().paused or target not in [grain_stock,water_stock,grain_site,water_site] or not target.can_interact(player):
		return
	var kind: int = target.kind
	if target.is_stock and _can_collect(kind):
		stock[kind] -= 1
		inventory[kind] += 1
	elif not target.is_stock and _can_deliver(kind):
		inventory[kind] -= 1
		delivered[kind] += 1
	else:
		return
	if delivered[GRAIN] == NEED and delivered[WATER] == NEED:
		step = 3
		_prepare_final()
	_refresh()

func _prepare_final() -> void:
	# Modify the existing resource so the NPC's expression driver keeps the
	# same resource identity; speaker remains the same.
	var data: Dialogue = elder.dialogue_resource
	data.dialogue_id = FINAL_ID
	data.lines = PackedStringArray([
		"Les besoins ont été entendus : la table est approvisionnée et le bassin est rempli. Aujourd’hui, tu as pris soin des autres avec ce qui t’était confié.",
		"[Réflexion] Dieu appelait David à prendre soin de son peuple. Un responsable ne cherche pas seulement son propre intérêt ; il écoute et sert. Et toi, de qui peux-tu prendre soin ?"
	])
	data.biblical_reference = "2 Samuel 5:2 — le rôle du berger est employé pour évoquer la conduite du peuple (paraphrase). L’activité de partage est une fiction pédagogique."

func _refresh() -> void:
	elder.interaction_enabled = not complete and step in [0,3]
	grain_resident.interaction_enabled = step == 1 and not heard[GRAIN]
	water_resident.interaction_enabled = step == 1 and not heard[WATER]
	grain_stock.enabled = _can_collect(GRAIN)
	water_stock.enabled = _can_collect(WATER)
	grain_site.enabled = _can_deliver(GRAIN)
	water_site.enabled = _can_deliver(WATER)
	grain_stock.set_amount(stock[GRAIN])
	water_stock.set_amount(stock[WATER])
	grain_site.set_amount(delivered[GRAIN])
	water_site.set_amount(delivered[WATER])
	for resource in [GRAIN,WATER]:
		for i in range(CAPACITY):
			carried[resource*CAPACITY+i].visible = i < inventory[resource]
	bag_label.visible = step >= 2 and not complete
	delivery_label.visible = bag_label.visible
	bag_label.text = "Sac %d/%d : grain %d · eau %d" % [bag_count(),CAPACITY,inventory[GRAIN],inventory[WATER]]
	delivery_label.text = "Livré : grain %d/%d · eau %d/%d" % [delivered[GRAIN],NEED,delivered[WATER],NEED]
	marker.visible = not complete
	match step:
		0:
			marker.global_position = elder.global_position
			objective.text = "Chapitre 8 · Rencontre l’ancien"
		1:
			marker.global_position = (water_resident if heard[GRAIN] else grain_resident).global_position
			objective.text = "Écoute les deux habitants" if not heard[GRAIN] and not heard[WATER] else "Écoute l’autre habitant"
		2:
			if bag_count() > 0:
				marker.global_position = (grain_site if inventory[GRAIN] > 0 else water_site).global_position
				objective.text = "Dépose tes ressources" if bag_count() == CAPACITY else "Dépose ou prends une ressource"
			else:
				marker.global_position = (grain_stock if stock[GRAIN] > 0 else water_stock).global_position
				objective.text = "Prends les ressources à la réserve"
		3:
			marker.global_position = elder.global_position
			objective.text = "Les besoins sont comblés · Revois l’ancien"
		4:
			objective.text = "Chapitre terminé · Prendre soin du peuple"

func _finish() -> void:
	if get_tree().current_scene == self and not Progress.new(checkpoint_path,progress_path).mark_eight_complete():
		# Keep the concluding conversation repeatable if disk persistence fails.
		objective.text = "Sauvegarde impossible · Reparle à l’ancien"
		return
	complete = true
	step = 4
	_refresh()
	if get_tree().current_scene == self:
		_show_final_transition.call_deferred()

func _show_final_transition() -> void:
	Transition.present(self,8,NEXT_SCENE,true)

func _physics_process(delta: float) -> void:
	camera.update_follow(delta)
	player.view_yaw = camera.yaw
	if is_instance_valid(touch):
		var target: Node3D = player.interaction.nearest_target(player)
		var caption := "Parler"
		if target is Supply:
			caption = "Prendre" if target.is_stock else "Déposer"
		touch.set_talk_available(is_instance_valid(target),caption)

func restart_chapter() -> bool:
	if get_tree().current_scene != self:
		return false
	get_tree().paused = false
	return get_tree().reload_current_scene() == OK

func return_to_main_menu() -> bool:
	if get_tree().current_scene != self:
		return false
	get_tree().paused = false
	return get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn") == OK
