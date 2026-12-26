extends SceneTree

const Chapter := preload("res://scenes/world/chapter_one.tscn")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if condition: print("PASS: ", description)
	else:
		failures += 1
		push_error("FAIL: " + description)

func frames(n: int) -> void:
	for i in range(n): await physics_frame

func run() -> void:
	var game = Chapter.instantiate()
	root.add_child(game)
	await frames(40)
	var camera = game.camera
	var focus: Vector3 = game.player.global_position + Vector3.UP * camera.FOCUS_HEIGHT
	check(camera.global_position.distance_to(focus) > 15.0, "Default camera follows David")
	check(camera.global_transform.basis.z.dot((camera.global_position - focus).normalized()) > 0.99, "Camera aims at David")
	var stopped: Vector3 = camera.global_position
	await frames(90)
	check(camera.global_position.distance_to(stopped) < 0.05, "Camera stabilizes at rest")
	camera.zoom(100)
	await frames(60)
	check(absf(camera.requested_distance-camera.MIN_DISTANCE) < 0.01 and camera.distance < 6.7, "Zoom respects minimum")
	camera.zoom(-100)
	await frames(60)
	check(absf(camera.requested_distance-camera.MAX_DISTANCE) < 0.01 and camera.distance > 21.8, "Zoom respects maximum")
	var mouse := InputEventMouseMotion.new()
	mouse.button_mask = MOUSE_BUTTON_MASK_RIGHT
	mouse.relative = Vector2(-PI / (2.0 * camera.orbit_sensitivity),0)
	camera._input(mouse)
	await frames(90)
	check(absf(angle_difference(camera.yaw, PI / 2)) < 0.02, "Mouse orbit rotates view 90 degrees")
	var start: Vector3 = game.player.global_position
	Input.action_press("move_forward")
	await frames(20)
	Input.action_release("move_forward")
	check(game.player.global_position.x < start.x - 0.5 and absf(game.player.global_position.z - start.z) < 0.25, "Movement follows camera orientation")
	camera.orbit(Vector2(0,-100000))
	check(camera.requested_elevation <= camera.MAX_ELEVATION, "Elevation clamped")
	var reset := InputEventKey.new()
	reset.keycode = KEY_C
	reset.pressed = true
	camera._input(reset)
	await frames(90)
	check(absf(camera.yaw) < 0.02 and absf(camera.distance-camera.DEFAULT_DISTANCE)<0.05, "C resets camera")
	# Place solid obstacle behind David across the desired camera sweep.
	focus = game.player.global_position + Vector3.UP * camera.FOCUS_HEIGHT
	var body := StaticBody3D.new()
	body.position = focus + Vector3(0,2,4)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(12,8,1)
	col.shape = shape
	body.add_child(col)
	game.add_child(body)
	await frames(8)
	check(camera.global_position.z < body.global_position.z - 0.5 and camera.global_position.distance_to(focus) < 6.0, "Camera retracts before wall")
	body.queue_free()
	await frames(90)
	check(camera.global_position.distance_to(focus) > 15.0, "Camera smoothly recovers after obstacle")
	check(game.state.stage == 0, "Camera does not change quest state")
	game.queue_free()
	await process_frame
	print("CAMERA RESULT: %d checks, %d failures" % [checks,failures])
	quit(0 if failures == 0 else 1)
