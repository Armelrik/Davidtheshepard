extends SceneTree
# S12: successful interactions face the target, independent of modal pause.
const Player := preload("res://scenes/player/player.tscn")
const NPC := preload("res://scenes/npc/villager.tscn")
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Data := preload("res://resources/dialogues/jesse_fr.tres")
const Pickup := preload("res://scripts/world/story_pickup.gd")
const Controls := preload("res://scripts/core/controls.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, description: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + description)
	if not ok:
		failures += 1

func run() -> void:
	Controls.install()
	var world := Node3D.new()
	root.add_child(world)
	var actor := Player.instantiate()
	world.add_child(actor)
	actor.set_physics_process(false)
	var presenter := Presenter.new()
	world.add_child(presenter)
	var npc := NPC.instantiate()
	npc.dialogue_resource = Data
	npc.actor = actor
	npc.presenter = presenter
	npc.position = Vector3(2, 0, 0)
	world.add_child(npc)
	var original: Transform3D = actor.global_transform
	actor.visual.rotation.y = PI
	check(actor.interaction.request(actor) == 2, "Accept dialogue through existing router")
	check(paused and presenter.is_active(), "Dialogues still own pause")
	check(absf(angle_difference(actor.visual.rotation.y, -PI / 2.0)) < 0.001, "David faces partner even when modal pauses tree")
	check(actor.global_transform.is_equal_approx(original), "Root transform and physics remain unchanged")
	presenter.close_dialogue(false)
	npc.free()
	actor.interaction._remaining = 0.0
	var pickup := Pickup.new()
	pickup.actor = actor
	pickup.enabled = true
	pickup.position = Vector3(-2, 0, 0)
	world.add_child(pickup)
	check(actor.interaction.request(actor) == 2 and pickup.taken, "Existing pickup still succeeds")
	check(absf(angle_difference(actor.visual.rotation.y, PI / 2.0)) < 0.001, "David faces collected item")
	check(actor.visual.model_driver.current_clip() == &"PickUp_Table", "Existing pickup animation is preserved")
	check(actor.global_transform.is_equal_approx(original), "Pickup does not move the root")
	actor.interaction._remaining = 0.0
	actor.visual.rotation.y = 0.42
	check(actor.interaction.request(actor) == 1, "Consumed pickup falls back to flock")
	check(is_equal_approx(actor.visual.rotation.y, 0.42), "No turning for unsuccessful target interaction")
	world.free()
	print("INTERACTION FACING RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
