extends SceneTree
const Challenge := preload("res://scripts/ui/sling_challenge.gd")
const Controls := preload("res://scripts/core/controls.gd")
var checks := 0
var failures := 0
var results: Array[bool] = []
var canceled := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + message)

func frames(n: int) -> void:
	for i in range(n):
		await process_frame

func key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	return event

func touch(index: int, pos: Vector2, pressed: bool) -> InputEventScreenTouch:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = pos
	event.pressed = pressed
	return event

func run() -> void:
	Controls.install()
	var challenge := Challenge.new()
	root.add_child(challenge)
	challenge.completed.connect(func(success: bool): results.append(success))
	challenge.cancelled.connect(func(): canceled += 1)
	await frames(2)
	check(not challenge.active and not challenge.overlay.visible and not paused, "initially closed")
	check(not challenge.attempt(), "closed attempt ignored")
	paused = true
	check(not challenge.open_challenge() and paused, "respects another modal")
	paused = false
	Input.action_press("move_forward")
	check(challenge.open_challenge() and paused and challenge.overlay.visible, "acquires modal pause")
	check(not Input.is_action_pressed("move_forward"), "clears active movement")
	check(not challenge.open_challenge(), "duplicate open rejected")
	check(challenge.attempts_used == 0, "fresh round")
	await frames(24)
	check(challenge.phase > 0.1 and paused, "timing meter advances while world paused")
	challenge.phase = 0.1
	check(challenge.attempt() and challenge.attempts_used == 1 and challenge.active, "first miss")
	check(results.is_empty() and paused, "first miss does not finish")
	challenge.phase = 0.9
	check(challenge.attempt() and challenge.attempts_used == 2, "second miss")
	challenge.phase = 0.1
	check(challenge.attempt() and challenge.attempts_used == 3 and not challenge.active, "third miss ends round")
	check(results == [false] and not paused, "failure signal and resume")
	check(not challenge.attempt() and results.size() == 1, "no fourth attempt")
	check(challenge.open_challenge() and challenge.attempts_used == 0, "fresh retry available")
	challenge.phase = 0.5
	check(challenge.attempt() and results == [false,true] and not paused, "center passes")
	check(challenge.open_challenge(), "can reopen for replay")
	challenge.cancel()
	check(canceled == 1 and not paused and results.size() == 2 and not challenge.overlay.visible, "cancel alone")
	challenge.cancel()
	check(canceled == 1, "duplicate cancel ignored")
	check(challenge.open_challenge(), "open keyboard sanity")
	challenge.phase = 0.5
	challenge._input(key(KEY_SPACE))
	check(challenge.attempts_used == 0, "opening press guard")
	challenge._guard = 0
	challenge._input(key(KEY_SPACE))
	check(results == [false,true,true], "Space hits timing zone")
	check(challenge.open_challenge(), "open touch round")
	await frames(3)
	challenge._guard = 0
	challenge.phase = 0.5
	var pos := challenge.attempt_button.get_global_rect().get_center()
	challenge._input(touch(10, pos, false))
	check(challenge.attempts_used == 0, "orphan touch release ignored")
	challenge._input(touch(10, pos, true))
	challenge._input(touch(10, pos, false))
	check(results == [false,true,true,true] and not paused, "touch press/release")
	check(challenge.open_challenge(), "open assisted rhythm")
	for logical_size in [Vector2(1280,720), Vector2(640,360), Vector2(375,667)]:
		challenge.root_control.set_anchors_preset(Control.PRESET_TOP_LEFT)
		challenge.root_control.size = logical_size
		challenge._layout()
		await frames(3)
		var bounds := Rect2(Vector2.ZERO, logical_size)
		check(bounds.encloses(challenge.panel.get_global_rect()), "challenge panel fits %s" % logical_size)
		check(challenge.attempt_button.size.y >= 44 and challenge.cancel_button.size.y >= 44, "touch targets at least 44 px %s" % logical_size)
	challenge.slow_button.pressed.emit()
	check(challenge.slow_mode and challenge.slow_button.text == "Rythme normal", "optional slower rhythm toggles")
	challenge._input(key(KEY_ESCAPE))
	check(canceled == 2 and not paused, "Escape cancellation")
	check(challenge.open_challenge(), "open teardown fixture")
	challenge.queue_free()
	await frames(2)
	check(not paused, "scene removal releases owned pause")
	print("SLING CHALLENGE RESULT: ", checks, " checks, ", failures, " failures")
	quit(1 if failures else 0)
