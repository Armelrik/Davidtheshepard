extends Node3D
## Chapter 4 is a narrative retrospective to 1 Samuel 16:14–23.
## Dialogues and level layout are pedagogical fiction; no score or healing simulation.
const ChapterPresentation := preload("res://scripts/core/chapter_presentation.gd")
const Transition := preload("res://scripts/ui/chapter_transition.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Player := preload("res://scenes/player/player.tscn")
const CameraController := preload("res://scripts/player/camera_controller.gd")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Dialogue := preload("res://resources/dialogues/dialogue_data.gd")
const Villager := preload("res://scenes/npc/villager.tscn")
const LyreTarget := preload("res://scripts/world/lyre_target.gd")
const ObjectiveMarker := preload("res://scripts/world/objective_marker.gd")
const Mobile := preload("res://scripts/ui/mobile_controls.gd")
const Pause := preload("res://scripts/ui/pause_menu.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const Inventory := preload("res://scripts/core/mission_inventory.gd")
const InventoryHUD := preload("res://scripts/ui/inventory_hud.gd")
const AUDIO_PATH := "res://assets/audio/lyre_service.ogg"
const PERFORMANCE_ID := &"lyre_service"
const OBJECTIVES := ["Parle à l’intendant", "Prends la lyre", "Rencontre Saül", "Joue dans l’espace du musicien"]
@export var checkpoint_path := Progress.Save.DEFAULT_PATH
@export var progress_path := Progress.DEFAULT_PATH
var step := 0
var complete := false
var performance_active := false
var player: CharacterBody3D
var camera: Camera3D
var presenter: Presenter
var inventory := Inventory.new()
var has_lyre: bool:
	get: return inventory.has_item(&"lyre")
var targets: Array[Node3D] = []
var marker: Node3D
var objective: Label
var touch: Control
var pickup: LyreTarget
var performance: LyreTarget
var carried_lyre: Node3D
var pause_menu: CanvasLayer
var performance_timer: Timer
var performance_audio: AudioStreamPlayer
var performance_data: Dialogue

func _ready() -> void:
	Controls.install()
	player = Player.instantiate()
	player.position = Vector3(0,0.1,14)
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
	_npc("palace_steward", "Intendant", Vector3(-5,0,9), ["Bienvenue, David. Le roi a besoin d’un musicien : ton talent peut servir.", "Prends la lyre dans la cour, puis viens auprès du roi."], "1 Samuel 16:17–19 — un musicien est recherché (paraphrase).")
	pickup = LyreTarget.new()
	pickup.actor = player
	pickup.position = Vector3(6,0,2)
	add_child(pickup)
	targets.append(pickup)
	pickup.activated.connect(_pickup_collected)
	_npc("saul_call", "Saül", Vector3(0,0,-10), ["Merci d’être venu, David. J’ai besoin d’un moment de calme.", "Approche de l’espace du musicien et joue avec douceur."], "1 Samuel 16:21–23 — David entre au service de Saül (paraphrase).")
	performance = LyreTarget.new()
	performance.actor = player
	performance.pickup_mode = false
	performance.position = Vector3(0,0,-6)
	add_child(performance)
	targets.append(performance)
	performance.activated.connect(_start_performance)
	carried_lyre = LyreTarget.make_instrument(player.visual)
	carried_lyre.position = Vector3(-0.49,0.55,0.32)
	carried_lyre.scale = Vector3.ONE * 0.47
	carried_lyre.hide()
	performance_timer = Timer.new()
	performance_timer.one_shot = true
	performance_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(performance_timer)
	performance_timer.timeout.connect(finish_performance)
	performance_audio = AudioStreamPlayer.new()
	performance_audio.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(performance_audio)
	if ResourceLoader.exists(AUDIO_PATH, "AudioStream"):
		performance_audio.stream = load(AUDIO_PATH) as AudioStream
	var performance_text := "David offre son talent avec douceur. Écoute cette création originale ou termine immédiatement." if performance_audio.stream != null else "David offre son talent avec douceur. La lyre est représentée sans extrait sonore."
	performance_data = _dialogue(PERFORMANCE_ID, "Un service musical", [performance_text], "1 Samuel 16:23 — Saül se sentait soulagé quand David jouait (paraphrase). Le jeu ne simule ni soin ni guérison.")
	marker = ObjectiveMarker.new()
	add_child(marker)
	_build_hud()
	move_child(presenter, -1)
	_refresh()
	call_deferred("_check_access")

func _check_access() -> void:
	if get_tree().current_scene == self and not Progress.new(checkpoint_path,progress_path).unlocked(4):
		return_to_main_menu()
		return
	ChapterPresentation.install(self, player, 4)

func _dialogue(id: StringName, speaker: String, lines: Array[String], reference: String) -> Dialogue:
	var data := Dialogue.new()
	data.dialogue_id = id
	data.speaker_name = speaker
	data.lines = PackedStringArray(lines)
	for i in range(lines.size()):
		data.line_ids.append("line_%d" % i)
	data.biblical_reference = reference
	return data

func _npc(id: String, speaker: String, pos: Vector3, lines: Array[String], reference: String) -> void:
	var npc := Villager.instantiate()
	npc.dialogue_resource = _dialogue(StringName(id),speaker,lines,reference)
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
	inventory_hud.configure(inventory, &"lyre")
	layer.add_child(inventory_hud)
	# Keep inventory below the wrapped objective on narrow viewports.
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
	if performance_active and id == PERFORMANCE_ID:
		_stop_performance()
		if completed and step == 3 and not complete and has_lyre:
			inventory.remove_item(&"lyre")
			carried_lyre.hide()
			_advance()
		else:
			_refresh()
		return
	if not completed or complete: return
	if step == 0 and id == &"palace_steward": _advance()
	elif step == 2 and id == &"saul_call" and has_lyre: _advance()

func _pickup_collected() -> void:
	if step != 1 or complete: return
	inventory.add_item(&"lyre")
	carried_lyre.show()
	_advance()

func _start_performance() -> void:
	if complete or step != 3 or not has_lyre or performance_active: return
	if not performance.can_interact(player) or not presenter.open_dialogue(performance_data): return
	performance_active = true
	performance.set_performing(true)
	carried_lyre.hide()
	var duration := 6.0
	if performance_audio.stream != null:
		duration = clampf(performance_audio.stream.get_length(), 1.0, 15.0)
		performance_audio.play()
	performance_timer.start(duration)

func finish_performance() -> void:
	if performance_active and presenter.is_active() and presenter.current.dialogue_id == PERFORMANCE_ID:
		presenter.close_dialogue(true)

func _stop_performance() -> void:
	performance_timer.stop()
	performance_audio.stop()
	performance_active = false
	performance.set_performing(false)
	carried_lyre.visible = has_lyre

func _advance() -> void:
	step += 1
	complete = step == targets.size()
	_refresh()

func _refresh() -> void:
	for i in range(targets.size()):
		if targets[i] is LyreTarget:
			targets[i].enabled = not complete and i == step
		else:
			targets[i].interaction_enabled = not complete and i == step
	marker.visible = not complete
	if not complete:
		marker.global_position = targets[step].global_position
		objective.text = "Chapitre 4 · Retour en arrière (1 Samuel 16:14–23) · %d/%d — %s" % [step + 1,targets.size(),OBJECTIVES[step]]
	else:
		objective.text = "Chapitre 5 débloqué ! · Servir avec douceur · Pause → Menu principal"
		if get_tree().current_scene == self:
			if Progress.new(checkpoint_path,progress_path).mark_four_complete():
				_show_transition.call_deferred(4, "res://scenes/world/chapter_five.tscn", true)
			else:
				objective.text = "Service accompli · Sauvegarde impossible, réessaie ce chapitre."

func _physics_process(delta: float) -> void:
	camera.update_follow(delta)
	player.view_yaw = camera.yaw
	if is_instance_valid(touch):
		var target: Node3D = player.interaction.nearest_target(player)
		var caption := "Prendre" if target == pickup else ("Jouer" if target == performance else "Parler")
		touch.set_talk_available(is_instance_valid(target), caption)

func restart_chapter() -> bool:
	if get_tree().current_scene != self: return false
	if performance_active: _stop_performance()
	get_tree().paused = false
	return get_tree().reload_current_scene() == OK

func return_to_main_menu() -> bool:
	if get_tree().current_scene != self: return false
	if performance_active: _stop_performance()
	get_tree().paused = false
	return get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn") == OK

func _show_transition(chapter_number: int, next_scene_path: String, can_continue: bool) -> void:
	Transition.present(self, chapter_number, next_scene_path, can_continue)
