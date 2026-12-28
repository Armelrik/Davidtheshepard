extends SceneTree
const Presentation := preload("res://scripts/core/chapter_presentation.gd")
const Player := preload("res://scenes/player/player.tscn")
const Controls := preload("res://scripts/core/controls.gd")
const Pause := preload("res://scripts/ui/pause_menu.gd")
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
	Controls.install()
	var world := Node3D.new()
	root.add_child(world)
	var actor := Player.instantiate() as CharacterBody3D
	world.add_child(actor)
	actor.set_physics_process(false)
	check(not Presentation.install(world, actor, 1) and not world.has_node("ChapterIntro"), "Standalone chapter fixtures remain unaffected")
	current_scene = world
	check(not Presentation.install(world, actor, 0), "Invalid chapter rejected")
	check(Presentation.install(world, actor, 1), "Live chapter installs presentation")
	check(world.has_node("ChapterIntro") and world.has_node("EnvironmentAudio"), "Both presentation components attached")
	check(not Presentation.install(world, actor, 1), "Duplicate installation rejected")
	check(not paused, "Cinematic does not pause gameplay")
	var menu := Pause.new()
	menu.chapter = world
	world.add_child(menu)
	var original_mute := AudioServer.is_bus_mute(0)
	menu.request_pause()
	check(paused and menu.audio_button.visible, "Pause has explicit sound toggle")
	menu.audio_button.pressed.emit()
	check(AudioServer.is_bus_mute(0) != original_mute, "Mute toggle changes master audio state")
	check(menu.audio_button.text == ("Son : coupé" if not original_mute else "Son : activé"), "Mute state exposed as text")
	menu.request_restart()
	check(not menu.audio_button.visible, "Confirmation suppresses unrelated audio control")
	menu.cancel_restart()
	check(menu.audio_button.visible, "Sound control restores after cancellation")
	menu.audio_button.pressed.emit()
	check(AudioServer.is_bus_mute(0) == original_mute, "Second toggle restores original mute")
	for resolution in [Vector2(1280,720), Vector2(640,360), Vector2(568,320), Vector2(375,667)]:
		menu.root_control.set_anchors_preset(Control.PRESET_TOP_LEFT)
		menu.root_control.size = resolution
		menu._layout()
		for i in range(5): await process_frame
		check(Rect2(Vector2.ZERO, resolution).encloses(menu.panel.get_global_rect()), "Pause panel fits " + str(resolution))
		check(not menu.audio_button.get_global_rect().intersects(menu.restart_button.get_global_rect()), "Audio and restart distinct " + str(resolution))
	menu.resume()
	check(not paused, "Resume releases pause normally")
	current_scene = null
	world.free()
	AudioServer.set_bus_mute(0, original_mute)
	print("CHAPTER PRESENTATION RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
