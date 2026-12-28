extends SceneTree

const SaveService = preload("res://scripts/core/save_service.gd")
const State = preload("res://scripts/core/chapter_state.gd")
const Chapter = preload("res://scenes/world/chapter_one.tscn")
var checks := 0
var failures := 0
var path := "user://sprint3_integration_%d.json" % Time.get_ticks_usec()

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if ok: print("PASS: ", label)
	else:
		failures += 1
		push_error("FAIL: " + label)

func run() -> void:
	var service := SaveService.new(path)
	var ids := [0,1,2,3,4,5,6,7,8]
	check(service.save_checkpoint(State.Stage.WATER, ids), "seed isolated checkpoint")
	var game := Chapter.instantiate()
	game.checkpoint_path = path
	root.add_child(game)
	current_scene = game
	game._initialize_checkpoint()
	check(game.state.stage == State.Stage.WATER and game.recruited_count() == 9, "save and quest engine restore together")
	var menu = game.hud.pause_menu
	var cycle = game.get_node("WorldMap/Lighting")
	var phase: float = cycle.get_phase()
	menu.request_pause()
	for i in range(4): await process_frame
	check(paused and is_equal_approx(phase, cycle.get_phase()), "pause freezes day cycle")
	check(game.state.stage == State.Stage.WATER, "pause preserves quest")
	menu.request_restart()
	menu.cancel_restart()
	check(service.load_checkpoint().stage == State.Stage.WATER, "cancel restart preserves checkpoint")
	menu.resume()
	for i in range(3): await process_frame
	check(not paused and cycle.get_phase() > phase, "resume advances daylight")
	check(game.player.interaction != null and game.camera.has_method("orbit"), "interaction and orbit camera coexist")
	current_scene = null
	game.queue_free()
	await process_frame
	service.clear()
	print("SPRINT3 INTEGRATION RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
