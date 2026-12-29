extends SceneTree
const Intro := preload("res://scripts/ui/chapter_intro.gd")
var checks := 0
var failures := 0
var finished_count := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func controls_ignore(node: Node) -> bool:
	if node is Control and node.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		return false
	for child in node.get_children():
		if not controls_ignore(child):
			return false
	return true

func run() -> void:
	var invalid := Intro.new()
	check(not invalid.configure(0) and not invalid.configure(13), "Invalid chapter numbers rejected")
	root.add_child(invalid)
	check(not invalid.is_showing(), "Invalid chapter has no card")
	await process_frame
	for number in range(1, 13):
		var intro := Intro.new()
		check(intro.configure(number), "Configure chapter %d" % number)
		root.add_child(intro)
		intro.set_process(false)
		check(intro.is_showing() and intro.layer == 1, "Visible nonmodal title at layer one")
		check(intro.chapter_label.text == "CHAPITRE %d" % number, "Correct chapter label")
		check(intro.title_label.text == Intro.CHAPTERS[number][0], "Correct title")
		check(intro.reference_label.text == Intro.CHAPTERS[number][1] and ("1 Samuel" if number <= 7 else ("2 Samuel" if number <= 10 else ("Psaume" if number == 11 else "Chroniques"))) in intro.reference_label.text, "Correct Bible reference")
		check(controls_ignore(intro) and not paused, "No GUI input interception or pause")
		check(not intro.configure(number), "Configuration cannot change after insertion")
		intro._process(Intro.FADE_IN)
		check(is_equal_approx(intro.root.modulate.a, 1.0), "Fade reaches full opacity")
		for res in [Vector2i(1280,720), Vector2i(640,360), Vector2i(568,320), Vector2i(375,667)]:
			root.content_scale_size = Vector2i.ZERO
			root.size = res
			for i in range(4): await process_frame
			check(Rect2(Vector2.ZERO, Vector2(res)).encloses(intro.panel.get_global_rect()), "Card fits chapter %d at %s" % [number,res])
		if number == 4:
			check("Retour en arrière" in intro.reference_label.text, "Chapter four retrospective explicit")
		intro._process(Intro.DURATION - Intro.FADE_IN - 0.2)
		check(intro.root.modulate.a > 0.0 and intro.root.modulate.a < 1.0, "Smooth fade out")
		intro.finished.connect(func(): finished_count += 1)
		intro.skip()
		intro.skip()
		check(not intro.is_showing() and finished_count == number, "Skip hides once")
		await process_frame
		check(not is_instance_valid(intro), "Card freed")
	var expiry := Intro.new()
	expiry.configure(1)
	root.add_child(expiry)
	expiry.set_process(false)
	expiry.finished.connect(func(): finished_count += 1)
	paused = true
	expiry._process(Intro.DURATION)
	check(not expiry.is_showing() and finished_count == 13 and paused, "Expiry preserves external pause ownership")
	await process_frame
	check(not is_instance_valid(expiry), "Expired card freed")
	paused = false
	print("CHAPTER INTRO RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
