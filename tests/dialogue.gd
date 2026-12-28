extends SceneTree
# QST-02 unit/integration fixture: no chapter mutations or file saves.
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Villager := preload("res://scenes/npc/villager.tscn")
const Data := preload("res://resources/dialogues/dialogue_data.gd")
const Jesse := preload("res://resources/dialogues/jesse_fr.tres")
const Artisan := preload("res://resources/dialogues/artisan_fr.tres")
const Router := preload("res://scripts/player/interaction.gd")
const Controls := preload("res://scripts/core/controls.gd")
const PauseMenu := preload("res://scripts/ui/pause_menu.gd")
const Touch := preload("res://scripts/ui/mobile_controls.gd")

var checks := 0
var failures := 0
var opened := 0
var closed := 0
var completed := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if ok: print("PASS: ", label)
	else:
		failures += 1
		push_error("FAIL: " + label)

func frames(n: int) -> void:
	for i in range(n):
		await process_frame

func key(code: Key, pressed := true, echo := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	event.echo = echo
	return event

func touch_event(index: int, pos: Vector2, pressed: bool) -> InputEventScreenTouch:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = pos
	event.pressed = pressed
	return event

func run() -> void:
	Controls.install()
	root.size = Vector2i(1280,720)
	var world := Node3D.new()
	root.add_child(world)
	var actor := Node3D.new()
	world.add_child(actor)
	var router := Router.new()
	router.name = "Interaction"
	actor.add_child(router)
	var pause_menu := PauseMenu.new()
	world.add_child(pause_menu)
	var touch := Touch.new()
	root.add_child(touch)
	touch.set_anchors_preset(Control.PRESET_TOP_LEFT)
	touch.size = Vector2(1280,720)
	var presenter := Presenter.new()
	world.add_child(presenter)
	presenter.dialogue_opened.connect(func(_id: StringName): opened += 1)
	presenter.dialogue_closed.connect(func(_id: StringName, fully_read: bool):
		closed += 1
		if fully_read: completed += 1
	)
	check(Jesse.is_valid() and Artisan.is_valid() and Jesse.dialogue_id != Artisan.dialogue_id, "Two stable and distinct French dialogue identifiers")
	check(Jesse.line_count() == 3 and Jesse.line_id(0) == &"greeting", "Stable line IDs and three lines")
	check(not Jesse.biblical_reference.is_empty() and Artisan.biblical_reference.is_empty(), "Scripture reference is separate and optional")
	var bad := Data.new()
	check(not bad.is_valid() and not presenter.open_dialogue(bad), "Invalid resource cannot open")
	bad.dialogue_id = &"missing"
	bad.locale = &"fr"
	bad.speaker_name = "Test"
	bad.line_ids = PackedStringArray(["first","second"])
	bad.lines = PackedStringArray([""])
	check(bad.is_valid() and bad.line_text(0) == "Texte non disponible." and bad.line_text(1) == "Texte non disponible.", "Absent and blank localized strings safely handled")
	bad.line_ids = PackedStringArray(["dup","dup"])
	check(not bad.is_valid(), "Duplicate line IDs rejected")
	var npc := Villager.instantiate()
	npc.dialogue_resource = Jesse
	npc.presenter = presenter
	npc.actor = actor
	npc.position = Vector3(4,0,0)
	world.add_child(npc)
	await frames(4)
	check(npc.is_in_group(Router.TARGET_GROUP), "NPC opts into router group")
	check(not npc.can_interact(actor) and not npc.interact(actor), "Interaction beyond three metres rejected")
	check(router.nearest_target(actor) == null, "Faraway NPC does not intercept flock calls")
	npc.position = Vector3(2,0,0)
	await frames(3)
	check(npc.can_interact(actor) and npc._prompt.visible, "Near NPC exposes contextual prompt")
	var unrelated := Node3D.new()
	root.add_child(unrelated)
	check(not npc.can_interact(unrelated), "Unrelated actor cannot talk")
	unrelated.queue_free()
	touch.begin_touch(7,touch.joystick_center() + Vector2(40,0))
	check(Input.is_action_pressed("move_right"), "Touch movement active before conversation")
	check(router.request(actor) == Router.Result.TARGET and presenter.is_active(), "Existing interaction router opens actual dialogue")
	check(paused and presenter.overlay.visible and presenter.line_index == 0 and opened == 1, "Modal owns pause and opens first line exactly once")
	check(not Input.is_action_pressed("move_right") and touch.move_finger == -1, "Modal cancels movement and touch")
	check(presenter.reference_label.visible and presenter.reference_label.text.begins_with("Repère biblique (hors dialogue)"), "Reference displayed outside imagined dialogue")
	check(not presenter.open_dialogue(Artisan), "Second conversation cannot overlap modal")
	presenter._input(key(KEY_E))
	check(presenter.line_index == 0, "Opening key guarded from duplicate advance")
	await frames(16)
	presenter._input(key(KEY_E, true, true))
	check(presenter.line_index == 0, "Held key echo ignored")
	# Input routing in actual viewport (not direct button call).
	Input.parse_input_event(key(KEY_E))
	Input.parse_input_event(key(KEY_E,false))
	await frames(1)
	check(presenter.line_index == 1, "Keyboard E advances one line")
	await frames(3)
	var center := presenter.continue_button.get_global_rect().get_center()
	presenter._input(touch_event(1,center,true))
	presenter._input(touch_event(1,center,false))
	check(presenter.line_index == 2 and presenter.continue_button.text == "Terminer", "Touch tap advances to final line")
	# R/P cannot launch a parallel pause or restart modal.
	Input.parse_input_event(key(KEY_R))
	Input.parse_input_event(key(KEY_R,false))
	Input.parse_input_event(key(KEY_P))
	Input.parse_input_event(key(KEY_P,false))
	await frames(2)
	check(presenter.is_active() and not pause_menu.overlay.visible, "R/P consumed by dialogue without spawning pause menu")
	presenter.continue_button.pressed.emit()
	check(not presenter.is_active() and not paused and completed == 1 and closed == 1, "Finish button closes and releases owned pause")
	pause_menu.request_pause()
	check(paused and not presenter.open_dialogue(Artisan), "External pause blocks dialogue")
	presenter.close_dialogue()
	check(paused and pause_menu.overlay.visible, "Closed presenter does not release external pause")
	pause_menu.resume()
	check(presenter.open_dialogue(Artisan) and presenter.line_index == 0 and not presenter.reference_label.visible, "Second NPC opens its own first line")
	Input.parse_input_event(key(KEY_ESCAPE))
	Input.parse_input_event(key(KEY_ESCAPE,false))
	await frames(2)
	check(not paused and not presenter.is_active() and not pause_menu.overlay.visible and completed == 1, "Escape closes/skips without opening pause menu")
	check(presenter.open_dialogue(Jesse), "Conversation can be replayed")
	await frames(3)
	for logical_size in [Vector2(1280,720), Vector2(640,360), Vector2(568,320), Vector2(375,667)]:
		presenter.root_control.set_anchors_preset(Control.PRESET_TOP_LEFT)
		presenter.root_control.size = logical_size
		presenter._layout()
		await frames(4)
		check(Rect2(Vector2.ZERO, logical_size).encloses(presenter.panel.get_global_rect()), "Dialogue fits viewport at %s" % logical_size)
		check(not presenter.close_button.get_global_rect().intersects(presenter.continue_button.get_global_rect()), "Touch buttons distinct at %s" % logical_size)
	presenter.close_button.pressed.emit()
	check(not paused and closed == 3, "Close button skips without completing")
	check(presenter.open_dialogue(Jesse), "Can open again before removing scene")
	world.queue_free()
	touch.queue_free()
	await frames(3)
	check(not paused, "Removing dialogue owner releases its pause")
	print("DIALOGUE RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
