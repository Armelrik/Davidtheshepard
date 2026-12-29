extends SceneTree
## Capture the actual chapter in a graphical Godot session, not a mockup.
## Usage: godot --path . --script res://tools/capture_art.gd -- /absolute/output

const Chapter = preload("res://scenes/world/chapter_one.tscn")
const Transition := preload("res://scripts/ui/chapter_transition.gd")
const Cinematic := preload("res://scripts/ui/chapter_cinematic.gd")
const Save := preload("res://scripts/core/save_service.gd")
const Progress := preload("res://scripts/core/level_progress.gd")
const State := preload("res://scripts/core/chapter_state.gd")

var _output_directory: String
var _chapter: Node3D
var _camera: Camera3D
var _capture_failed := false

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Art capture requires a graphical renderer.")
		quit(1)
		return
	var args := OS.get_cmdline_user_args()
	_output_directory = args[0] if not args.is_empty() else ProjectSettings.globalize_path("user://art-captures")
	if DirAccess.make_dir_recursive_absolute(_output_directory) != OK:
		push_error("Cannot create capture directory.")
		quit(1)
		return
	root.size = Vector2i(1280, 720)
	_chapter = Chapter.instantiate()
	root.add_child(_chapter)
	# Intentionally not current_scene: capture cannot read or overwrite gameplay saves.
	for frame in range(12):
		await physics_frame
	_camera = _chapter.camera
	_camera.set_physics_process(false)
	var player: Node3D = _chapter.player
	var sheep: Node3D = _chapter.sheep[0]
	await _view("01_gameplay", player.global_position + Vector3(0, 10.5, 14), player.global_position + Vector3.UP, 52.0)
	var intro := preload("res://scripts/ui/chapter_intro.gd").new()
	if intro.configure(1):
		_chapter.add_child(intro)
		await create_timer(0.8).timeout
		await _capture_frame("26_intro_chapitre")
		intro.skip()
	else:
		intro.free()
		_capture_failed = true
	_chapter.hud.pause_menu.request_pause()
	await _capture_frame("27_pause_son")
	_chapter.hud.pause_menu.resume()
	# Preview only, set current after the initial deferred chapter setup.
	var cinema := Cinematic.new()
	if cinema.configure(_chapter, _camera, 1):
		_chapter.add_child(cinema)
		current_scene = _chapter
		if cinema.start():
			cinema.set_process(false)
			cinema._process(2.5)
			await _capture_frame("46_panorama_chapitre")
			cinema.finish()
		else:
			push_error("Cannot begin chapter cinematic")
			_capture_failed = true
		current_scene = null
		cinema.free()
	else:
		cinema.free()
		_capture_failed = true
	# Show the compact objective in the first chapter. Snapshot has no persistence.
	var initial_position := player.global_position
	_chapter.state.restore_stage(1)
	_chapter.refresh_hud()
	_chapter.player.global_position = _chapter.current_goal() + Vector3(0,0.1,5)
	_chapter.set_physics_process(false)
	var goal: Vector3 = _chapter.current_goal()
	await _view("21_objective_pasture", goal + Vector3(4,7,10), goal + Vector3.UP, 48.0)
	_chapter.state.restore_stage(0)
	_chapter.refresh_hud()
	_chapter.player.global_position = initial_position
	_chapter.process_mode = Node.PROCESS_MODE_DISABLED
	_chapter.hud.hide()
	_chapter.hud.pause_menu.hide()
	_chapter.beacon.hide()
	_chapter.journal.hide()
	var visual: Node3D = player.get_node("Visual")
	visual.rotation.y = 0.0
	await _view("02_david", player.global_position + Vector3(2.6, 1.9, -4.5), player.global_position + Vector3.UP * 0.9, 29.0)
	var flock_visual: Node3D = sheep.visual
	flock_visual.rotation.y = 0.0
	await _view("03_brebis", sheep.global_position + Vector3(1.7, 1.3, -2.7), sheep.global_position + Vector3.UP * 0.6, 30.0)
	flock_visual.acknowledge_call()
	flock_visual.update_pose(0.25, 0.0, true)
	await _view("38_brebis_attention", sheep.global_position + Vector3(1.7, 1.3, -2.7), sheep.global_position + Vector3.UP * 0.6, 30.0)
	flock_visual.update_pose(2.0, 0.0, false)
	await _view("23_troupeau", sheep.global_position + Vector3(5, 5, -7), sheep.global_position + Vector3.UP * 0.6, 56.0)
	await _view("04_paysage", Vector3(9, 14, 33), Vector3(-7, 1, -24), 66.0)
	var meadow: Node3D = _chapter.get_node("WorldMap/LandscapeDetail/CalcareousMeadow")
	var patch: Vector2 = meadow.centers[0]
	var meadow_at := Vector3(patch.x, 0, patch.y)
	await _view("36_prairie_fleurie", meadow_at + Vector3(3.4,2.1,4.0), meadow_at + Vector3.UP*0.2, 42.0)
	# Preview of the new explorable village and an actual optional conversation.
	await _view("05_village", Vector3(7, 15, 12), Vector3(25, 1.8, 25), 55.0)
	var house: Node3D = _chapter.get_node("WorldMap/Landmarks/BethlehemHamlet/TerraceHouse")
	var facade := house.global_position + Vector3(0,1.4,-2.1)
	await _view("37_facade_bethleem", facade + Vector3(-3.3,1.9,-5.5), facade, 43.0)
	await _view("28_village_quotidien", Vector3(15, 8, 39), Vector3(18.2, 3.65, 32.4), 35.0)
	await _view("29_marche", Vector3(23, 3.8, 20.5), Vector3(25.5, 0.9, 17.0), 33.0)
	await _view("07_source", Vector3(-19, 7, 5), Vector3(-27, 0.2, -4), 52.0)
	var jesse: Node3D = _chapter.villagers[0]
	player.global_position = jesse.global_position + Vector3(-1.6, 0.1, 0.4)
	visual.rotation.y = -PI / 2.0
	if not jesse.interact(player):
		push_error("Cannot open village conversation for capture")
		_capture_failed = true
	else:
		await _view("06_dialogue", Vector3(16, 5, 24), Vector3(21, 1.0, 19), 48.0)
		_chapter.dialogue_presenter.advance()
		await create_timer(0.25, true).timeout
		await _view("48_dialogue_expressif", jesse.global_position + Vector3(-2.6, 2.1, 3.2), jesse.global_position + Vector3.UP * 1.05, 44.0)
		_chapter.dialogue_presenter.close_dialogue(false)
	_chapter.journal.show()
	_chapter.journal.update_stage(3)
	if not _chapter.journal.open_journal():
		push_error("Cannot open shepherd journal for capture")
		_capture_failed = true
	else:
		await _view("08_carnet", Vector3(16, 5, 24), Vector3(21, 1.0, 19), 48.0)
		_chapter.journal.close_journal()
	# Optional fictional service dialogue with the actual new NPC.
	_chapter.journal.hide()
	var requester: Node3D = _chapter.village_service.requester
	player.global_position = requester.global_position + Vector3(-1.6, 0.1, 0.0)
	if not requester.interact(player):
		push_error("Cannot open village service for capture")
		_capture_failed = true
	else:
		await _view("09_service", requester.global_position + Vector3(-4, 3.2, 6), requester.global_position + Vector3.UP, 48.0)
		while _chapter.dialogue_presenter.is_active():
			_chapter.dialogue_presenter.advance()
		var neighbor: Node3D = _chapter.village_service.neighbor
		player.global_position = neighbor.global_position + Vector3(-1.5, 0.1, 0)
		if not neighbor.interact(player):
			push_error("Cannot collect basket for service inventory capture")
			_capture_failed = true
		else:
			while _chapter.dialogue_presenter.is_active():
				_chapter.dialogue_presenter.advance()
	# Garden service: capture the real well interaction and completed planter.
	var garden_service: Node3D = _chapter.garden_service
	var well: Node3D = garden_service.well
	var garden: Node3D = garden_service.garden
	player.global_position = well.global_position + Vector3(-1.5, 0.1, 0)
	if not well.interact(player):
		push_error("Cannot open garden water interaction for capture")
		_capture_failed = true
	else:
		await _view("30_puiser", well.global_position + Vector3(-4, 3.5, 5), well.global_position + Vector3.UP, 46.0)
		while _chapter.dialogue_presenter.is_active():
			_chapter.dialogue_presenter.advance()
		# The HUD is temporarily shown for the carried-water inventory shot.
		_chapter.hud.show()
		_chapter.refresh_hud()
		if _chapter.service_inventory.held_items().size() != 2:
			push_error("Service inventory should contain basket and jug for capture")
			_capture_failed = true
		await _view("34_sac_service", well.global_position + Vector3(-4, 4.5, 6), well.global_position + Vector3.UP, 52.0)
		_chapter.hud.hide()
		player.global_position = garden.global_position + Vector3(-1.5, 0.1, 0)
		if not garden.interact(player):
			push_error("Cannot open garden care interaction for capture")
			_capture_failed = true
		else:
			while _chapter.dialogue_presenter.is_active():
				_chapter.dialogue_presenter.advance()
			await _view("31_jardin", garden.global_position + Vector3(-3.4, 3.0, 4.2), garden.global_position + Vector3.UP * 0.4, 38.0)
	var overlook: Node3D = _chapter.scenic_discovery
	player.global_position = overlook.global_position + Vector3(1.0, 0.1, 0)
	await _view("32_sentier_oliviers", overlook.global_position + Vector3(7, 5, 6), overlook.global_position + Vector3(1, 0.8, 0), 52.0)
	var camp: Node3D = _chapter.rest_camp
	player.global_position = camp.global_position + Vector3(1.0, 0.1, 0.0)
	await _view("35_campement", camp.global_position + Vector3(3.0, 2.4, 4.0), camp.global_position + Vector3(0, 0.5, -1), 46.0)
	if not camp.interact(player):
		push_error("Cannot open rest camp for capture")
		_capture_failed = true
	else:
		await _view("33_halte_berger", camp.global_position + Vector3(4, 3.2, 5), camp.global_position + Vector3(0, 0.65, -1), 46.0)
		_chapter.dialogue_presenter.close_dialogue(false)
	# Real optional welcome: conversation, physical pickup, completed sharing.
	var welcome: Node3D = _chapter.hospitality
	var traveller: Node3D = welcome.traveller
	var bread: Node3D = welcome.provisions
	player.global_position = traveller.global_position + Vector3(-1.3,0.1,0)
	visual.rotation.y = -PI / 2.0
	if not traveller.interact(player):
		push_error("Cannot open welcome conversation")
		_capture_failed = true
	else:
		await _view("39_accueillir", traveller.global_position + Vector3(-3.2,2.4,5), traveller.global_position + Vector3(-0.6,0.9,0), 42.0)
		while _chapter.dialogue_presenter.is_active():
			_chapter.dialogue_presenter.advance()
		player.global_position = bread.global_position + Vector3(-1.3,0.1,0)
		if not bread.interact(player):
			push_error("Cannot collect welcome bread")
			_capture_failed = true
		else:
			player.global_position = traveller.global_position + Vector3(-1.3,0.1,0)
			if not traveller.interact(player):
				push_error("Cannot share welcome bread")
				_capture_failed = true
			else:
				while _chapter.dialogue_presenter.is_active():
					_chapter.dialogue_presenter.advance()
				await _view("40_partager", traveller.global_position + Vector3(-3.2,2.4,5), traveller.global_position + Vector3(-0.6,0.9,0), 42.0)
	# Show real articulated sheep in a static, deterministic care pose at pasture.
	var care_sheep: Node3D = _chapter.sheep[0]
	care_sheep.global_position = Vector3(0, 0.1, -25)
	care_sheep.visual.rotation.y = 0.0
	for frame in range(120):
		care_sheep.visual.update_pose(1.0 / 60.0, 0.0, true)
	await _view("10_soins", care_sheep.global_position + Vector3(2.4, 1.65, -3.1), care_sheep.global_position + Vector3.UP * 0.55, 33.0)
	care_sheep.global_position = Vector3(-23.5, 0.1, -4)
	for frame in range(120):
		care_sheep.visual.update_pose(1.0 / 60.0, 0.0, true)
	await _view("11_abreuvoir", care_sheep.global_position + Vector3(3.2, 1.65, 3.2), care_sheep.global_position + Vector3.UP * 0.55, 33.0)
	care_sheep.global_position = Vector3(0, 0.1, 25)
	care_sheep.visual.rotation.y = 0.0
	for frame in range(120):
		care_sheep.visual.update_pose(1.0 / 60.0, 0.0, true)
	await _view("12_repos", care_sheep.global_position + Vector3(2.4, 1.5, -3.1), care_sheep.global_position + Vector3.UP * 0.45, 33.0)
	_chapter.free()
	var menu := preload("res://scenes/ui/main_menu.tscn").instantiate()
	menu.checkpoint_path = "user://capture_no_checkpoint.json"
	menu.progress_path = "user://capture_no_levels.json"
	menu.navigate_on_selection = false
	root.add_child(menu)
	await _capture_frame("13_menu")
	# Show the journey mid-adventure using only isolated temporary save fixtures.
	var capture_key := str(Time.get_ticks_usec())
	var capture_save := Save.new("user://capture_s20_" + capture_key + ".json")
	var capture_levels := Progress.new("user://capture_s20_" + capture_key + ".json", "user://capture_s20_levels_" + capture_key + ".json")
	if capture_save.save_checkpoint(State.Stage.COMPLETE, range(10)) and capture_levels.mark_two_complete():
		menu.checkpoint_path = capture_levels.checkpoint_path
		menu.progress_path = capture_levels.path
		menu.refresh_checkpoint()
		await create_timer(0.8, true).timeout
		await _capture_frame("47_carte_progression")
		if capture_levels.mark_three_complete() and capture_levels.mark_four_complete() and capture_levels.mark_five_complete() and capture_levels.mark_six_complete() and capture_levels.mark_seven_complete() and capture_levels.mark_eight_complete():
			menu.refresh_checkpoint()
			await create_timer(0.8, true).timeout
			await _capture_frame("57_carte_neuf_chapitres")
			if capture_levels.mark_nine_complete() and capture_levels.mark_ten_complete() and capture_levels.mark_eleven_complete():
				menu.refresh_checkpoint()
				await create_timer(0.8, true).timeout
				await _capture_frame("66_carte_douze_chapitres")
			else:
				push_error("Cannot seed legacy journey fixture")
				_capture_failed = true
		else:
			push_error("Cannot seed kingdom journey fixture")
			_capture_failed = true
	else:
		push_error("Cannot create isolated journey fixture")
		_capture_failed = true
	capture_save.clear()
	capture_levels.clear()
	menu.free()
	for scene in [preload("res://scenes/world/chapter_two.tscn"), preload("res://scenes/world/chapter_three.tscn")]:
		var story: Node3D = scene.instantiate()
		root.add_child(story)
		await physics_frame
		_camera = story.camera
		story.set_physics_process(false)
		story.player.global_position = story.targets[0].global_position + Vector3(-1.5, 0.1, 0)
		if not story.targets[0].interact(story.player):
			push_error("Cannot open story dialogue")
			_capture_failed = true
		elif story.level == 2:
			await _view("14_samuel_chapter", Vector3(15,5,28),Vector3(17,1,23),48.0)
			story.presenter.close_dialogue(false)
		else:
			while story.presenter.is_active():
				story.presenter.advance()
			await _view("15_provisions", Vector3(17,5,24),Vector3(21,1,19),48.0)
		story.free()
	var palace := preload("res://scenes/world/chapter_four.tscn").instantiate()
	root.add_child(palace)
	await physics_frame
	_camera = palace.camera
	palace.set_physics_process(false)
	await _view("16_palace", Vector3(15,13,20), Vector3(0,1,-2), 60.0)
	await _view("24_cour_palais", Vector3(11,5.5,16), Vector3(0,1.5,-5), 57.0)
	await _view("22_objective_palace", Vector3(-1,4.4,14), Vector3(-5,1.8,9), 43.0)
	var saul_pose: Vector3 = palace.targets[2].global_position
	await _view("76_saul_portrait", saul_pose + Vector3(2.0,1.9,4.0), saul_pose + Vector3.UP*1.05, 29.0)
	palace.player.global_position = palace.targets[0].global_position + Vector3(0,0.1,1)
	if palace.targets[0].interact(palace.player):
		while palace.presenter.is_active():
			palace.presenter.advance()
		palace.player.global_position = palace.pickup.global_position + Vector3(0,0.1,1)
		await _view("17_lyre", Vector3(9,3.8,7), Vector3(6,0.9,2), 46.0)
	else:
		push_error("Cannot open palace dialogue")
		_capture_failed = true
	palace.free()
	var elah := preload("res://scenes/world/chapter_five.tscn").instantiate()
	root.add_child(elah)
	await physics_frame
	_camera = elah.camera
	elah.set_physics_process(false)
	await _view("18_elah", Vector3(20,19,29),Vector3(0,0,-8),61.0)
	await _view("25_ruisseau_elah", Vector3(13,5.5,8),Vector3(-6,0.5,-3),56.0)
	await _view("19_goliath",Vector3(5,4,-8),Vector3(0,2.1,-17),48.0)
	# Pose the actor near the duel guide; no gameplay progress is persisted.
	elah.player.global_position = Vector3(0, 0.1, -9)
	if elah.challenge.open_challenge():
		elah.begin_duel_presentation()
		await _capture_frame("20_challenge")
		elah.challenge.phase = 0.5
		if elah.challenge.attempt():
			# Freeze the authored vignette at deterministic moments, independent
			# of the software renderer's frame time.
			elah.duel.set_process(false)
			elah.duel._process(0.42)
			await _capture_frame("42_preparation_fronde")
			elah.duel._process(0.58)
			await _capture_frame("43_pierre_en_vol")
			elah.duel._process(1.05)
			await _capture_frame("44_chute_goliath")
			elah.duel._process(0.95)
			await _capture_frame("45_tableau_victoire")
		else:
			push_error("Cannot begin duel capture")
			_capture_failed = true
		elah.challenge.cancel()
	else:
		push_error("Cannot open challenge")
		_capture_failed = true
	# Presentation-only fixture while not current: mark the world visually
	# complete without writing any save, then present the overlay.
	elah.step = 4
	elah.complete = true
	elah.goliath.defeat()
	elah._refresh()
	current_scene = elah
	if Transition.present(elah, 5, "res://scenes/world/chapter_six.tscn", true):
		await create_timer(1.0, true).timeout
		await _capture_frame("41_chapitre_termine")
	else:
		push_error("Cannot show chapter transition")
		_capture_failed = true
	current_scene = null
	elah.free()
	paused = false
	# New narrative chapters: non-current fixtures, no real save writes.
	var friendship := preload("res://scenes/world/chapter_six.tscn").instantiate()
	root.add_child(friendship)
	await physics_frame
	_camera = friendship.camera
	friendship.set_physics_process(false)
	await _view("49_cour_jonathan", Vector3(9,8,19), Vector3(0,0.8,7), 55.0)
	var friend_pose: Vector3 = friendship.jonathan.global_position
	await _view("74_jonathan_portrait", friend_pose + Vector3(2.2,1.8,4.0), friend_pose + Vector3.UP*1.1, 29.0)
	friendship.player.global_position = friendship.jonathan.global_position + Vector3(0,0.1,1)
	if friendship.jonathan.interact(friendship.player):
		while friendship.presenter.is_active(): friendship.presenter.advance()
		friendship.player.global_position = friendship.supply.global_position + Vector3(0,0.1,1)
		if friendship.supply.interact(friendship.player):
			await create_timer(2.5).timeout
			await _view("50_entraide_jonathan", Vector3(9,5,12), Vector3(0,1.0,6), 48.0)
		else:
			push_error("Cannot pick up friendship fixture")
			_capture_failed = true
	else:
		push_error("Cannot open friendship fixture")
		_capture_failed = true
	friendship.free()
	var mercy := preload("res://scenes/world/chapter_seven.tscn").instantiate()
	root.add_child(mercy)
	await physics_frame
	_camera = mercy.camera
	mercy.set_physics_process(false)
	await _view("51_refuge", Vector3(14,17,25), Vector3(0,1,-7), 55.0)
	mercy.player.global_position = mercy.guide.global_position + Vector3(0,0.1,1)
	if mercy.guide.interact(mercy.player):
		while mercy.presenter.is_active(): mercy.presenter.advance()
		mercy.player.global_position = mercy.REFUGE + Vector3.UP*0.1
		mercy._physics_process(0.016)
		mercy.player.global_position = mercy.companion.global_position + Vector3(0,0.1,1)
		if mercy.companion.interact(mercy.player):
			while mercy.presenter.is_active(): mercy.presenter.advance()
			mercy.player.global_position = Vector3(0,0.1,-6)
			await _view("52_choix_misericorde", Vector3(0,7,5), Vector3(0,0.7,-8), 50.0)
		else:
			push_error("Cannot open refuge companion")
			_capture_failed = true
	else:
		push_error("Cannot open refuge guide")
		_capture_failed = true
	mercy.free()
	paused = false
	var kingdom := preload("res://scenes/world/chapter_eight.tscn").instantiate()
	root.add_child(kingdom)
	await physics_frame
	_camera = kingdom.camera
	kingdom.set_physics_process(false)
	await _view("53_cour_du_royaume", Vector3(-18,13,16), Vector3(0,0,-6), 55.0)
	await _view("79_detail_place_royale", Vector3(9,4,-3), Vector3(0,1.2,-15), 48.0)
	var king_pose: Vector3 = kingdom.player.global_position
	kingdom.player.visual.rotation.y = 0.0
	await _view("70_david_roi", king_pose + Vector3(2.6,1.9,-4.5), king_pose + Vector3.UP*0.9, 29.0)
	kingdom.player.global_position = kingdom.elder.global_position + Vector3(0,0.1,1)
	if kingdom.elder.interact(kingdom.player):
		await create_timer(0.7, true).timeout
		await _capture_frame("54_responsabilite")
		while kingdom.presenter.is_active(): kingdom.presenter.advance()
		var kingdom_ok := true
		for resident in [kingdom.grain_resident, kingdom.water_resident]:
			kingdom.player.global_position = resident.global_position + Vector3(0,0.1,1)
			if not resident.interact(kingdom.player):
				kingdom_ok = false
				break
			while kingdom.presenter.is_active(): kingdom.presenter.advance()
		if kingdom_ok:
			for station in [kingdom.grain_stock, kingdom.grain_stock, kingdom.grain_site, kingdom.grain_site, kingdom.water_stock, kingdom.water_stock, kingdom.water_site, kingdom.water_site]:
				kingdom.player.global_position = station.global_position + Vector3(0,0.1,1)
				if not station.interact(kingdom.player):
					kingdom_ok = false
					break
		if kingdom_ok and kingdom.delivered == [2,2]:
			await _view("58_table_et_bassin", Vector3(0,12,10), Vector3(0,0,-6), 58.0)
		else:
			push_error("Cannot demonstrate restored kingdom stations")
			_capture_failed = true
	else:
		push_error("Cannot open kingdom fixture")
		_capture_failed = true
	kingdom.free()
	paused = false
	var royal_guest := preload("res://scenes/world/chapter_nine.tscn").instantiate()
	root.add_child(royal_guest)
	await physics_frame
	_camera = royal_guest.camera
	royal_guest.set_physics_process(false)
	await _view("55_jardin_accueil", Vector3(15,13,19), Vector3(0,0,-5), 55.0)
	var guest_pose: Vector3 = royal_guest.guest.global_position
	await _view("75_mephibosheth_portrait", guest_pose + Vector3(4.0,1.6,2.4), guest_pose + Vector3.UP*0.95, 29.0)
	royal_guest.player.global_position = royal_guest.guest.global_position + Vector3(0,0.1,1)
	if royal_guest.guest.interact(royal_guest.player):
		await create_timer(0.35, true).timeout
		await _capture_frame("78_mephibosheth_expression")
		await create_timer(0.35, true).timeout
		await _capture_frame("56_mephibosheth")
		while royal_guest.presenter.is_active(): royal_guest.presenter.advance()
		var welcome_ok := true
		for station in [royal_guest.path_target, royal_guest.food_target, royal_guest.water_target, royal_guest.table_target]:
			royal_guest.player.global_position = station.global_position + Vector3(0,0.1,1)
			if not station.interact(royal_guest.player):
				welcome_ok = false
				break
		if welcome_ok and royal_guest.court.meal.visible:
			await physics_frame
			await _view("59_table_preparee", Vector3(5,5,-3), Vector3(-1,0.8,-10), 50.0)
		else:
			push_error("Cannot demonstrate prepared meal")
			_capture_failed = true
	else:
		push_error("Cannot open welcome fixture")
		_capture_failed = true
	royal_guest.free()
	paused = false
	var truth_scene := preload("res://scenes/world/chapter_ten.tscn").instantiate()
	root.add_child(truth_scene)
	await physics_frame
	_camera = truth_scene.camera
	truth_scene.set_physics_process(false)
	await _view("60_cour_nathan", Vector3(13,14,18), Vector3(0,0.8,-2), 55.0)
	var prophet_pose: Vector3 = truth_scene.nathan.global_position
	await _view("72_nathan_portrait", prophet_pose + Vector3(2.0,1.9,4.0), prophet_pose + Vector3.UP*1.05, 29.0)
	truth_scene.player.global_position = truth_scene.nathan.global_position + Vector3(0,0.1,1)
	if truth_scene.nathan.interact(truth_scene.player):
		await create_timer(0.35, true).timeout
		await _capture_frame("77_nathan_expression")
		while truth_scene.presenter.is_active(): truth_scene.presenter.advance()
		var parable_panel: Node3D = truth_scene.panels[0]
		truth_scene.player.global_position = parable_panel.global_position + Vector3(0,0.1,1.5)
		_camera.global_position = parable_panel.global_position + Vector3(5,4,7)
		_camera.look_at(parable_panel.global_position + Vector3.UP)
		if parable_panel.interact(truth_scene.player):
			await create_timer(0.5, true).timeout
			await _capture_frame("61_parabole")
			while truth_scene.presenter.is_active(): truth_scene.presenter.advance()
			var truth_ok := true
			for i in range(1,3):
				var exhibit: Node3D = truth_scene.panels[i]
				truth_scene.player.global_position = exhibit.global_position + Vector3(0,0.1,1.5)
				if not exhibit.interact(truth_scene.player):
					truth_ok = false
					break
				while truth_scene.presenter.is_active(): truth_scene.presenter.advance()
			truth_scene.player.global_position = truth_scene.nathan.global_position + Vector3(0,0.1,1.5)
			if truth_ok and truth_scene.nathan.interact(truth_scene.player):
				while truth_scene.presenter.is_active(): truth_scene.presenter.advance()
				await _view("67_choix_verite", Vector3(0,9,-3), Vector3(0,0.7,-12), 55.0)
			else:
				push_error("Cannot show truth choice")
				_capture_failed = true
		else:
			push_error("Cannot show parable fixture")
			_capture_failed = true
	else:
		push_error("Cannot open Nathan fixture")
		_capture_failed = true
	truth_scene.free()
	paused = false
	var psalm_scene := preload("res://scenes/world/chapter_eleven.tscn").instantiate()
	root.add_child(psalm_scene)
	await physics_frame
	_camera = psalm_scene.camera
	psalm_scene.set_physics_process(false)
	await _view("62_jardin_psaume", Vector3(12,13,16), Vector3(0,0,-3), 55.0)
	await _view("80_detail_jardin", Vector3(8,3,-7), Vector3(0,0.9,-14), 46.0)
	await _cinematic_view(psalm_scene, 11, "81_cinematique_psaume")
	var reflection_station: Node3D = psalm_scene.stations[0]
	psalm_scene.player.global_position = reflection_station.global_position + Vector3(0,0.1,1.5)
	_camera.global_position = reflection_station.global_position + Vector3(5,4,7)
	_camera.look_at(reflection_station.global_position + Vector3.UP)
	if reflection_station.interact(psalm_scene.player):
		await create_timer(0.5, true).timeout
		await _capture_frame("63_meditation")
		while psalm_scene.presenter.is_active(): psalm_scene.presenter.advance()
		var psalm_ok := true
		for i in range(1,3):
			var halt: Node3D = psalm_scene.stations[i]
			psalm_scene.player.global_position = halt.global_position + Vector3(0,0.1,1)
			if not halt.interact(psalm_scene.player):
				psalm_ok = false
				break
			while psalm_scene.presenter.is_active(): psalm_scene.presenter.advance()
		if psalm_ok:
			for target in [psalm_scene.water_target,psalm_scene.plant_target]:
				psalm_scene.player.global_position = target.global_position + Vector3(0,0.1,1)
				if not target.interact(psalm_scene.player):
					psalm_ok = false
					break
		if psalm_ok and psalm_scene.garden.watered:
			await _view("68_olivier_arrose", Vector3(12,5,-2), Vector3(7,0.5,-9), 50.0)
		else:
			push_error("Cannot show watered olive tree")
			_capture_failed = true
	else:
		push_error("Cannot open meditation fixture")
		_capture_failed = true
	psalm_scene.free()
	paused = false
	var legacy_scene := preload("res://scenes/world/chapter_twelve.tscn").instantiate()
	root.add_child(legacy_scene)
	await physics_frame
	_camera = legacy_scene.camera
	legacy_scene.set_physics_process(false)
	await _view("64_atelier_salomon", Vector3(-15,14,20), Vector3(0,1,-2), 55.0)
	await _cinematic_view(legacy_scene, 12, "82_cinematique_transmission")
	var elder_david_pose: Vector3 = legacy_scene.player.global_position
	legacy_scene.player.visual.rotation.y = 0.0
	await _view("71_david_age", elder_david_pose + Vector3(2.6,1.9,-4.5), elder_david_pose + Vector3.UP*0.9, 29.0)
	var solomon_pose: Vector3 = legacy_scene.solomon.global_position
	await _view("73_salomon_portrait", solomon_pose + Vector3(2.0,1.9,4.0), solomon_pose + Vector3.UP*1.05, 29.0)
	legacy_scene.player.global_position = legacy_scene.solomon.global_position + Vector3(0,0.1,1.5)
	_camera.global_position = legacy_scene.solomon.global_position + Vector3(5,4,7)
	_camera.look_at(legacy_scene.solomon.global_position + Vector3.UP)
	if legacy_scene.solomon.interact(legacy_scene.player):
		await create_timer(0.5, true).timeout
		await _capture_frame("65_transmission")
		while legacy_scene.presenter.is_active(): legacy_scene.presenter.advance()
		var legacy_ok := true
		for material in legacy_scene.material_targets:
			legacy_scene.player.global_position = material.global_position + Vector3(0,0.1,1.8)
			if not material.interact(legacy_scene.player):
				legacy_ok = false
				break
			legacy_scene.player.global_position = legacy_scene.depot.global_position + Vector3(0,0.1,1.8)
			if not legacy_scene.depot.interact(legacy_scene.player):
				legacy_ok = false
				break
		if legacy_ok and legacy_scene.delivered == [true,true,true]:
			await _view("69_preparation_temple", Vector3(7,6,6), Vector3(0,0.8,-3), 50.0)
		else:
			push_error("Cannot show preparation")
			_capture_failed = true
	else:
		push_error("Cannot open Solomon fixture")
		_capture_failed = true
	legacy_scene.free()
	paused = false
	quit(1 if _capture_failed else 0)

func _cinematic_view(scene: Node3D, number: int, label: String) -> void:
	var cinema := Cinematic.new()
	if not cinema.configure(scene, _camera, number):
		cinema.free()
		push_error("Cannot configure cinematic: " + label)
		_capture_failed = true
		return
	scene.add_child(cinema)
	current_scene = scene
	_camera.make_current()
	if cinema.start():
		cinema.set_process(false)
		cinema._process(Cinematic.DURATION * 0.45)
		await _capture_frame(label)
		cinema.finish()
	else:
		push_error("Cannot start cinematic: " + label)
		_capture_failed = true
	current_scene = null
	cinema.free()

func _view(label: String, from: Vector3, to: Vector3, fov: float) -> void:
	_camera.global_position = from
	_camera.look_at(to)
	_camera.fov = fov
	await _capture_frame(label)

func _capture_frame(label: String) -> void:
	for frame in range(4):
		await process_frame
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(_output_directory.path_join(label + ".png")) != OK:
		push_error("Cannot capture " + label)
		_capture_failed = true
		return
	print("CAPTURE OK: ", label, " ", image.get_size())
