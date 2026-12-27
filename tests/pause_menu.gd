extends SceneTree
const Chapter = preload("res://scenes/world/chapter_one.tscn")
const Touch = preload("res://scripts/ui/mobile_controls.gd")
const Pause = preload("res://scripts/ui/pause_menu.gd")
var checks := 0
var failures := 0

class RestartFixture extends Node:
	var count := 0
	func restart_chapter() -> bool:
		count += 1
		return true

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

func key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	return event

func run() -> void:
	var chapter := Chapter.instantiate()
	root.add_child(chapter)
	await frames(3)
	var menu = chapter.hud.pause_menu
	check(not paused and not menu.overlay.visible, "initial game not paused")
	var touch := Touch.new()
	root.add_child(touch)
	touch.set_anchors_preset(Control.PRESET_TOP_LEFT)
	touch.size = Vector2(1280,720)
	touch.begin_touch(1, touch.joystick_center() + Vector2(45,0))
	check(Input.is_action_pressed("move_right"), "joystick pressed before pause")
	menu._input(key(KEY_P))
	check(paused and menu.overlay.visible and menu.resume_button.visible, "P opens pause")
	check(touch.move_finger == -1 and not Input.is_action_pressed("move_right"), "pause clears active finger and direction")
	var original: Vector3 = chapter.player.global_position
	await frames(6)
	check(chapter.player.global_position.is_equal_approx(original), "world movement frozen")
	touch.begin_touch(2, touch.joystick_center() + Vector2(45,0))
	check(not Input.is_action_pressed("move_right"), "touch ignored while paused")
	menu._input(key(KEY_ESCAPE))
	check(not paused and not menu.overlay.visible, "Escape resumes")
	check(not Input.is_action_pressed("move_right"), "no stuck movement after resume")
	menu._input(key(KEY_R))
	check(paused and menu.confirm_restart_button.visible, "R opens confirmation before restart")
	menu._input(key(KEY_ESCAPE))
	check(paused and menu.resume_button.visible and not menu.confirm_restart_button.visible, "Escape cancels restart without resuming")
	menu.resume_button.pressed.emit()
	check(not paused and not menu.overlay.visible, "resume button works")
	touch.begin_touch(3, touch.button_centers().restart)
	check(paused and menu.confirm_restart_button.visible and not Input.is_action_pressed("restart"), "touch restart also requires confirmation")
	menu.cancel_restart_button.pressed.emit()
	check(paused and not menu.confirm_restart_button.visible, "cancel restart button keeps pause")
	menu.resume_button.pressed.emit()
	var e := InputEventScreenTouch.new()
	e.index = 4
	e.pressed = true
	e.position = Pause.pause_rect(menu.root_control.size).get_center()
	menu._input(e)
	check(paused, "touch Pause opens overlay")
	menu.resume()
	var fixture := RestartFixture.new()
	root.add_child(fixture)
	menu.chapter = fixture
	menu.request_restart_from_game()
	menu.confirm_restart_button.pressed.emit()
	await frames(2)
	check(fixture.count == 1 and not paused, "confirmed restart delegates exactly once")
	menu.confirm_restart_button.pressed.emit()
	await frames(2)
	check(fixture.count == 1, "duplicate confirmation ignored")
	# Layout at two logical sizes, no pixel-render claims.
	for logical_size in [Vector2(1280,720), Vector2(640,360)]:
		chapter.hud.root.set_anchors_preset(Control.PRESET_TOP_LEFT)
		chapter.hud.root.size = logical_size
		menu.root_control.set_anchors_preset(Control.PRESET_TOP_LEFT)
		menu.root_control.size = logical_size
		touch.size = logical_size
		chapter.hud._layout()
		menu._layout()
		await frames(3)
		check(not chapter.hud.top.get_rect().intersects(chapter.hud.stats.get_rect()), "HUD panels distinct at %s" % logical_size)
		check(not menu.open_button.get_rect().intersects(chapter.hud.stats.get_rect()), "Pause clear of counter at %s" % logical_size)
		check(Rect2(Vector2.ZERO, logical_size).has_point(touch.joystick_center()), "joystick inside viewport at %s" % logical_size)
	menu.request_pause()
	chapter.queue_free()
	touch.queue_free()
	fixture.queue_free()
	await frames(2)
	check(not paused, "removed pause menu releases owned pause")
	print("PAUSE MENU RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
