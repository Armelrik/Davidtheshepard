extends SceneTree
const Touch := preload("res://scripts/ui/mobile_controls.gd")
const Controls := preload("res://scripts/core/controls.gd")
const CameraController := preload("res://scripts/player/camera_controller.gd")
var checks := 0
var failures := 0

func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + label)

func _initialize() -> void:
	call_deferred("run")

func drag(touch: Control, index: int, position: Vector2, relative: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = position
	event.relative = relative
	touch._input(event)

func run() -> void:
	Controls.install()
	var cam := CameraController.new()
	root.add_child(cam)
	var touch := Touch.new()
	root.add_child(touch)
	touch.set_anchors_preset(Control.PRESET_TOP_LEFT)
	touch.size = Vector2(1280,720)
	touch.camera = cam
	var center: Vector2 = touch.joystick_center()
	touch.begin_touch(1, center + Vector2(60,0))
	touch.begin_touch(2, Vector2(780,300))
	touch.begin_touch(3, Vector2(980,300))
	expect(touch.look_finger == 2 and touch.pinch_finger == 3, "two camera touches")
	expect(is_equal_approx(cam.requested_distance, cam.DEFAULT_DISTANCE), "no jump on pinch start")
	drag(touch, 3, Vector2(1028,300), Vector2(48,0))
	expect(cam.requested_distance < cam.DEFAULT_DISTANCE, "spread zooms in")
	expect(is_zero_approx(cam.requested_yaw), "pinch does not orbit")
	drag(touch, 2, Vector2(828,300), Vector2(48,0))
	expect(is_equal_approx(cam.requested_distance, cam.DEFAULT_DISTANCE), "closing zooms out")
	expect(Input.is_action_pressed("move_right"), "pinch preserves movement")
	touch.begin_touch(4, touch.button_centers().call_flock)
	expect(Input.is_action_pressed("call_flock") and touch.pinch_finger == 3, "action independent of pinch")
	touch.end_touch(4)
	touch.end_touch(2)
	expect(touch.look_finger == 3 and touch.pinch_finger == -1, "remaining finger promoted")
	drag(touch, 3, Vector2(1068,300), Vector2(40,0))
	expect(absf(cam.requested_yaw) > 0.1, "one finger orbit resumes")
	touch.begin_touch(5, Vector2(790,300))
	expect(touch.pinch_finger == 5, "new pinch works")
	touch.cancel_all()
	expect(touch.look_finger == -1 and touch.pinch_finger == -1 and touch.move_finger == -1, "cancel resets all fingers")
	expect(not Input.is_action_pressed("move_right") and not Input.is_action_pressed("call_flock"), "cancel releases inputs")
	touch.size = Vector2(640,360)
	touch.begin_touch(6, Vector2(390,150))
	touch.begin_touch(7, Vector2(490,150))
	cam.reset_view()
	drag(touch, 7, Vector2(514,150), Vector2(24,0))
	expect(is_equal_approx(cam.requested_distance, cam.DEFAULT_DISTANCE - 1.5), "pinch scales to compact viewport")
	touch.end_touch(7)
	expect(touch.look_finger == 6 and touch.pinch_finger == -1, "release secondary preserves orbit")
	touch.cancel_all()
	print("SPRINT17 MOBILE CAMERA: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
