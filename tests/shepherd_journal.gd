extends SceneTree
# QST-03: read-only stage projection, keyboard and touch, modal order and layout.
const State := preload("res://scripts/core/chapter_state.gd")
const Journal := preload("res://scripts/narrative/shepherd_journal.gd")
const Data := preload("res://resources/journal/journal_data.gd")
const PauseMenu := preload("res://scripts/ui/pause_menu.gd")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Jesse := preload("res://resources/dialogues/jesse_fr.tres")
const Touch := preload("res://scripts/ui/mobile_controls.gd")
const Controls := preload("res://scripts/core/controls.gd")

var checks := 0
var failures := 0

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

func press(code: Key, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	event.echo = echo
	Input.parse_input_event(event)
	var release := InputEventKey.new()
	release.keycode = code
	release.pressed = false
	Input.parse_input_event(release)

func tap(target: Button, index := 29) -> void:
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = index
		event.position = target.get_global_rect().get_center()
		event.pressed = pressed
		Input.parse_input_event(event)

func run() -> void:
	Controls.install()
	root.size = Vector2i(1280,720)
	var world := Node3D.new()
	root.add_child(world)
	var touch := Touch.new()
	root.add_child(touch)
	touch.set_anchors_preset(Control.PRESET_TOP_LEFT)
	touch.size = Vector2(1280,720)
	var menu := PauseMenu.new()
	world.add_child(menu)
	var presenter := Presenter.new()
	world.add_child(presenter)
	var journal := Journal.new()
	world.add_child(journal)
	var state := State.new()
	await frames(4)
	check(journal.data.is_valid(6), "Six complete French pages")
	check(journal.unlocked_page_count() == 1, "Only introduction initially available")
	check(journal.open_button.visible and not journal.overlay.visible and not paused, "Optional journal leaves game running")
	check(not journal.open_button.get_global_rect().intersects(menu.open_button.get_global_rect()), "Journal opening button separated from pause")
	var bad_data := Data.new()
	var original_data: Data = journal.data
	journal.data = bad_data
	check(journal.unlocked_page_count() == 0 and not journal.open_journal(), "Malformed data rejected")
	journal.data = original_data
	for stage in range(State.Stage.COMPLETE + 1):
		state.restore_stage(stage)
		journal.update_stage(state.stage)
		check(journal.unlocked_page_count() == stage + 1, "Stage %d only reveals available pages" % stage)
	journal.update_stage(-1)
	journal.update_stage(99)
	check(journal.unlocked_page_count() == 6, "Invalid stages ignored")
	Input.action_press("move_right")
	touch.begin_touch(7, touch.joystick_center() + Vector2(40,0))
	press(KEY_J)
	await frames(2)
	check(journal.is_active() and paused and journal.page_index == 5, "J opens latest page with owned pause")
	check(not Input.is_action_pressed("move_right") and touch.move_finger == -1, "Opening cancels movement and touch")
	check(journal.next_button.disabled and journal.reference_label.text.begins_with("À lire dans la Bible : "), "Future pages unavailable and biblical references separated")
	press(KEY_LEFT, true)
	await frames(1)
	check(journal.page_index == 5, "Key echo cannot change page")
	press(KEY_LEFT)
	await frames(2)
	check(journal.page_index == 4, "Left arrow browses older page")
	press(KEY_RIGHT)
	await frames(2)
	check(journal.page_index == 5, "Right arrow browses newer page")
	tap(journal.previous_button)
	await frames(2)
	check(journal.page_index == 4, "Touch press and release changes page once")
	press(KEY_R)
	press(KEY_P)
	await frames(2)
	check(journal.is_active() and not menu.overlay.visible, "R/P do not open pause or restart")
	check(not presenter.open_dialogue(Jesse), "Journal pause prevents overlapping dialogue")
	press(KEY_ESCAPE)
	await frames(2)
	check(not journal.is_active() and not paused and not menu.overlay.visible, "Escape closes only journal")
	check(state.stage == State.Stage.COMPLETE, "Reading journal never changes quest")
	menu.request_pause()
	await frames(2)
	check(not journal.open_button.visible and not journal.open_journal(), "External pause hides and prevents journal")
	press(KEY_J)
	await frames(2)
	journal.close_journal()
	check(paused and menu.overlay.visible, "J or close cannot unpause unrelated modal")
	menu.resume()
	check(presenter.open_dialogue(Jesse), "Dialogue can open with journal closed")
	await frames(2)
	press(KEY_J)
	await frames(2)
	check(not journal.is_active() and not journal.open_button.visible and presenter.is_active(), "J cannot interrupt dialogue")
	presenter.close_dialogue()
	await frames(2)
	state.restore_stage(State.Stage.WATER)
	journal.update_stage(state.stage)
	check(journal.unlocked_page_count() == 3, "Restoring earlier stage also restores journal availability")
	tap(journal.open_button)
	await frames(3)
	check(journal.is_active() and journal.page_index == 2, "Touch opens at latest unlocked page only")
	journal.previous_page()
	journal.previous_page()
	journal.previous_page()
	check(journal.page_index == 0 and journal.previous_button.disabled, "No browsing before introduction")
	journal.next_page()
	journal.next_page()
	journal.next_page()
	check(journal.page_index == 2 and journal.next_button.disabled, "Cannot browse beyond unlocked pages")
	tap(journal.close_button)
	await frames(2)
	check(not journal.is_active() and not paused, "Touch close releases owned pause")
	state.restore_stage(State.Stage.COMPLETE)
	journal.update_stage(state.stage)
	check(journal.open_journal(), "Journal reopens")
	for logical_size in [Vector2(1280,720), Vector2(640,360)]:
		journal.root_control.set_anchors_preset(Control.PRESET_TOP_LEFT)
		journal.root_control.size = logical_size
		journal._layout()
		await frames(4)
		check(Rect2(Vector2.ZERO, logical_size).encloses(journal.open_button.get_global_rect()), "Open button fits %s" % logical_size)
		check(not Journal.button_rect(logical_size).intersects(PauseMenu.pause_rect(logical_size)), "No pause overlap at %s" % logical_size)
		for index in range(5, -1, -1):
			await frames(4)
			check(Rect2(Vector2.ZERO, logical_size).encloses(journal.panel.get_global_rect()), "Page %d fits %s" % [index,logical_size])
			check(not journal.previous_button.get_global_rect().intersects(journal.next_button.get_global_rect()) and not journal.next_button.get_global_rect().intersects(journal.close_button.get_global_rect()), "Distinct targets page %d at %s" % [index,logical_size])
			journal.previous_page()
		journal.close_journal()
		journal.open_journal()
	journal.update_stage(State.Stage.GATHER)
	check(journal.page_index == 0 and journal.next_button.disabled, "Stage reset clamps current page while open")
	world.queue_free()
	touch.queue_free()
	await frames(4)
	check(not paused, "Removing owned journal releases pause")
	print("SHEPHERD JOURNAL RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
