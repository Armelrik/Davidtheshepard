extends SceneTree
# Presentation only: live authored scenes are fixtures; no save or chapter advancement.
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Cinematic := preload("res://scripts/ui/chapter_cinematic.gd")
const Intro := preload("res://scripts/ui/chapter_intro.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Dialogue := preload("res://resources/dialogues/dialogue_data.gd")
const Psalm := preload("res://scenes/world/chapter_eleven.tscn")
const Solomon := preload("res://scenes/world/chapter_twelve.tscn")
const Nathan := preload("res://scenes/world/chapter_ten.tscn")
const Jesse := preload("res://resources/dialogues/jesse_fr.tres")

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func frames(count: int) -> void:
	for i in range(count):
		await process_frame

func verify_dialogue(presenter: Presenter, data: Dialogue) -> void:
	check(presenter.open_dialogue(data), "%s opens without changing data" % data.dialogue_id)
	check(presenter.overlay.color.a < 0.2 and presenter.overlay.mouse_filter == Control.MOUSE_FILTER_STOP, "Subtle background veil preserves modal input")
	for i in range(data.line_count()):
		check(presenter.body_label.text == data.line_text(i), "Original authored line preserved")
		check(presenter.reference_label.text == "Repère biblique (hors dialogue) : " + data.biblical_reference, "Scripture reference still separate")
		if String(data.dialogue_id).begins_with("psalm_"):
			check("MÉDITATION" in presenter.mode_label.text and presenter.title_label.text == data.speaker_name, "Reading remains a named meditation")
		elif data.line_text(i).begins_with("[Réflexion chrétienne]"):
			check(presenter.title_label.text == "Réflexion chrétienne" and "HORS RÉCIT" in presenter.mode_label.text, "Christian reflection cannot be mistaken for character speech")
		elif data.line_text(i).begins_with("[Récit]"):
			check(presenter.title_label.text == "Récit" and "PARAPHRASE" in presenter.mode_label.text, "Narrative paraphrase distinguished from speech")
		elif data.line_text(i).begins_with("[Réflexion]"):
			check(presenter.title_label.text == "Réflexion", "Pedagogical reflection distinguished from speech")
		elif data.line_text(i).begins_with("[Mission imaginée]"):
			check(presenter.title_label.text == "Mission imaginée" and "FICTION" in presenter.mode_label.text, "Fictional objective distinguished from speech")
		elif data.line_text(i).begins_with("[Activité imaginée]"):
			check(presenter.title_label.text == "Activité imaginée" and "FICTION" in presenter.mode_label.text, "Fictional activity distinguished from speech")
		else:
			check(presenter.title_label.text == data.speaker_name and "DIALOGUE IMAGINÉ" in presenter.mode_label.text, "Imagined character dialogue still labelled")
		for extent in [Vector2(1280,720), Vector2(640,360), Vector2(568,320), Vector2(375,667)]:
			presenter.root_control.set_anchors_preset(Control.PRESET_TOP_LEFT)
			presenter.root_control.size = extent
			presenter._layout()
			await frames(5)
			var card := presenter.panel.get_global_rect()
			check(Rect2(Vector2.ZERO, extent).encloses(card), "Card fits %s at %s" % [data.dialogue_id, extent])
			check(card.end.y >= extent.y - 20 and (extent.y < 500 or card.position.y >= extent.y * 0.45), "Bottom dock leaves scene visible")
			for control in [presenter.title_label, presenter.body_label, presenter.reference_label, presenter.mode_label, presenter.continue_button, presenter.close_button]:
				if control.visible:
					check(card.encloses(control.get_global_rect()), "Unclipped %s control at %s" % [control.get_class(), extent])
			check(presenter.close_button.size.y >= 44 and presenter.continue_button.size.y >= 44 and not presenter.close_button.get_global_rect().intersects(presenter.continue_button.get_global_rect()), "Distinct 44 px touch targets")
		if i + 1 < data.line_count():
			presenter.advance()
	presenter.close_dialogue(false)
	check(not paused and not presenter.is_active(), "Early close restores modal ownership without completing")

func run() -> void:
	Controls.install()
	root.content_scale_size = Vector2i.ZERO
	root.size = Vector2i(1280,720)
	var fixture := Node3D.new()
	root.add_child(fixture)
	var presenter := Presenter.new()
	fixture.add_child(presenter)
	await frames(4)
	await verify_dialogue(presenter, Jesse)
	var nathan := Nathan.instantiate()
	root.add_child(nathan)
	await frames(3)
	for data in [nathan.nathan.dialogue_resource, nathan.confront, nathan.conclusion]:
		await verify_dialogue(presenter, data)
	check(nathan.step == nathan.Stage.LISTEN and not nathan.complete, "Narrative presentation cannot advance real quest")
	nathan.free()
	var psalm := Psalm.instantiate()
	root.add_child(psalm)
	await frames(3)
	for station in psalm.stations:
		await verify_dialogue(presenter, station.dialogue_resource)
	await verify_dialogue(presenter, psalm.final_station.dialogue_resource)
	check(psalm.read_stations.is_empty() and psalm.step == psalm.Stage.READ, "Meditation presentation cannot advance real quest")
	psalm.free()
	var solomon := Solomon.instantiate()
	root.add_child(solomon)
	await frames(3)
	await verify_dialogue(presenter, solomon.solomon.dialogue_resource)
	solomon._prepare_final()
	await verify_dialogue(presenter, solomon.solomon.dialogue_resource)
	check(solomon.step == solomon.Stage.MEET and not solomon.complete, "Transmission presentation cannot advance real quest")
	solomon.free()
	fixture.free()
	for number in [11,12]:
		var world := Node3D.new()
		root.add_child(world)
		current_scene = world
		var follow := Camera3D.new()
		world.add_child(follow)
		follow.make_current()
		var cinematic := Cinematic.new()
		check(cinematic.configure(world, follow, number), "Cinematic configured")
		world.add_child(cinematic)
		check(cinematic.start() and paused, "Cinematic remains optional and modal")
		cinematic.set_process(false)
		check(cinematic._context_label.text == Intro.REFLECTIONS[number][0], "Uses original pedagogical theme")
		cinematic._process(Cinematic.DURATION * 0.5)
		check(is_equal_approx(cinematic._progress_fill.size.x, cinematic._progress_track.size.x * 0.5), "Progress follows existing duration")
		check(cinematic.cinematic_camera.fov < 58.0 and cinematic.cinematic_camera.fov > 54.0, "Gentle optical approach")
		for extent in [Vector2i(1280,720),Vector2i(568,320),Vector2i(375,667)]:
			root.size = extent
			await frames(5)
			check(cinematic.skip_button.size.y >= 44.0, "Cinematic skip retains touch size")
			check(not cinematic.skip_button.get_global_rect().intersects(cinematic._context_label.get_global_rect()), "Theme and skip don't overlap")
			check(Rect2(Vector2.ZERO, Vector2(extent)).encloses(cinematic.skip_button.get_global_rect()), "Cinematic skip fits viewport")
		cinematic.finish()
		check(not paused and follow.current, "Ending returns original camera and pause")
		current_scene = null
		world.free()
		await frames(3)
	print("S25 PRESENTATION RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
