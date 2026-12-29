extends Node3D
## Family-friendly fictional staging inspired by 1 Samuel 17.
const ChapterPresentation := preload("res://scripts/core/chapter_presentation.gd")
const Transition := preload("res://scripts/ui/chapter_transition.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Player := preload("res://scenes/player/player.tscn")
const CameraController := preload("res://scripts/player/camera_controller.gd")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Dialogue := preload("res://resources/dialogues/dialogue_data.gd")
const Villager := preload("res://scenes/npc/villager.tscn")
const Stone := preload("res://scripts/world/stone_target.gd")
const Giant := preload("res://scenes/npc/goliath.tscn")
const Challenge := preload("res://scripts/ui/sling_challenge.gd")
const Duel := preload("res://scripts/world/elah_duel_presentation.gd")
const ObjectiveMarker := preload("res://scripts/world/objective_marker.gd")
const Mobile := preload("res://scripts/ui/mobile_controls.gd")
const Pause := preload("res://scripts/ui/pause_menu.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
@export var checkpoint_path := Progress.Save.DEFAULT_PATH
@export var progress_path := Progress.DEFAULT_PATH
var step := 0
var complete := false
var player: CharacterBody3D
var camera: Camera3D
var presenter: Presenter
var challenge: Challenge
var duel: Duel
var brother: Node3D
var king: Node3D
var guide: Node3D
var goliath: Node3D
var stones: Array[Node3D] = []
var stone_count := 0
var marker: Node3D
var objective: Label
var touch: Control
var pause_menu: CanvasLayer
var retry := false

func _ready() -> void:
	Controls.install()
	player = Player.instantiate()
	player.position = Vector3(0,0.1,18)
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
	brother = _npc(&"brother_elah", "Un frère", Vector3(-7,0,12), ["David, pourquoi es-tu venu ici ? Que fais-tu loin de tes brebis ?", "[Réflexion] Face à des paroles dures, David poursuit son chemin sans querelle."], "1 Samuel 17:28–30 — un frère reprend David, qui s’adresse ensuite à d’autres (paraphrase).")
	king = _npc(&"saul_elah", "Saül", Vector3(7,0,8), ["Tu veux affronter Goliath ? Souviens-toi de Celui en qui tu te confies.", "[Réflexion] David compte sur Dieu plutôt que sur l’armure. Il part avec ce qu’il connaît."], "1 Samuel 17:32–40 — David se confie en Dieu et refuse l’armure (paraphrase).")
	guide = _npc(&"elah_duel", "Soldat", Vector3(0,0,-10), ["Garde courage. Que ton courage serve les autres, pas ta propre gloire.", "Le défi de jeu est une adaptation : choisis la force dans la zone claire. Ce n’est pas une reconstitution des gestes de David."], "1 Samuel 17:45–50 — David affirme sa confiance en Dieu (paraphrase).")
	for x in [-8,-4,0,4,8]:
		var stone := Stone.new()
		stone.actor = player
		stone.position = Vector3(x,0,-2)
		add_child(stone)
		stones.append(stone)
		stone.activated.connect(_stone_collected)
	goliath = Giant.instantiate()
	goliath.position = Vector3(0,0,-17)
	add_child(goliath)
	duel = Duel.new()
	duel.actor = player
	duel.giant = goliath
	duel.follow_camera = camera
	add_child(duel)
	challenge = Challenge.new()
	challenge.playback_enabled = true
	add_child(challenge)
	challenge.throw_requested.connect(duel.throw)
	duel.finished.connect(challenge.finish_throw)
	challenge.completed.connect(_challenge_completed)
	challenge.cancelled.connect(_challenge_cancelled)
	marker = ObjectiveMarker.new()
	add_child(marker)
	_build_hud()
	move_child(presenter,-1)
	move_child(challenge,-1)
	_refresh()
	call_deferred("_check_access")

func _check_access() -> void:
	if get_tree().current_scene == self and not Progress.new(checkpoint_path,progress_path).unlocked(5):
		return_to_main_menu()
		return
	ChapterPresentation.install(self, player, 5)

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
	if not completed or complete: return
	if step == 0 and id == &"brother_elah": step = 1
	elif step == 1 and id == &"saul_elah": step = 2
	elif step == 3 and id == &"elah_duel":
		if challenge.open_challenge():
			begin_duel_presentation()
	_refresh()

## Presentation-only: keep the guide and exploration overlays outside the shot.
func begin_duel_presentation() -> void:
	duel.begin()
	guide.hide()
	objective.get_parent().hide()
	pause_menu.hide()
	marker.hide()
	if is_instance_valid(touch): touch.hide()

func end_duel_presentation() -> void:
	duel.end()
	guide.show()
	objective.get_parent().show()
	pause_menu.show()
	if is_instance_valid(touch): touch.show()

func _stone_collected() -> void:
	if step != 2 or complete: return
	stone_count += 1
	if stone_count == stones.size(): step = 3
	_refresh()

func _challenge_completed(success: bool) -> void:
	end_duel_presentation()
	if step != 3 or complete: return
	if success:
		step = 4
		complete = true
	else:
		retry = true
	_refresh()

func _challenge_cancelled() -> void:
	end_duel_presentation()
	if step == 3:
		retry = true
		_refresh()

func _refresh() -> void:
	brother.interaction_enabled = step == 0
	king.interaction_enabled = step == 1
	guide.interaction_enabled = step == 3 and not challenge.active
	for stone in stones:
		stone.enabled = step == 2 and not stone.taken
	marker.visible = not complete and not challenge.active
	match step:
		0:
			marker.global_position = brother.global_position
			objective.text = "Chapitre 5 · Parle à ton frère"
		1:
			marker.global_position = king.global_position
			objective.text = "Chapitre 5 · Rencontre Saül"
		2:
			for stone in stones:
				if not stone.taken:
					marker.global_position = stone.global_position
					break
			objective.text = "Chapitre 5 · Ramasse cinq pierres — %d/5" % stone_count
		3:
			marker.global_position = guide.global_position
			objective.text = "Chapitre 5 · %s — cinq pierres prêtes" % ("Réessaie le défi" if retry else "Rejoins le soldat")
		4:
			objective.text = "David a vaincu Goliath ! · Confiance en Dieu · 1 Samuel 17:45–50 · Pause → Menu"
			if get_tree().current_scene == self:
				if Progress.new(checkpoint_path,progress_path).mark_five_complete():
					_show_final_transition.call_deferred()
				else:
					objective.text = "Chapitre terminé · Sauvegarde impossible, réessaie."

func _physics_process(delta: float) -> void:
	camera.update_follow(delta)
	player.view_yaw = camera.yaw
	if is_instance_valid(touch):
		var target: Node3D = player.interaction.nearest_target(player)
		touch.set_talk_available(is_instance_valid(target), "Prendre" if target in stones else "Parler")

func restart_chapter() -> bool:
	if get_tree().current_scene != self: return false
	if challenge.active: challenge.cancel()
	get_tree().paused = false
	return get_tree().reload_current_scene() == OK

func return_to_main_menu() -> bool:
	if get_tree().current_scene != self: return false
	if challenge.active: challenge.cancel()
	get_tree().paused = false
	return get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn") == OK

func _show_final_transition() -> void:
	Transition.present(self, 5, "res://scenes/world/chapter_six.tscn", true)
