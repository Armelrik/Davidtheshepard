extends SceneTree
const Chapter := preload("res://scenes/world/chapter_one.tscn")
const Service := preload("res://scripts/narrative/hospitality_service.gd")
const Interaction := preload("res://scripts/player/interaction.gd")
const Touch := preload("res://scripts/ui/mobile_controls.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok: failures += 1

func frames(count: int) -> void:
	for i in count: await physics_frame

func finish_dialogue(presenter: CanvasLayer) -> void:
	for i in range(8):
		if not presenter.is_active(): break
		presenter.advance()

func approach(actor: Node3D, at: Node3D) -> void:
	actor.global_position = at.global_position + Vector3(-1.3,0.1,0)

func clear_body_approach(actor: Node3D, target: Node3D) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(target.global_position + Vector3(-2.8,1,0), target.global_position + Vector3.UP, 1)
	return actor.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func run() -> void:
	var chapter := Chapter.instantiate()
	root.add_child(chapter)
	await frames(5)
	var service: Node3D = chapter.hospitality
	var actor: Node3D = chapter.player
	var presenter: CanvasLayer = chapter.dialogue_presenter
	var stage: int = chapter.state.stage
	var flock: int = chapter.recruited_count()
	var goal: Vector3 = chapter.current_goal()
	var basket: int = chapter.village_service.phase
	var garden: int = chapter.garden_service.phase
	check(service.phase == Service.Phase.OFFER and service.status_text().is_empty(), "Optional service initially silent")
	check(service.traveller.find_children("*","MeshInstance3D",true,false).size() > 0, "Original or existing licensed visitor has actual geometry")
	check(not ResourceLoader.exists("res://assets/models/quaternius/Villager.glb","PackedScene") or is_instance_valid(service.traveller._rigged), "Existing rigged traveller loads when model is available")
	check(service.find_children("*","CollisionObject3D",true,false).is_empty(), "No new collision bodies")
	check(clear_body_approach(actor,service.traveller) and clear_body_approach(actor,service.provisions), "Approach clear on actual map")
	check(actor.interaction.nearest_target(actor) == null, "Flock input at pen unchanged")
	check(not service.traveller.interact(actor), "No remote acceptance")
	approach(actor,service.provisions)
	await frames(3)
	check(not service.provisions.can_interact(actor) and service.provisions.bread.visible, "Cannot take bread before seeing need")
	approach(actor,service.traveller)
	await frames(3)
	check(actor.interaction.nearest_target(actor) == service.traveller, "Common router selects traveller")
	var alien := Node3D.new()
	chapter.add_child(alien)
	alien.global_position = actor.global_position
	check(not service.traveller.interact(alien), "Only assigned actor may interact")
	alien.free()
	paused = true
	check(not service.traveller.interact(actor), "Existing modal is respected")
	paused = false
	check(actor.interaction.request(actor) == Interaction.Result.TARGET and paused, "Actual interaction opens traveller dialogue")
	check(presenter.current.dialogue_id == Service.OFFER_ID and presenter.reference_label.text.contains("Psaume 145:8"), "Offer includes separate biblical reference")
	presenter.close_dialogue(false)
	check(not paused and service.phase == Service.Phase.OFFER, "Declining has no penalty and leaves optional task")
	await frames(22)
	check(actor.interaction.request(actor) == Interaction.Result.TARGET, "Optional conversation can be retried")
	finish_dialogue(presenter)
	check(service.phase == Service.Phase.FETCH and not paused and chapter.optional_goal_text().contains("pain"), "Reading offer enables task and hint")
	check(not service.traveller.can_interact(actor), "No delivery before pickup")
	approach(actor,service.provisions)
	await frames(22)
	check(actor.interaction.nearest_target(actor) == service.provisions and chapter.interaction_caption(service.provisions) == "Prendre", "Contextual pickup on desktop and mobile")
	check(actor.interaction.request(actor) == Interaction.Result.TARGET and not paused, "Bread physically picked up by action")
	check(service.phase == Service.Phase.SHARE and not service.provisions.bread.visible and not service.traveller.bread.visible, "Single portion now carried")
	check(not service.provisions.interact(actor), "Pickup cannot repeat")
	approach(actor,service.traveller)
	await frames(22)
	check(chapter.interaction_caption(service.traveller) == "Partager", "Contextual share caption")
	var touch := Touch.new()
	chapter.add_child(touch)
	touch.set_anchors_preset(Control.PRESET_TOP_LEFT)
	touch.size = Vector2(1280,720)
	chapter.touch_controls = touch
	await frames(2)
	touch.begin_touch(2,touch.button_centers().call_flock)
	await frames(2)
	touch.end_touch(2)
	check(presenter.is_active() and presenter.current.dialogue_id == Service.SHARE_ID and paused, "Actual mobile action opens sharing")
	check(presenter.reference_label.text.contains("Luc 10:25–37") and presenter.reference_label.text.contains("hors récit"), "Jesus reflection explicitly outside historical narrative")
	presenter.close_dialogue(false)
	check(service.phase == Service.Phase.SHARE and not service.traveller.bread.visible, "Closing before sharing leaves portion available")
	await frames(22)
	check(service.traveller.interact(actor), "Share can be retried")
	finish_dialogue(presenter)
	check(service.phase == Service.Phase.COMPLETE and service.traveller.bread.visible, "Completed welcome places bread with traveller")
	check(not service.traveller.interact(actor) and not service.provisions.interact(actor), "Completion cannot duplicate objects")
	check(chapter.state.stage == stage and chapter.current_goal() == goal and chapter.recruited_count() == flock, "No main quest or flock mutation")
	check(chapter.village_service.phase == basket and chapter.garden_service.phase == garden, "Other optional services independent")
	check(not paused and not presenter.is_active() and not chapter._checkpoint_active, "No save activation or lingering modal")
	chapter.queue_free()
	await process_frame
	print("SPRINT18 HOSPITALITY: %d checks, %d failures" % [checks,failures])
	quit(0 if failures == 0 else 1)
