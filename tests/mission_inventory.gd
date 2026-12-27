extends SceneTree
const Inventory := preload("res://scripts/core/mission_inventory.gd")
const HUD := preload("res://scripts/ui/inventory_hud.gd")
const Three := preload("res://scenes/world/chapter_three.tscn")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func interact(game: Node3D, index: int, finish := true) -> void:
	var target: Node3D = game.targets[index]
	game.player.global_position = target.global_position + Vector3(0,0.1,1)
	check(target.interact(game.player), "Interaction %d" % index)
	if game.presenter.is_active():
		if finish:
			for i in range(10):
				if not game.presenter.is_active(): break
				game.presenter.advance()
			check(not game.presenter.is_active(), "Complete dialogue %d" % index)
		else:
			game.presenter.close_dialogue(false)

func run() -> void:
	var state := Inventory.new()
	var events: Array = []
	state.changed.connect(func(id: StringName, quantity: int): events.append([id,quantity]))
	check(state.count(&"provisions") == 0 and not state.has_item(&"lyre"), "Inventory initially empty")
	check(not state.add_item(&"unknown") and not state.remove_item(&"lyre") and events.is_empty(), "Unknown/unheld item rejected silently")
	check(state.add_item(&"provisions") and state.has_item(&"provisions"), "Item granted")
	check(not state.add_item(&"provisions") and state.count(&"provisions") == 1, "Unique quest item")
	check(state.add_item(&"lyre") and state.count(&"lyre") == 1, "Independent lyre slot")
	check(state.remove_item(&"provisions") and not state.has_item(&"provisions") and state.has_item(&"lyre"), "Remove only requested item")
	check(not state.remove_item(&"provisions"), "Repeated removal rejected")
	check(events == [[&"provisions",1],[&"lyre",1],[&"provisions",0]], "Only mutations emit signals")
	var hud := HUD.new()
	hud.configure(state, &"lyre")
	root.add_child(hud)
	check("Lyre × 1" in hud.label.text and hud.mouse_filter == Control.MOUSE_FILTER_IGNORE and hud.label.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Lyre HUD configured and noninteractive")
	check(state.remove_item(&"lyre") and "déposée" in hud.label.text, "Lyre state change updates HUD")
	hud.free()
	var game := Three.instantiate()
	root.add_child(game)
	await process_frame
	check(not game.carrying and game.inventory.count(&"provisions") == 0, "Chapter three inventory starts empty")
	check("à prendre" in game.inventory_hud.label.text and not game.bag.visible, "Initial objective indicator")
	game.player.global_position = game.pickup.global_position + Vector3(0,0.1,1)
	check(not game.pickup.interact(game.player) and game.inventory.count(&"provisions") == 0, "No pickup out of order")
	interact(game,0)
	interact(game,1)
	check(game.inventory.count(&"provisions") == 1 and game.carrying and game.bag.visible, "Provisions held and visibly carried")
	check("× 1" in game.inventory_hud.label.text, "HUD displays held item")
	check(not game.pickup.interact(game.player) and game.inventory.count(&"provisions") == 1, "Repeated pickup rejected")
	interact(game,2,false)
	check(not game.complete and game.inventory.has_item(&"provisions") and game.carrying and game.bag.visible, "Aborted dialogue keeps provisions")
	interact(game,2)
	check(game.complete and not game.carrying and not game.bag.visible and not game.inventory.has_item(&"provisions"), "Completed dialogue delivers provisions")
	check("livrées" in game.inventory_hud.label.text, "HUD displays delivery")
	game.free()
	var replay := Three.instantiate()
	root.add_child(replay)
	check(replay.inventory.count(&"provisions") == 0 and not replay.carrying and "à prendre" in replay.inventory_hud.label.text, "Replayed chapter resets inventory")
	replay.free()
	print("MISSION INVENTORY: ", checks, " checks, ", failures," failures")
	quit(1 if failures else 0)
