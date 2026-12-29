extends SceneTree
## Chapter completion modal: presentation, layout, pause ownership and navigation.
const Transition := preload("res://scripts/ui/chapter_transition.gd")
const PATHS := ["res://scenes/world/chapter_two.tscn", "res://scenes/world/chapter_three.tscn", "res://scenes/world/chapter_four.tscn", "res://scenes/world/chapter_five.tscn", "res://scenes/world/chapter_six.tscn", "res://scenes/world/chapter_seven.tscn", "res://scenes/world/chapter_eight.tscn", "res://scenes/world/chapter_nine.tscn", "res://scenes/world/chapter_ten.tscn", "res://scenes/world/chapter_eleven.tscn", "res://scenes/world/chapter_twelve.tscn", ""]
var checks := 0
var failures := 0
var destinations: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func send_touch(card: CanvasLayer, button: Button, pressed: bool, index: int = 0) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = pressed
	event.position = button.get_global_rect().get_center()
	card._input(event)

func run() -> void:
	var chapter := Node.new()
	root.add_child(chapter)
	current_scene = chapter
	check(not Transition.present(chapter, 0, PATHS[0], true), "Invalid chapter cannot present")
	paused = true
	check(not Transition.present(chapter, 1, PATHS[0], true) and paused, "Refuses to steal existing pause")
	paused = false
	for number in range(1, 13):
		check(Transition.present(chapter, number, PATHS[number - 1], true), "Present chapter %d" % number)
		var card := chapter.get_node(Transition.NAME)
		card.navigation_requested.connect(func(path: String): destinations.append(path))
		check(paused and card.root_control.visible, "Modal pauses scene")
		check(not Transition.present(chapter, number, PATHS[number - 1], true), "Presentation deduplication")
		check(card.progress_label.text == "Chapitre %d sur 12" % number, "Progress is chapters, not faith")
		check(card._progress_steps.get_child_count() == 12 and card._progress_steps.get_child(number - 1).color == Color("#b5d1a3"), "Progress steps show completion")
		check("Dieu" in card.reflection_label.text and not ("«" in card.reflection_label.text), "God-centered reflection, no scripture quotation")
		check(card.next_button.visible == (number < 12) and card.menu_button.visible, "Correct next/menu options")
		check(card._chapter_label.text == ("AVENTURE TERMINÉE" if number == 12 else "CHAPITRE TERMINÉ"), "Adventure closes only after chapter twelve")
		check(card._medal.reveal < 1.0, "Medal starts unrevealed")
		card.stay_button.pressed.emit()
		check(card.root_control.visible and paused, "Initial press is locked")
		card._process(1.0)
		check(is_equal_approx(card._medal.reveal, 1.0) and is_equal_approx(card.panel.modulate.a, 1.0), "Animation completes")
		for res in [Vector2i(1280,720), Vector2i(640,360), Vector2i(568,320), Vector2i(375,667)]:
			root.content_scale_size = Vector2i.ZERO
			root.size = res
			for i in range(5): await process_frame
			var screen := Rect2(Vector2.ZERO, Vector2(res))
			var ok: bool = screen.encloses(card.panel.get_global_rect())
			for item in [card.title_label, card.summary_label, card.reflection_label, card.progress_label, card.menu_button, card.stay_button]:
				ok = ok and card.panel.get_global_rect().encloses(item.get_global_rect())
			check(ok, "All key content fits at %s (panel %s)" % [res, card.panel.get_global_rect()])
		if number == 1:
			send_touch(card, card.stay_button, true)
			send_touch(card, card.stay_button, false, 1)
			check(paused, "Unrelated finger release does not activate")
			send_touch(card, card.stay_button, false)
		elif number == 2:
			var escape := InputEventKey.new()
			escape.pressed = true
			escape.keycode = KEY_ESCAPE
			card._input(escape)
		else:
			card.stay_button.pressed.emit()
		check(not paused and not card.root_control.visible and destinations.is_empty(), "Stay dismisses without navigation")
		check(not Transition.present(chapter, number, PATHS[number - 1], true), "Dismissed card does not reopen")
		card.queue_free()
		await process_frame
	check(Transition.present(chapter, 3, PATHS[2], false), "Can display saved completion with access denied")
	var blocked := chapter.get_node(Transition.NAME)
	check(not blocked.next_button.visible and blocked.menu_button.visible, "Next unavailable until access confirmed")
	blocked.queue_free()
	await process_frame
	check(not paused, "Destroying owned modal releases pause")
	check(Transition.present(chapter, 12, "", false), "Final chapter can present")
	var final_card := chapter.get_node(Transition.NAME)
	final_card.navigation_requested.connect(func(path: String): destinations.append(path))
	final_card._process(1.0)
	final_card.menu_button.grab_focus()
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	final_card._input(enter)
	final_card.menu_button.pressed.emit()
	check(destinations == [Transition.MENU_PATH], "Keyboard chooses menu exactly once even with duplicate activation")
	for i in range(8):
		await process_frame
	check(not paused and is_instance_valid(current_scene) and current_scene.scene_file_path == Transition.MENU_PATH, "Final navigation loads main menu and unpauses")
	print("SPRINT19 TRANSITION RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
