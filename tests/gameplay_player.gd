extends SceneTree

const PlayerScene := preload("res://scenes/player/player.tscn")
const Controls := preload("res://scripts/core/controls.gd")

var checks := 0
var failures := 0
var calls := 0
var call_origin := Vector3.ZERO

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		push_error("FAIL: " + description)

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame

func add_static_box(parent: Node3D, size: Vector3, pos: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	var body := StaticBody3D.new()
	body.position = pos
	body.add_child(collision)
	parent.add_child(body)

func on_called(origin: Vector3) -> void:
	calls += 1
	call_origin = origin

func run() -> void:
	Controls.install()
	var world := Node3D.new()
	root.add_child(world)
	add_static_box(world, Vector3(15, 0.2, 15), Vector3(0, -0.1, 0))
	add_static_box(world, Vector3(12, 3, 0.4), Vector3(0, 1.5, -3.2))
	var player = PlayerScene.instantiate()
	player.position = Vector3(0, 0.1, 0)
	player.flock_called.connect(on_called)
	world.add_child(player)
	await frames(12)
	var rig = player.visual
	check(is_equal_approx(player.speed, 6.5), "Existing player speed preserved")
	check(player.is_on_floor(), "Player collides with floor")
	check(not rig.call_pulse.visible, "Call cue hidden initially")
	var idle_y: float = rig.body.position.y
	await frames(12)
	check(absf(rig.body.position.y - idle_y) > 0.0001, "Idle breathing changes body pose")
	check(absf(rig.left_leg.rotation.x) < 0.02 and absf(rig.right_leg.rotation.x) < 0.02, "Idle legs settled")

	Input.action_press("move_forward")
	var initial_pos: Vector3 = player.global_position
	await frames(12)
	check(player.global_position.z < initial_pos.z - 0.3, "Input moves player forward")
	check(absf(rig.left_leg.rotation.x - rig.right_leg.rotation.x) > 0.05, "Moving gait has opposed leg poses")

	# Action press runs on the actual physics input path, not through the signal directly.
	Input.action_press("call_flock")
	await frames(1)
	Input.action_release("call_flock")
	await frames(8)
	check(calls == 1, "One call signal for one press")
	check(call_origin.distance_to(player.global_position) < 2.0, "Call signal carries player's emission position")
	check(rig.call_pulse.visible and rig.call_pulse.scale.x > 0.45, "Call cue shows and expands")
	check(rig.left_arm.rotation.z < -0.8, "Call gesture raises arm")
	check(player.global_position.z < initial_pos.z - 1.0, "Call does not block movement")

	# Forward movement is now blocked by the wall. Idle weight follows actual speed.
	await frames(90)
	check(player.global_position.z > -3.2, "Wall is not crossed")
	check(absf(rig.left_leg.rotation.x) < 0.03 and absf(rig.right_leg.rotation.x) < 0.03, "Legs settle when blocked despite held input")
	check(not rig.call_pulse.visible, "Call cue expires")
	check(absf(rig.left_arm.rotation.z + 0.15) < 0.04, "Call arm recovers")

	Input.action_release("move_forward")
	Input.action_press("move_right")
	await frames(16)
	Input.action_release("move_right")
	check(player.global_position.x > 0.5, "Right movement preserved")
	check(absf(angle_difference(rig.rotation.y, -PI / 2.0)) < 0.2, "Visual turns toward new direction")
	await frames(40)
	check(absf(rig.left_leg.rotation.x) < 0.02 and absf(rig.right_leg.rotation.x) < 0.02, "Gait blends back to idle after stop")

	world.queue_free()
	await process_frame
	print("GAMEPLAY RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
