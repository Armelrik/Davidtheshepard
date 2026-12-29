extends Node3D
## Psalm 51, original paraphrases in an imagined garden. Reading is the quest;
## prayer, forgiveness, and the player's faith are not game states.
const Presentation := preload("res://scripts/core/chapter_presentation.gd")
const Transition := preload("res://scripts/ui/chapter_transition.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Player := preload("res://scenes/player/player.tscn")
const CameraController := preload("res://scripts/player/camera_controller.gd")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Dialogue := preload("res://resources/dialogues/dialogue_data.gd")
const Station := preload("res://scripts/world/psalm_station.gd")
const Target := preload("res://scripts/world/hospitality_target.gd")
const Garden := preload("res://scripts/world/psalm_garden_map.gd")
const G := preload("res://scripts/world/geometry.gd")
const ObjectiveMarker := preload("res://scripts/world/objective_marker.gd")
const Mobile := preload("res://scripts/ui/mobile_controls.gd")
const Pause := preload("res://scripts/ui/pause_menu.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const STATION_IDS := [&"psalm_truth",&"psalm_heart",&"psalm_return"]
enum Stage { READ, FETCH_WATER, CARE, CONCLUSION, COMPLETE }
@export var checkpoint_path := Progress.Save.DEFAULT_PATH
@export var progress_path := Progress.DEFAULT_PATH
var step := Stage.READ
var complete := false
var read_stations: Array[StringName] = []
var player: CharacterBody3D
var camera: Camera3D
var presenter: Presenter
var stations: Array[Station] = []
var water_target: Target
var plant_target: Target
var final_station: Station
var carrying_water := false
var carried_jar: Node3D
var marker: Node3D
var objective: Label
var touch: Control
var pause_menu: CanvasLayer
var garden: Garden
var save_failed := false

func _ready() -> void:
	Controls.install()
	garden = $PsalmGarden
	player = Player.instantiate()
	player.life_stage = 1
	player.position = Vector3(0,0.1,14)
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
	stations.append(_station(STATION_IDS[0],"Reconnaître la vérité",Vector3(-8,0,6),[
		"David ne peut pas effacer le mal causé à Urie et à Bath-Shéba. Le psaume exprime son regret devant Dieu.",
		"Reconnaître ses fautes, c’est renoncer à les cacher et rester responsable de ses actes."
	],"Psaume 51:3–6 (paraphrase) · 2 Samuel 12:13."))
	stations.append(_station(STATION_IDS[1],"Un cœur renouvelé",Vector3(0,0,-2),[
		"David demande à Dieu de renouveler son cœur. Il reconnaît son besoin d'une aide qu’il ne peut pas se donner lui-même.",
		"La grâce n'est pas un prix gagné par une performance. Ce jardin est seulement un lieu imaginé pour découvrir le psaume."
	],"Psaume 51:12–14 (paraphrase)."))
	stations.append(_station(STATION_IDS[2],"Se tourner vers Dieu",Vector3(8,0,6),[
		"David exprime le désir de retrouver la joie de la relation avec Dieu et de vivre autrement.",
		"Dans la foi chrétienne, cette espérance oriente vers la grâce de Dieu en Jésus-Christ. C’est une réflexion pour aujourd’hui, non un dialogue historique."
	],"Psaume 51:14–19 (paraphrase) · Éphésiens 2:8–10 (rapprochement chrétien)."))
	water_target = _care_target(&"water","Prendre la cruche",Vector3(-7,0,-9))
	plant_target = _care_target(&"plant","Arroser l’olivier",Vector3(7,0,-9))
	final_station = _station(&"psalm_end","Lire la conclusion",Vector3(7,0,-9),[
		"Tu as achevé la promenade et pris soin d’un jeune arbre. Ce geste est une activité inventée de service : il n’achète pas le pardon.",
		"Le psaume rappelle que David dépend de la miséricorde de Dieu. La grâce invite à vivre autrement, sans prétendre effacer les conséquences de ses actes."
	],"Psaume 51:3, 12, 19 (paraphrase).")
	carried_jar = Node3D.new()
	carried_jar.name = "CarriedWaterJar"
	player.visual.add_child(carried_jar)
	carried_jar.position = Vector3(-0.49,0.82,0.05)
	G.cylinder(carried_jar,Vector3.ZERO,0.20,0.25,0.28,Color("#b28172"),12)
	G.cylinder(carried_jar,Vector3(0,0.21,0),0.11,0.14,0.17,Color("#b28172"),12)
	carried_jar.hide()
	marker = ObjectiveMarker.new()
	add_child(marker)
	_build_hud()
	move_child(presenter,-1)
	_refresh()
	call_deferred("_check_access")

func _check_access() -> void:
	if get_tree().current_scene == self and not Progress.new(checkpoint_path,progress_path).unlocked(11):
		return_to_main_menu()
		return
	Presentation.install(self,player,11)

func _station(id: StringName, caption: String, pos: Vector3, lines: Array[String], reference: String) -> Station:
	var data := Dialogue.new()
	data.dialogue_id = id
	data.speaker_name = caption
	data.lines = PackedStringArray(lines)
	for i in range(lines.size()):
		data.line_ids.append("line_%d" % i)
	data.biblical_reference = reference
	var station := Station.new()
	station.actor = player
	station.presenter = presenter
	station.dialogue_resource = data
	station.caption = caption
	station.position = pos
	add_child(station)
	return station

func _care_target(kind: StringName, caption: String, pos: Vector3) -> Target:
	var token := Target.new()
	token.actor = player
	token.kind = kind
	token.caption = caption
	token.position = pos
	add_child(token)
	token.used.connect(_care_used)
	return token

func _care_used(kind: StringName) -> void:
	if complete or get_tree().paused:
		return
	if kind == &"water" and step == Stage.FETCH_WATER:
		carrying_water = true
		step = Stage.CARE
	elif kind == &"plant" and step == Stage.CARE and carrying_water:
		carrying_water = false
		garden.water_tree()
		step = Stage.CONCLUSION
	_refresh()

func _dialogue_closed(id: StringName, completed: bool) -> void:
	if complete or not completed:
		return
	if step == Stage.READ and id in STATION_IDS and id not in read_stations:
		read_stations.append(id)
		if read_stations.size() == STATION_IDS.size():
			step = Stage.FETCH_WATER
	elif step == Stage.CONCLUSION and id == &"psalm_end":
		if get_tree().current_scene == self and not Progress.new(checkpoint_path,progress_path).mark_eleven_complete():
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
	# Station readings are always replayable until the end of the visit.
	for station in stations:
		station.interaction_enabled = not complete
	water_target.enabled = step == Stage.FETCH_WATER
	plant_target.enabled = step == Stage.CARE
	final_station.interaction_enabled = step == Stage.CONCLUSION
	carried_jar.visible = carrying_water
	marker.visible = not complete
	match step:
		Stage.READ:
			for i in range(stations.size()):
				if STATION_IDS[i] not in read_stations:
					marker.global_position = stations[i].global_position
					break
			objective.text = "Chapitre 11 · Découvre les trois haltes du récit, dans l’ordre que tu veux"
		Stage.FETCH_WATER:
			marker.global_position = water_target.global_position
			objective.text = "Prends la cruche pour prendre soin du jardin"
		Stage.CARE:
			marker.global_position = plant_target.global_position
			objective.text = "Arrose le jeune olivier"
		Stage.CONCLUSION:
			marker.global_position = final_station.global_position
			objective.text = "Lis la conclusion" if not save_failed else "Sauvegarde impossible · Relis la conclusion pour réessayer"
		Stage.COMPLETE:
			objective.text = "Chapitre terminé · Le cœur renouvelé · Psaume 51"

func _show_final_transition() -> void:
	Transition.present(self,11,"res://scenes/world/chapter_twelve.tscn",true)

func _physics_process(delta: float) -> void:
	camera.update_follow(delta)
	player.view_yaw = camera.yaw
	if is_instance_valid(touch):
		var target: Node3D = player.interaction.nearest_target(player)
		var caption := "Lire"
		if target == water_target: caption = "Prendre"
		elif target == plant_target: caption = "Arroser"
		touch.set_talk_available(is_instance_valid(target),caption)

func restart_chapter() -> bool:
	if get_tree().current_scene != self: return false
	get_tree().paused = false
	return get_tree().reload_current_scene() == OK

func return_to_main_menu() -> bool:
	if get_tree().current_scene != self: return false
	get_tree().paused = false
	return get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn") == OK
