extends SceneTree
const Save := preload("res://scripts/core/save_service.gd")
const State := preload("res://scripts/core/chapter_state.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const Eight := preload("res://scenes/world/chapter_eight.tscn")
const Interaction := preload("res://scripts/player/interaction.gd")
const CHECKPOINT := "user://test_s22_king_checkpoint.json"
const LEVELS := "user://test_s22_king_levels.json"
const GRAIN := 0
const WATER := 1
const MOVEMENT := ["move_left","move_right","move_forward","move_back"]
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func interact(game: Node3D,target: Node3D) -> void:
	game.player.global_position = target.global_position+Vector3(0,0.1,1.8)
	check(game.player.interaction.nearest_target(game.player) == target,"Router directs intended target: %s" % target.name)
	check(target.interact(game.player),"Interaction accepted: %s" % target.name)

func finish_dialogue(game: Node3D) -> void:
	for i in range(10):
		if not game.presenter.is_active():
			break
		game.presenter.advance()

func walk_to(game: Node3D,target: Node3D) -> bool:
	# CharacterBody3D movement only: no position assignment or quest calls.
	for frame in range(360):
		var difference: Vector3 = target.global_position-game.player.global_position
		if Vector2(difference.x,difference.z).length() < 2.45:
			break
		_set_action("move_left",difference.x < -0.75)
		_set_action("move_right",difference.x > 0.75)
		_set_action("move_forward",difference.z < -0.75)
		_set_action("move_back",difference.z > 0.75)
		await physics_frame
	for action in MOVEMENT:
		Input.action_release(action)
	return game.player.global_position.distance_to(target.global_position) <= Interaction.TARGET_RADIUS

func _set_action(action: String, on: bool) -> void:
	if on:
		Input.action_press(action)
	else:
		Input.action_release(action)

func conserved(game: Node3D) -> bool:
	for kind in [GRAIN,WATER]:
		if game.stock[kind]+game.inventory[kind]+game.delivered[kind] != game.NEED:
			return false
		if game.stock[kind] < 0 or game.inventory[kind] < 0 or game.delivered[kind] < 0:
			return false
	return game.bag_count() <= game.CAPACITY

func run() -> void:
	var save := Save.new(CHECKPOINT)
	var progress := Progress.new(CHECKPOINT,LEVELS)
	save.clear()
	progress.clear()
	check(not progress.unlocked(8),"No chapter eight on new profile")
	check(save.save_checkpoint(State.Stage.COMPLETE,range(10)), "Seed earlier checkpoint")
	check(progress.mark_two_complete() and progress.mark_three_complete() and progress.mark_four_complete() and progress.mark_five_complete() and progress.mark_six_complete(),"Seed chapters to six")
	check(not progress.unlocked(8) and not progress.mark_eight_complete(),"Chapter seven required")
	check(progress.mark_seven_complete() and progress.unlocked(8),"Chapter seven unlocks king")
	var game := Eight.instantiate()
	game.checkpoint_path = CHECKPOINT
	game.progress_path = LEVELS
	root.add_child(game)
	current_scene = game
	await process_frame
	check(game.elder.interaction_enabled and not game.grain_resident.interaction_enabled and not game.water_resident.interaction_enabled,"Recognition dialogue before needs")
	check(not game.grain_stock.enabled and not game.water_stock.enabled and not game.grain_site.enabled and not game.water_site.enabled,"All supply actions gated")
	check(await walk_to(game,game.elder),"Physical walk from entrance to elder")
	check(game.player.interaction.nearest_target(game.player) == game.elder and game.elder.interact(game.player),"Recognition available through router")
	game.presenter.close_dialogue(false)
	check(not paused and game.step == 0,"Cancelled recognition retains phase")
	interact(game,game.elder)
	finish_dialogue(game)
	check(game.step == 1 and game.grain_resident.interaction_enabled and game.water_resident.interaction_enabled,"Both needs available in any order")
	interact(game,game.water_resident)
	game.presenter.close_dialogue(false)
	check(not game.heard[WATER] and game.step == 1,"Cancelled resident dialogue not counted")
	interact(game,game.water_resident)
	finish_dialogue(game)
	check(game.heard[WATER] and not game.heard[GRAIN] and not game.water_stock.enabled,"Both conversations required")
	interact(game,game.grain_resident)
	finish_dialogue(game)
	check(game.step == 2 and game.grain_stock.enabled and game.water_stock.enabled,"Storage unlocks after listening")
	check(not game.grain_site.enabled and not game.water_site.enabled,"Cannot deliver empty bag")
	check(game.stock == [2,2] and game.inventory == [0,0] and game.delivered == [0,0],"Initial resources exact")
	check(not game.water_stock.interact(game.player),"No remote pickup")
	game.player.global_position = game.water_stock.global_position+Vector3(0,0.1,1.8)
	game.pause_menu.request_pause()
	check(paused and not game.water_stock.interact(game.player),"Paused pickup rejected")
	game.pause_menu.resume()
	interact(game,game.water_stock)
	check(game.inventory == [0,1] and game.stock == [2,1] and conserved(game),"One water moves from stock to inventory")
	check(not game.grain_site.enabled and game.water_site.enabled,"Wrong-kind delivery disabled")
	check(not game.water_stock.units[1].visible and game.carried[2].visible,"Stock and carried object visually reflect pickup")
	interact(game,game.grain_stock)
	check(game.inventory == [1,1] and game.bag_count() == game.CAPACITY and conserved(game),"Mixed load reaches bag capacity")
	check(not game.grain_stock.enabled and not game.water_stock.enabled,"Full bag stops both pickups")
	check(not game.grain_stock.interact(game.player),"Cannot overfill even at source")
	check(await walk_to(game,game.grain_site),"Physical walk carrying mixed supplies to grain table")
	check(game.player.interaction.nearest_target(game.player) == game.grain_site and game.grain_site.interact(game.player),"Deliver grain via proximity")
	check(game.delivered == [1,0] and game.inventory == [0,1] and conserved(game),"First delivery updates counts")
	check(game.grain_site.units[0].visible and not game.grain_site.units[1].visible,"Partial table visible")
	check(not game.grain_site.enabled and game.water_site.enabled,"Empty grain slot blocks duplicate delivery")
	interact(game,game.water_site)
	check(game.delivered == [1,1] and game.inventory == [0,0] and conserved(game),"Water delivered separately")
	check(game.water_site.units[0].visible and game.water_site.water_surface.visible,"Basin receives visible water")
	var water_height: float = game.water_site.water_surface.position.y
	interact(game,game.grain_stock)
	interact(game,game.water_stock)
	check(game.stock == [0,0] and game.inventory == [1,1] and conserved(game),"Both reserves exhausted without overspending")
	interact(game,game.water_site)
	check(game.delivered == [1,2] and game.water_site.water_surface.position.y > water_height,"Filled basin visibly restored")
	check(not game.water_site.enabled and not progress.chapter_eight_complete(),"One filled station not completion")
	interact(game,game.grain_site)
	check(game.delivered == [2,2] and game.step == 3 and game.bag_count() == 0 and conserved(game),"Both needs fulfilled, final conversation unlocked")
	check(game.grain_site.units[1].visible and game.water_site.units[1].visible and not game.grain_stock.enabled and not game.water_stock.enabled,"Complete station visuals and no duplicate resource creation")
	check(not progress.chapter_eight_complete() and not progress.unlocked(9),"No save before conclusion")
	interact(game,game.elder)
	game.presenter.close_dialogue(false)
	check(game.step == 3 and not progress.chapter_eight_complete(),"Cancelled conclusion cannot unlock")
	game.progress_path = "invalid"
	interact(game,game.elder)
	finish_dialogue(game)
	check(game.step == 3 and game.elder.interaction_enabled and not game.complete and not progress.chapter_eight_complete(),"Save failure retains retry path")
	game.progress_path = LEVELS
	interact(game,game.elder)
	finish_dialogue(game)
	await process_frame
	await process_frame
	check(game.step == 4 and game.complete and not game.marker.visible,"Chapter ends after conclusion")
	check(progress.chapter_eight_complete() and progress.unlocked(9),"Chapter eight completion persisted")
	var transition := game.get_node_or_null("ChapterTransition")
	check(is_instance_valid(transition) and transition.next_button.visible,"Achievement leads to chapter nine")
	current_scene = null
	game.free()
	check(not paused,"Disposal releases modal pause")
	# An unshown scene used for QA/captures must never write progression.
	progress.clear()
	var fixture := Eight.instantiate()
	fixture.checkpoint_path = CHECKPOINT
	fixture.progress_path = LEVELS
	root.add_child(fixture)
	await process_frame
	fixture._finish()
	check(fixture.complete and not progress.chapter_eight_complete() and not FileAccess.file_exists(LEVELS),"Noncurrent preview completion remains unsaved")
	fixture.free()
	save.clear()
	progress.clear()
	print("SPRINT22 KING RESULT: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
