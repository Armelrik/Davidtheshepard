extends SceneTree
# QST-02/03: authored French text, existing identifiers, separate pedagogical
# references, readable compact layout and unchanged quest gates. Theology
# and actual device readability still require human review.
const Presenter := preload("res://scripts/narrative/dialogue_presenter.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Data := preload("res://resources/dialogues/dialogue_data.gd")
const Two := preload("res://scenes/world/chapter_two.tscn")
const Three := preload("res://scenes/world/chapter_three.tscn")
const Four := preload("res://scenes/world/chapter_four.tscn")
const Five := preload("res://scenes/world/chapter_five.tscn")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + label)

func frames(n: int) -> void:
	for i in range(n):
		await process_frame

func verify_data(data: Data, id: StringName, count: int, keyword: String, reference: bool, presenter: Presenter) -> void:
	var prefix := String(id)
	check(data.is_valid() and data.dialogue_id == id and data.locale == &"fr" and data.line_count() == count and data.lines.size() == count, prefix + " IDs and line count preserved")
	var text := " ".join(data.lines)
	check(keyword in text, prefix + " concrete narrative theme present")
	check("Jésus" not in text and "Marc 10:" not in text and "Luc 16:" not in text and "Jean 10:" not in text, prefix + " later teaching not in historical character dialogue")
	check(not data.biblical_reference.is_empty() == reference, prefix + " separate reference remains optional")
	check(presenter.open_dialogue(data), prefix + " can open")
	var refs_ok := (not reference and not presenter.reference_label.visible) or (reference and presenter.reference_label.visible and presenter.reference_label.text.begins_with("Repère biblique (hors dialogue)"))
	check(refs_ok, prefix + " Scripture presented outside dialogue")
	var all_fit := true
	var all_text := true
	for i in range(count):
		await frames(3)
		all_fit = all_fit and Rect2(Vector2.ZERO, presenter.root_control.size).encloses(presenter.panel.get_global_rect())
		all_text = all_text and presenter.body_label.text == data.line_text(i) and data.line_text(i) != "Texte non disponible."
		if i < count - 1:
			presenter.advance()
	check(all_fit, prefix + " compact viewport contains every line")
	check(all_text, prefix + " all authored lines rendered")
	presenter.close_dialogue(false)
	check(not paused and not presenter.is_active(), prefix + " optional exit releases pause")

func run() -> void:
	Controls.install()
	root.size = Vector2i(1280,720)
	var fixture := Node3D.new()
	root.add_child(fixture)
	var presenter := Presenter.new()
	fixture.add_child(presenter)
	await frames(4)
	presenter.root_control.set_anchors_preset(Control.PRESET_TOP_LEFT)
	presenter.root_control.size = Vector2(568,320)
	presenter._layout()
	await frames(4)
	var resources := [
		["jesse_fr", &"jesse_greeting", 3, "Dieu prend soin", true],
		["artisan_fr", &"artisan_greeting", 3, "pas d'être admiré", false],
		["garden_water_fr", &"garden_water", 2, "puits", false],
		["garden_care_fr", &"garden_care", 2, "douceur", true],
		["rest_camp_fr", &"rest_camp", 2, "Dieu prend soin", true],
		["service_offer_fr", &"service_offer", 3, "gentillesse", false],
		["service_collect_fr", &"service_collect", 2, "temps", false],
		["service_reminder_fr", &"service_reminder", 1, "aider", false],
		["service_return_fr", &"service_return", 2, "bonté", true],
	]
	for spec in resources:
		var data := load("res://resources/dialogues/%s.tres" % spec[0]) as Data
		await verify_data(data, spec[1], spec[2], spec[3], spec[4], presenter)
	var game := Two.instantiate()
	root.add_child(game)
	await frames(3)
	await verify_data(game.targets[0].dialogue_resource, &"jesse_call", 2, "simplicité", true, presenter)
	await verify_data(game.targets[1].dialogue_resource, &"brother_call", 1, "sans être remarqué", true, presenter)
	await verify_data(game.targets[2].dialogue_resource, &"samuel_call", 2, "humilité", true, presenter)
	check(game.step == 0 and not game.complete and not game.targets[2].interaction_enabled, "Chapter two gates unchanged")
	game.free()
	game = Three.instantiate()
	root.add_child(game)
	await frames(3)
	await verify_data(game.targets[0].dialogue_resource, &"jesse_food", 2, "généreux", true, presenter)
	await verify_data(game.targets[2].dialogue_resource, &"brother_food", 2, "service discret", true, presenter)
	check(game.step == 0 and not game.carrying and not game.pickup.enabled, "Chapter three gates unchanged")
	game.free()
	game = Four.instantiate()
	root.add_child(game)
	await frames(3)
	await verify_data(game.targets[0].dialogue_resource, &"palace_steward", 2, "talent peut servir", true, presenter)
	await verify_data(game.targets[2].dialogue_resource, &"saul_call", 2, "douceur", true, presenter)
	await verify_data(game.performance_data, &"lyre_service", 1, "douceur", true, presenter)
	check("ni soin ni guérison" in game.performance_data.biblical_reference and not game.performance_active and not game.has_lyre and game.step == 0, "Chapitre four: no healing claim or quest bypass")
	game.free()
	game = Five.instantiate()
	root.add_child(game)
	await frames(3)
	await verify_data(game.brother.dialogue_resource, &"brother_elah", 2, "sans querelle", true, presenter)
	await verify_data(game.king.dialogue_resource, &"saul_elah", 2, "compte sur Dieu", true, presenter)
	await verify_data(game.guide.dialogue_resource, &"elah_duel", 2, "pas ta propre gloire", true, presenter)
	check(game.step == 0 and game.stone_count == 0 and not game.challenge.active and not game.complete, "Chapter five gates unchanged")
	game.free()
	fixture.free()
	print("SPRINT18 DIALOGUES RESULT: ", checks, " checks, ", failures, " failures")
	quit(1 if failures else 0)
