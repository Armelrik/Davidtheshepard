extends SceneTree
const Touch = preload("res://scripts/ui/mobile_controls.gd")
const Controls = preload("res://scripts/core/controls.gd")
const CameraController = preload("res://scripts/player/camera_controller.gd")
var failures := 0
var checks := 0

func expect(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + description)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	Controls.install()
	var cam := CameraController.new()
	root.add_child(cam)
	var touch := Touch.new()
	root.add_child(touch)
	touch.set_anchors_preset(Control.PRESET_TOP_LEFT)
	touch.size = Vector2(1280, 720)
	touch.camera = cam
	var center := touch.joystick_center()
	touch.begin_touch(1, center)
	touch.set_stick(center + Vector2(66, 0))
	expect(Input.get_action_strength("move_right") > 0.95, "joystick right")
	expect(not Input.is_action_pressed("move_left"), "opposite released")
	touch.set_stick(center + Vector2(-33, -33))
	expect(Input.is_action_pressed("move_left") and Input.is_action_pressed("move_forward"), "diagonal")
	expect(Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() <= 1.0, "bounded movement")
	var buttons := touch.button_centers()
	touch.begin_touch(2, buttons.call_flock)
	expect(Input.is_action_pressed("call_flock") and Input.is_action_pressed("move_left"), "multi-touch movement and call")
	touch.end_touch(2)
	expect(not Input.is_action_pressed("call_flock") and Input.is_action_pressed("move_left"), "independent release")
	touch.begin_touch(3, Vector2(900, 300))
	var drag := InputEventScreenDrag.new()
	drag.index = 3
	drag.relative = Vector2(100, 0)
	touch._input(drag)
	expect(absf(cam.requested_yaw) > 0.1, "camera drag")
	touch.begin_touch(4, buttons.reset_camera)
	expect(is_zero_approx(cam.requested_yaw), "camera reset")
	touch.end_touch(4)
	touch.begin_touch(5, buttons.zoom_in)
	expect(cam.requested_distance < cam.DEFAULT_DISTANCE, "zoom")
	touch.end_touch(5)
	touch.begin_touch(6, buttons.restart)
	expect(Input.is_action_pressed("restart"), "restart")
	touch.cancel_all()
	expect(not Input.is_action_pressed("restart") and not Input.is_action_pressed("move_left") and touch.look_finger == -1, "cancel")
	touch.begin_touch(7, center + Vector2(0, 60))
	touch.end_touch(7)
	expect(not Input.is_action_pressed("move_back"), "movement release")
	print("Mobile controls: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
