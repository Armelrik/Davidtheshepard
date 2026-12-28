extends SceneTree
const Menu := preload("res://scenes/ui/main_menu.tscn")
var checks := 0
var failures := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func run() -> void:
	for resolution in [Vector2i(1280,720), Vector2i(640,360), Vector2i(568,320), Vector2i(375,667)]:
		root.content_scale_size = Vector2i.ZERO
		root.size = resolution
		var menu := Menu.instantiate()
		menu.navigate_on_selection = false
		menu.checkpoint_path = "user://test_s11_ui_only_checkpoint.json"
		menu.progress_path = "user://test_s11_ui_only_progress.json"
		root.add_child(menu)
		for frame in range(10):
			await process_frame
		var panel: PanelContainer = menu._panel
		var panel_rect := panel.get_global_rect()
		var viewport_rect := Rect2(Vector2.ZERO, menu.size)
		check(viewport_rect.encloses(panel_rect), "All menu controls fit %s, panel %s, viewport %s" % [resolution, panel_rect, menu.size])
		check(menu.new_button.size.y >= (44.0 if resolution.y >= 450 else 30.0), "Usable buttons on %s" % [resolution])
		check(menu.level_five_button.disabled and menu.new_button.visible, "Progress gating unaffected on %s" % [resolution])
		menu.free()
		await process_frame
	print("SPRINT11 MENU LAYOUT: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
