extends SceneTree

const Menu := preload("res://scenes/ui/main_menu.tscn")
const Backdrop := preload("res://scripts/ui/menu_landscape.gd")
var checks := 0
var failures := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok: failures += 1
func run() -> void:
	root.content_scale_size = Vector2i.ZERO
	root.size = Vector2i(1280,720)
	var menu := Menu.instantiate()
	menu.navigate_on_selection = false
	menu.checkpoint_path = "user://test_s16_menu_no_checkpoint.json"
	menu.progress_path = "user://test_s16_menu_no_progress.json"
	root.add_child(menu)
	for frame in range(8): await process_frame
	var art: TextureRect = menu.landscape
	check(art.stage.own_world_3d and art.stage.world_3d != root.world_3d, "Backdrop uses an isolated 3D world")
	check(art.stage.size == Backdrop.RENDER_SIZE and art.camera.current, "Bounded independent render and active camera")
	check(art.stage.render_target_update_mode in [SubViewport.UPDATE_DISABLED, SubViewport.UPDATE_ONCE], "No continuous render loop")
	check(art.mouse_filter == Control.MOUSE_FILTER_IGNORE and art.stage.gui_disable_input, "Scenery never handles game input")
	check(art.scenery.find_children("*", "PhysicsBody3D", true, false).is_empty(), "No physics bodies in menu scene")
	var menu_env: WorldEnvironment = art.scenery.find_children("*", "WorldEnvironment", true, false)[0]
	var menu_sun: DirectionalLight3D = art.scenery.find_children("*", "DirectionalLight3D", true, false)[0]
	check(menu_env.environment.ambient_light_energy + menu_sun.light_energy <= 1.2, "Menu lighting budget remains restrained")
	check(art.scenery.find_children("*", "MeshInstance3D", true, false).size() >= 30, "Actual 3D vignette contains landscape and flock")
	check(menu._panel.position.x + menu._center.position.x > menu.size.x * 0.48, "Wide layout leaves landscape visible at left")
	check(Rect2(Vector2.ZERO,menu.size).encloses(menu._panel.get_global_rect()), "Wide controls fit")
	root.size = Vector2i(640,360)
	for frame in range(8): await process_frame
	check(menu._center.anchor_left == 0.0 and Rect2(Vector2.ZERO,menu.size).encloses(menu._panel.get_global_rect()), "Compact layout centers without clipping")
	check(menu.new_button.visible and menu.level_five_button.disabled, "Progress gates unaffected")
	menu.free()
	await process_frame
	check(not is_instance_valid(art), "Closing menu frees backdrop")
	print("MENU LANDSCAPE RESULT: %d checks, %d failures" % [checks,failures])
	quit(0 if failures == 0 else 1)
