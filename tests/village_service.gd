extends SceneTree
# QST-06 integration fixture: actual map, player, action router, presenter and touch.
# No main chapter or checkpoint service is instantiated or written by this test.
const World := preload("res://scenes/world/world_map.tscn")
const Player := preload("res://scenes/player/player.tscn")
const Controls := preload("res://scripts/core/controls.gd")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Router := preload("res://scripts/player/interaction.gd")
const Touch := preload("res://scripts/ui/mobile_controls.gd")
const Service := preload("res://scripts/narrative/village_service.gd")
const OtherDialogue := preload("res://resources/dialogues/jesse_fr.tres")

var checks := 0
var failures := 0
var progress_events: Array[int] = []
var flock_calls := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame

func finish_dialogue(presenter: CanvasLayer) -> void:
	for i in range(8):
		if not presenter.is_active():
			return
		presenter.advance()

func press_action() -> void:
	Input.action_press("call_flock")
	await frames(2)
	Input.action_release("call_flock")
	await process_frame

func make_service(world: Node3D, actor: Node3D, presenter: CanvasLayer) -> Node3D:
	var service := Service.new()
	service.actor = actor
	service.presenter = presenter
	world.add_child(service)
	return service

func touch_tap(pos: Vector2, presenter: CanvasLayer) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 4
	event.position = pos
	event.pressed = true
	presenter._input(event)
	event.pressed = false
	presenter._input(event)

func run() -> void:
	Controls.install()
	root.size = Vector2i(1280,720)
	var world := Node3D.new()
	root.add_child(world)
	world.add_child(World.instantiate())
	var actor := Player.instantiate()
	actor.position = Vector3(0, 0.1, 25)
	world.add_child(actor)
	var presenter := Presenter.new()
	world.add_child(presenter)
	var touch := Touch.new()
	root.add_child(touch)
	touch.set_anchors_preset(Control.PRESET_TOP_LEFT)
	touch.size = Vector2(1280,720)
	var service := make_service(world, actor, presenter)
	service.progress_changed.connect(func(value: int): progress_events.append(value))
	actor.flock_called.connect(func(_origin: Vector3): flock_calls += 1)
	await frames(3)
	var requester: Node3D = service.requester
	var neighbor: Node3D = service.neighbor
	var router: Node3D = actor.interaction
	check(service.phase == Service.Phase.OFFER and service.status_text() == "", "Optional service is inactive in initial HUD")
	check(requester.is_in_group(Router.TARGET_GROUP) and neighbor.is_in_group(Router.TARGET_GROUP), "Both service targets opt into existing router")
	check(neighbor.basket.visible and not requester.basket.visible, "Basket is initially at neighbor")
	check(router.nearest_target(actor) == null, "Service does not intercept initial flock call")
	check(not requester.interact(actor), "Faraway direct interaction is rejected")
	# The actual path between the two positions has no static obstruction at body height.
	var query := PhysicsRayQueryParameters3D.create(requester.global_position + Vector3.UP, neighbor.global_position + Vector3.UP, 1)
	check(world.get_world_3d().direct_space_state.intersect_ray(query).is_empty(), "Direct walking route between service targets is clear on authored map")
	actor.global_position = neighbor.global_position + Vector3(0, 0.1, -1.5)
	await frames(3)
	check(router.nearest_target(actor) == null and not neighbor.interact(actor), "Cannot collect before accepting the request")
	actor.global_position = requester.global_position + Vector3(-1.5, 0.1, 0)
	await frames(3)
	check(router.nearest_target(actor) == requester and requester._prompt.visible, "Requester can be found through the existing router and prompt")
	var unrelated := Node3D.new()
	world.add_child(unrelated)
	unrelated.global_position = requester.global_position
	check(not requester.interact(unrelated), "Wrong actor cannot start service")
	unrelated.queue_free()
	paused = true
	check(not requester.interact(actor), "Other modal pause blocks service dialogue")
	paused = false
	await press_action()
	check(presenter.is_active() and presenter.current.dialogue_id == &"service_offer" and paused, "Actual player action opens service offer using dialogue presenter")
	check(service.phase == Service.Phase.OFFER and flock_calls == 0, "Opening offer does not accept or call flock")
	presenter.close_dialogue(false)
	check(not paused and service.phase == Service.Phase.OFFER and progress_events.is_empty(), "Closing offer early is a non-accept")
	await frames(25)
	touch.set_talk_available(is_instance_valid(router.nearest_target(actor)))
	touch.begin_touch(2, touch.button_centers().call_flock)
	await frames(2)
	touch.end_touch(2)
	check(touch._talk_available and presenter.is_active() and presenter.current.dialogue_id == &"service_offer", "Touch Parler action opens offer")
	await frames(3)
	for i in range(8):
		if not presenter.is_active():
			break
		touch_tap(presenter.continue_button.get_global_rect().get_center(), presenter)
	check(service.phase == Service.Phase.COLLECT and progress_events == [Service.Phase.COLLECT] and not paused, "Completing offer by touch starts service exactly once")
	check(service.status_text().contains("voisine") and service.target_hint(1).contains("Panier"), "Current optional task points to neighbor")
	await frames(25)
	check(router.request(actor) == Router.Result.TARGET and presenter.current.dialogue_id == &"service_reminder", "Requester repeats directions before basket collected")
	finish_dialogue(presenter)
	check(service.phase == Service.Phase.COLLECT and progress_events.size() == 1, "Reminder cannot advance service")
	check(presenter.open_dialogue(OtherDialogue), "Unrelated conversation can be opened between steps")
	finish_dialogue(presenter)
	check(service.phase == Service.Phase.COLLECT, "Unrelated dialogue completion has no effect")
	# Walk the real actor with the usual input actions rather than teleporting.
	var target := neighbor.global_position + Vector3(0, 0.1, -1.5)
	var movement := Vector2(target.x - actor.global_position.x, target.z - actor.global_position.z).normalized()
	Input.action_press("move_right", movement.x)
	Input.action_press("move_back", movement.y)
	for i in range(180):
		await physics_frame
		if actor.global_position.distance_to(target) < 0.35:
			break
	Input.action_release("move_right")
	Input.action_release("move_back")
	await frames(2)
	check(actor.global_position.distance_to(target) < 0.5, "Actual player input walks unobstructed to the neighbor")
	check(router.nearest_target(actor) == neighbor and neighbor._prompt.visible, "Neighbor is enabled only after offer")
	await press_action()
	check(presenter.current.dialogue_id == &"service_collect", "Actual player action opens collection conversation")
	presenter.advance()
	presenter.close_dialogue(false)
	check(service.phase == Service.Phase.COLLECT and neighbor.basket.visible, "Closing collection early leaves basket at neighbor")
	await frames(25)
	check(router.request(actor) == Router.Result.TARGET, "Collection can be retried")
	finish_dialogue(presenter)
	check(service.phase == Service.Phase.RETURN and not neighbor.basket.visible and not requester.basket.visible, "Basket is entrusted to player after collection dialogue")
	check(service.status_text().contains("potière") and progress_events.size() == 2, "Return direction and progress signal")
	check(not neighbor.interact(actor), "Basket cannot be collected again")
	actor.global_position = requester.global_position + Vector3(-1.5, 0.1, 0)
	await frames(25)
	check(router.request(actor) == Router.Result.TARGET and presenter.current.dialogue_id == &"service_return", "Return conversation requires coming back to requester")
	check(presenter.reference_label.visible and presenter.reference_label.text.contains("Luc 16:10") and presenter.reference_label.text.begins_with("Repère biblique (hors dialogue)"), "Biblical reference is outside imagined speech")
	presenter.close_dialogue(false)
	check(service.phase == Service.Phase.RETURN, "Cancel return preserves pending task")
	await frames(25)
	check(router.request(actor) == Router.Result.TARGET, "Return can be retried")
	finish_dialogue(presenter)
	check(service.phase == Service.Phase.COMPLETE and requester.basket.visible and not neighbor.basket.visible, "Basket is visibly returned after completed service")
	check(progress_events == [Service.Phase.COLLECT, Service.Phase.RETURN, Service.Phase.COMPLETE], "Three and only three ordered transitions")
	check(not requester.interact(actor) and router.nearest_target(actor) == null, "Completed service is idempotent and restores flock action")
	check(service.status_text().contains("panier rapporté") and not paused and flock_calls == 0, "Completion does not call flock or leave modal pause")
	service.queue_free()
	await frames(3)
	var replacement := make_service(world, actor, presenter)
	check(replacement.phase == Service.Phase.OFFER and replacement.neighbor.basket.visible, "New session resets optional service; no persistence")
	world.queue_free()
	touch.queue_free()
	await process_frame
	print("VILLAGE SERVICE RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
