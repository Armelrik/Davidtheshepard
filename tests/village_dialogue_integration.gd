extends SceneTree
# QST-02: actual chapter routes the same gameplay action to optional conversations.
const Chapter := preload("res://scenes/world/chapter_one.tscn")
const MobileControls := preload("res://scripts/ui/mobile_controls.gd")
const Interaction := preload("res://scripts/player/interaction.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		failures += 1

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame

func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)

func run() -> void:
	var chapter := Chapter.instantiate()
	root.add_child(chapter)
	await frames(3)
	var actor: Node3D = chapter.player
	var presenter = chapter.dialogue_presenter
	var router = actor.interaction
	var jesse: Node3D = chapter.villagers[0]
	var artisan: Node3D = chapter.villagers[1]
	var stage: int = chapter.state.stage
	check(chapter.villagers.size() == 2, "Two optional authored NPCs")
	check(router.nearest_target(actor) == null, "No NPC intercepts initial flock call")
	check(jesse.dialogue_resource.speaker_name == "Isaï" and artisan.dialogue_resource.dialogue_id == &"artisan_greeting", "NPC identities differ")
	var touch := MobileControls.new()
	chapter.add_child(touch)
	chapter.touch_controls = touch
	await frames(2)
	check(not touch._talk_available, "Touch button remains Appeler at pen")
	actor.global_position = jesse.global_position + Vector3(-1.5, 0.1, 0.0)
	await frames(3)
	check(router.nearest_target(actor) == jesse and touch._talk_available, "Near Isaï action changes to Parler")
	Input.action_press("call_flock")
	await frames(2)
	Input.action_release("call_flock")
	await process_frame
	check(presenter.is_active() and paused and presenter.current.dialogue_id == &"jesse_greeting", "Actual gameplay action opens dialogue and pauses")
	check(chapter.state.stage == stage and chapter.recruited_count() == 0, "Conversation does not advance quest or recruit sheep")
	# Guard against the PauseMenu also handling a modal restart key.
	key(KEY_R, true)
	await process_frame
	await process_frame
	key(KEY_R, false)
	await process_frame
	check(presenter.is_active() and paused and not chapter.hud.pause_menu.overlay.visible, "Restart key cannot open second modal")
	presenter.close_dialogue(false)
	await frames(25)
	check(not paused and not presenter.is_active(), "Closing dialogue resumes chapter")
	actor.global_position = artisan.global_position + Vector3(1.0, 0.1, 0.0)
	await frames(2)
	check(router.nearest_target(actor) == artisan, "Artisan independently reachable")
	Input.action_press("call_flock")
	await frames(2)
	Input.action_release("call_flock")
	await process_frame
	check(presenter.is_active() and presenter.current.dialogue_id == &"artisan_greeting", "Second conversation opens")
	presenter.close_dialogue(false)
	await frames(25)
	actor.global_position = Vector3(0, 0.1, 25)
	await frames(3)
	check(router.nearest_target(actor) == null and not touch._talk_available, "Returning to the pen restores Appeler")
	chapter.queue_free()
	await process_frame
	print("VILLAGE DIALOGUE INTEGRATION RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
