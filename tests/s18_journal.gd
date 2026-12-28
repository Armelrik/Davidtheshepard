extends SceneTree
# Sprint 18 QST-03: optional spiritual reflections with modern applications.
const State := preload("res://scripts/core/chapter_state.gd")
const Journal := preload("res://scripts/narrative/shepherd_journal.gd")
const Data := preload("res://resources/journal/journal_data.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if ok:
		print("PASS: ", label)
	else:
		failures += 1
		push_error("FAIL: " + label)

func frames(n: int) -> void:
	for i in range(n):
		await process_frame

func run() -> void:
	root.size = Vector2i(1280, 720)
	var journal := Journal.new()
	root.add_child(journal)
	await frames(3)
	var data: Data = journal.data
	check(data.is_valid(6), "Six complete reflections and practical invitations")
	var copy := data.duplicate(true) as Data
	copy.applications[0] = ""
	check(not copy.is_valid(6), "Blank application rejected")
	copy.applications = PackedStringArray()
	check(not copy.is_valid(6), "Missing applications rejected")
	check(data.reflections[0].contains("confiance"), "Initial responsibility invites trust in God")
	check(data.reflections[4].contains("Bien après David") and data.references[4].contains("Luc 15:3–7"), "Jesus's parable chronologically separated")
	check(data.reflections[5].contains("Bien après David") and data.reflections[5].contains("sans l’égaler") and data.references[5].contains("Jean 10:11–18"), "Christ's self-giving distinct from David's care")
	check(journal.caption_label.text.contains("paraphrases") and journal.caption_label.text.contains("hors récit"), "Christian reflection labels paraphrases as separate from biblical narrative")
	var state := State.new()
	for stage in range(State.Stage.COMPLETE + 1):
		state.restore_stage(stage)
		journal.update_stage(stage)
		check(journal.open_journal() and journal.page_index == stage, "Open latest earned page %d" % stage)
		check(journal.application_label.text == "Et aujourd’hui ? " + data.applications[stage], "Application displayed at stage %d" % stage)
		check(journal.reference_label.text == "À lire dans la Bible : " + data.references[stage], "Reference displayed separately at stage %d" % stage)
		check(journal.next_button.disabled, "No future page at stage %d" % stage)
		journal.close_journal()
		check(state.stage == stage and not paused, "Reading remains optional at stage %d" % stage)
	check(journal.unlocked_page_count() == 6, "All six pages available after completion")
	check(journal.open_journal(), "Completed chapter journal opens")
	for logical_size in [Vector2(1280, 720), Vector2(640, 360)]:
		journal.root_control.set_anchors_preset(Control.PRESET_TOP_LEFT)
		journal.root_control.size = logical_size
		journal._layout()
		await frames(5)
		for index in range(5, -1, -1):
			await frames(5)
			check(Rect2(Vector2.ZERO, logical_size).encloses(journal.panel.get_global_rect()), "Page %d fits %s" % [index, logical_size])
			check(not journal.application_label.get_global_rect().intersects(journal.reference_label.get_global_rect()), "Separate application and reference %d at %s" % [index, logical_size])
			journal.previous_page()
		journal.close_journal()
		journal.open_journal()
	journal.close_journal()
	journal.queue_free()
	await frames(4)
	print("SPRINT18 JOURNAL RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
