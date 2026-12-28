extends SceneTree
const Giant := preload("res://scenes/npc/goliath.tscn")
const StoneTarget := preload("res://scripts/world/stone_target.gd")
const Interaction := preload("res://scripts/player/interaction.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var actor := Node3D.new()
	world.add_child(actor)
	var stranger := Node3D.new()
	world.add_child(stranger)
	var router := Interaction.new()
	actor.add_child(router)
	var stone := StoneTarget.new()
	stone.actor = actor
	world.add_child(stone)
	var events: Array[int] = []
	stone.activated.connect(func(): events.append(1))
	check(stone.is_in_group(Interaction.TARGET_GROUP), "Stone registers with the shared router")
	check(not stone.enabled and not stone.can_interact(actor), "Stone inactive until unlocked")
	stone.enabled = true
	check(not stone.can_interact(stranger), "Only David may collect")
	actor.position = Vector3(4,0,0)
	check(not stone.can_interact(actor), "Interaction rejects a distant player")
	actor.position = Vector3(1,0,0)
	check(router.nearest_target(actor) == stone, "Shared action router detects the enabled stone")
	paused = true
	check(not stone.interact(actor), "Paused scene cannot collect")
	paused = false
	check(stone.interaction_gesture() == &"pickup", "Stone uses existing pickup animation")
	check(stone.interact(actor) and stone.taken and not stone.visible and events.size() == 1, "Successful collection emits once and hides the pebble")
	check(not stone.interact(actor) and router.nearest_target(actor) == null and events.size() == 1, "Collected stone cannot be duplicated")
	var giant := Giant.instantiate()
	world.add_child(giant)
	check(not giant.defeated and giant.get_node("Warrior").get_child_count() > 25, "Original multi-part low-poly giant built")
	giant.defeat()
	check(giant.defeated and is_equal_approx(giant.get_node("Warrior").rotation.z, -PI * 0.5), "Defeat changes visible stance non-graphically")
	var fallen := giant.get_node("Warrior").transform as Transform3D
	giant.defeat()
	check(giant.get_node("Warrior").transform == fallen, "Defeat pose is idempotent")
	var already_defeated := Giant.instantiate()
	already_defeated.defeat()
	world.add_child(already_defeated)
	check(already_defeated.defeated and is_equal_approx(already_defeated.get_node("Warrior").rotation.z,-PI * 0.5), "Defeat before ready handled")
	world.free()
	print("GOLIATH AND STONES: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
