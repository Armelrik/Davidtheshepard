extends SceneTree
const Cinematic := preload("res://scripts/ui/chapter_cinematic.gd")
const Presentation := preload("res://scripts/core/chapter_presentation.gd")
const Player := preload("res://scenes/player/player.tscn")
const FollowCamera := preload("res://scripts/player/camera_controller.gd")
const Controls := preload("res://scripts/core/controls.gd")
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
	for number in range(1, 13):
		var world := Node3D.new()
		root.add_child(world)
		var actor := Player.instantiate() as CharacterBody3D
		world.add_child(actor)
		actor.set_physics_process(false)
		var camera := FollowCamera.new()
		world.add_child(camera)
		camera.position = Vector3(3, 5, 10)
		camera.look_at(Vector3.ZERO)
		camera.make_current()
		camera.orbit(Vector2(50, 20))
		var original_transform := camera.global_transform
		var original_yaw := camera.requested_yaw
		var hud := CanvasLayer.new()
		world.add_child(hud)
		var hidden_hud := CanvasLayer.new()
		world.add_child(hidden_hud)
		hidden_hud.hide()
		var standalone := Cinematic.new()
		check(not standalone.configure(world, camera, 0), "Invalid chapter rejected")
		standalone.free()
		current_scene = world
		check(Presentation.install(world, actor, number), "Presentation installs chapter %d" % number)
		var intro := world.get_node("ChapterIntro")
		var cinema := world.get_node("ChapterCinematic")
		check(not paused and camera.current and not cinema.is_active() and is_instance_valid(intro.preview_button), "Opt-in does not interrupt gameplay")
		intro.set_process(false)
		intro._process(0.65)
		for res in [Vector2i(1280,720), Vector2i(568,320), Vector2i(375,667)]:
			root.content_scale_size = Vector2i.ZERO
			root.size = res
			for i in range(4): await process_frame
			check(Rect2(Vector2.ZERO, Vector2(res)).encloses(intro.panel.get_global_rect()) and intro.panel.get_global_rect().encloses(intro.preview_button.get_global_rect()), "Invitation fits %s" % res)
		paused = true
		check(not cinema.start() and paused, "Refuses an already paused world")
		paused = false
		Input.action_press("move_forward")
		if number == 1:
			var key := InputEventKey.new()
			key.keycode = KEY_V
			key.pressed = true
			intro._input(key)
		elif number == 2:
			var press := InputEventScreenTouch.new()
			press.index = 3
			press.pressed = true
			press.position = intro.preview_button.get_global_rect().get_center()
			intro._input(press)
			press.pressed = false
			intro._input(press)
		else:
			intro.preview_button.pressed.emit()
		check(paused and cinema.is_active() and cinema.cinematic_camera.current, "Explicit invitation starts separate camera and pause")
		check(not hud.visible and not hidden_hud.visible and not Input.is_action_pressed("move_forward"), "HUD and active controls safely cleared")
		check(not cinema.start(), "Duplicate cinematic rejected")
		cinema.set_process(false)
		var camera_position: Vector3 = cinema.cinematic_camera.global_position
		cinema._process(Cinematic.DURATION * 0.5)
		check(not cinema.cinematic_camera.global_position.is_equal_approx(camera_position), "Authored camera moves over existing world")
		for res in [Vector2i(1280,720), Vector2i(568,320), Vector2i(375,667)]:
			root.size = res
			for i in range(4): await process_frame
			check(Rect2(Vector2.ZERO, Vector2(res)).encloses(cinema.skip_button.get_global_rect()), "Skip fits %s" % res)
		if number == 1:
			var key := InputEventKey.new()
			key.keycode = KEY_ESCAPE
			key.pressed = true
			cinema._input(key)
		elif number == 2:
			var press := InputEventScreenTouch.new()
			press.index = 1
			press.pressed = true
			press.position = cinema.skip_button.get_global_rect().get_center()
			cinema._input(press)
			press.pressed = false
			cinema._input(press)
		else:
			cinema._process(Cinematic.DURATION)
		check(not paused and not cinema.is_active() and camera.current, "Skip or natural finish restores play")
		check(camera.global_transform.is_equal_approx(original_transform) and is_equal_approx(camera.requested_yaw, original_yaw), "Follow camera transform and orbit remain unchanged")
		check(hud.visible and not hidden_hud.visible and not Input.is_action_pressed("move_forward"), "Previous HUD visibility and safe input restored")
		cinema.finish()
		check(not paused, "Double finish idempotent")
		if number == 12:
			check(cinema.start(), "Scene-removal ownership fixture active")
			current_scene = null
			world.free()
			check(not paused, "Scene removal releases owned pause")
		else:
			current_scene = null
			world.free()
		await process_frame
	print("SPRINT20 CINEMATIC RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
