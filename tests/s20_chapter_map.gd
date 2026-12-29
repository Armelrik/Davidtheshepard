extends SceneTree
const Menu := preload("res://scenes/ui/main_menu.tscn")
const Save := preload("res://scripts/core/save_service.gd")
const State := preload("res://scripts/core/chapter_state.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const CHECKPOINT := "user://test_s20_map_checkpoint.json"
const LEVELS := "user://test_s20_map_levels.json"
var checks := 0
var failures := 0
var requested: Array[String] = []

func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok: failures += 1

func run() -> void:
	var save := Save.new(CHECKPOINT)
	var progress := Progress.new(CHECKPOINT, LEVELS)
	save.clear()
	progress.clear()
	var menu := Menu.instantiate()
	menu.checkpoint_path = CHECKPOINT
	menu.progress_path = LEVELS
	menu.navigate_on_selection = false
	menu.chapter_requested.connect(func(path: String): requested.append(path))
	root.content_scale_size = Vector2i.ZERO
	root.size = Vector2i(1280,720)
	root.add_child(menu)
	for frame in range(10): await process_frame
	var map = menu.chapter_map
	check(map.buttons.size() == 12 and map.status_labels.size() == 12, "Twelve actual interactive journey nodes")
	check(map.selected == 1 and map.unlocked == [true,false,false,false,false,false,false,false,false,false,false,false], "Fresh game begins at chapter one")
	check(menu.continue_button.disabled and menu.new_button.visible, "Legacy continue requires a checkpoint, new game is available")
	check(not menu.select_level(2) and requested.is_empty(), "Locked chapter cannot launch")
	map.preview(5)
	check(map.selected == 5 and map.title_label.text.contains("Goliath") and map.status_labels[4].text == "Bloqué", "Locked preview explains its topic without launch")
	check(not FileAccess.file_exists(CHECKPOINT) and not FileAccess.file_exists(LEVELS), "Preview never changes saves")
	menu.new_button.pressed.emit()
	check(requested == [menu.PATHS[0]], "New game begins chapter one through original route")
	requested.clear()
	check(save.save_checkpoint(State.Stage.COMPLETE, range(10)), "Seed isolated chapter one completion")
	menu.refresh_checkpoint()
	check(map.selected == 2 and map.status_labels[0].text == "Fait" and map.status_labels[1].text == "Prêt", "Next open chapter selected and previous completion visible")
	check(not menu.level_two_button.disabled and menu.level_three_button.disabled, "Only next chapter opens")
	menu.level_two_button.pressed.emit()
	check(requested == [menu.PATHS[1]], "Second chapter button uses original navigation")
	requested.clear()
	check(progress.mark_two_complete() and progress.mark_three_complete() and progress.mark_four_complete(), "Seed previous chapters")
	menu.refresh_checkpoint()
	check(map.selected == 5 and map.status_labels[4].text == "Prêt", "Goliath chapter is selected when unlocked")
	check(progress.mark_five_complete(), "Seed Goliath completion")
	menu.refresh_checkpoint()
	check(map.selected == 6 and map.completed == [true,true,true,true,true,false,false,false,false,false,false,false], "Legacy five completed chapters unlock Jonathan")
	check(not menu.level_six_button.disabled and menu.level_seven_button.disabled and not menu.select_level(7), "Only Jonathan unlocks after Goliath")
	menu.level_six_button.pressed.emit()
	check(requested == [menu.PATHS[5]], "Jonathan button uses original navigation")
	requested.clear()
	check(progress.mark_six_complete(), "Seed Jonathan completion")
	menu.refresh_checkpoint()
	check(map.selected == 7 and not menu.level_seven_button.disabled, "Saül chapter unlocked after Jonathan")
	menu.level_seven_button.pressed.emit()
	check(requested == [menu.PATHS[6]], "Saül button uses original navigation")
	requested.clear()
	check(progress.mark_seven_complete(), "Seed mercy chapter completion")
	menu.refresh_checkpoint()
	check(map.selected == 8 and map.completed == [true,true,true,true,true,true,true,false,false,false,false,false], "Legacy seven chapters completed and only eight unlocked")
	check(not menu.level_eight_button.disabled and menu.level_nine_button.disabled and not menu.select_level(9), "Only chapter eight unlocked after mercy")
	menu.level_eight_button.pressed.emit()
	check(requested == [menu.PATHS[7]], "Royal chapter button navigates")
	requested.clear()
	check(progress.mark_eight_complete(), "Seed royal chapter completion")
	menu.refresh_checkpoint()
	check(map.selected == 9 and map.theme_label.text.contains("Bonté") and not menu.level_nine_button.disabled, "Mephibosheth unlocked")
	menu.level_nine_button.pressed.emit()
	check(requested == [menu.PATHS[8]], "Mephibosheth button navigates")
	requested.clear()
	check(progress.mark_nine_complete(), "Seed welcome completion")
	menu.refresh_checkpoint()
	check(map.selected == 10 and not menu.level_ten_button.disabled and menu.level_eleven_button.disabled, "Nathan unlocked only")
	menu.level_ten_button.pressed.emit()
	check(requested == [menu.PATHS[9]], "Nathan navigation")
	requested.clear()
	check(progress.mark_ten_complete(), "Nathan completed")
	menu.refresh_checkpoint()
	check(map.selected == 11 and not menu.level_eleven_button.disabled and menu.level_twelve_button.disabled, "Psalm unlocked only")
	menu.level_eleven_button.pressed.emit()
	check(requested == [menu.PATHS[10]], "Psalm navigation")
	requested.clear()
	check(progress.mark_eleven_complete(), "Psalm completed")
	menu.refresh_checkpoint()
	check(map.selected == 12 and not menu.level_twelve_button.disabled, "Solomon unlocked")
	menu.level_twelve_button.pressed.emit()
	check(requested == [menu.PATHS[11]], "Solomon navigation")
	requested.clear()
	check(progress.mark_twelve_complete(), "Seed finale completion")
	menu.refresh_checkpoint()
	check(map.selected == 12 and map.completed == [true,true,true,true,true,true,true,true,true,true,true,true] and menu.status.text.contains("douze chapitres sont terminés"), "All chapters replayable after finale")
	menu.level_three_button.grab_focus()
	await process_frame
	check(map.selected == 3 and map.title_label.text.contains("provisions"), "Keyboard focus reveals chapter title")
	menu.level_three_button.pressed.emit()
	check(requested == [menu.PATHS[2]], "An already completed chapter can be replayed")
	requested.clear()
	for resolution in [Vector2i(1280,720), Vector2i(640,360), Vector2i(568,320), Vector2i(375,667)]:
		root.size = resolution
		map.preview(12)
		for frame in range(8): await process_frame
		var viewport_rect := Rect2(Vector2.ZERO,menu.size)
		check(viewport_rect.encloses(menu._panel.get_global_rect()), "Complete journey fits resolution %s" % resolution)
		for index in range(12):
			var rect: Rect2 = map.buttons[index].get_global_rect()
			check(map.trail.get_global_rect().encloses(rect), "Node %d fits route at %s" % [index+1,resolution])
			check(map.trail.get_global_rect().encloses(map.status_labels[index].get_global_rect()), "State %d fits route at %s" % [index+1,resolution])
			for other in range(index + 1, 12):
				check(not rect.intersects(map.buttons[other].get_global_rect()) and not map.status_labels[index].get_global_rect().intersects(map.status_labels[other].get_global_rect()), "Nodes and status labels %d/%d do not overlap at %s" % [index+1,other+1,resolution])
		check(map._two_rows and map.buttons[11].size.x >= (44.0 if resolution.y >= 450 else 30.0), "Responsive chapter touch targets at %s" % resolution)
		check(not map.title_label.get_global_rect().intersects(map.theme_label.get_global_rect()), "Selected title and theme are separate at %s" % resolution)
		check(menu.new_button.size.y >= (44.0 if resolution.y >= 450 else 30.0), "New game still touch-accessible at %s" % resolution)
	menu.request_new_game()
	check(menu._confirming and not map.visible and menu.confirm_button.visible, "Restart confirmation hides journey")
	check(not menu.select_level(5) and requested.is_empty(), "No navigation while confirmation open")
	menu.cancel_new()
	check(map.visible and map.completed[4] and requested.is_empty(), "Cancel restores map and completion")
	for frame in range(60): await process_frame
	check(not map.is_processing(), "Journey pulse stops after its bounded animation")
	menu.request_new_game()
	check(menu.confirm_new() and requested == [menu.PATHS[0]], "Confirmation starts chapter one")
	check(not FileAccess.file_exists(CHECKPOINT) and not FileAccess.file_exists(LEVELS), "Original confirmed reset clears only isolated files")
	menu.refresh_checkpoint()
	check(map.completed == [false,false,false,false,false,false,false,false,false,false,false,false] and map.selected == 1, "Map reflects reset")
	# Longer "Bloqué" status labels must also fit a fresh game's route.
	for resolution in [Vector2i(1280,720), Vector2i(568,320), Vector2i(375,667)]:
		root.size = resolution
		map.preview(12)
		for frame in range(8): await process_frame
		check(Rect2(Vector2.ZERO,menu.size).encloses(menu._panel.get_global_rect()), "New game with locked stages fits at %s" % resolution)
		for index in range(12):
			var status_rect: Rect2 = map.status_labels[index].get_global_rect()
			check(map.trail.get_global_rect().encloses(status_rect), "Locked-state title fits journey at %s" % resolution)
			for other in range(index+1, 12):
				check(not status_rect.intersects(map.status_labels[other].get_global_rect()), "Locked-stage status text never overlaps")
	menu.free()
	await process_frame
	save.clear()
	progress.clear()
	print("SPRINT20 CHAPTER MAP RESULT: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
