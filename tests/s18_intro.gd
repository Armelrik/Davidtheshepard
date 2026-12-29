extends SceneTree
## Thematic opening cards are nonmodal, remain readable, and preserve the chapter contract.
const Intro := preload("res://scripts/ui/chapter_intro.gd")
const VIRTUES := ["Fidélité", "Humilité", "Service", "Compassion", "Courage", "Loyauté", "Miséricorde", "Responsabilité", "Bonté", "Vérité", "Grâce", "Transmission"]
var checks := 0
var failures := 0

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
	check(Intro.REFLECTIONS.size() == 12, "Exactly twelve thematic openings")
	check(Intro.DURATION >= 6.0 and Intro.DURATION <= 8.0, "Reading duration remains brief")
	for number in range(1, 13):
		var intro := Intro.new()
		check(intro.configure(number), "Configure chapter %d" % number)
		root.add_child(intro)
		intro.set_process(false)
		check(intro.virtue_label.text == "RÉFLEXION · " + VIRTUES[number - 1], "Explicit reflection label")
		check("Dieu" in intro.reflection_label.text and intro.reflection_label.text.length() <= 100, "Concise God-centered reflection")
		check(not "«" in intro.reflection_label.text and not "»" in intro.reflection_label.text, "No purported scripture quotation")
		check(intro.reference_label.text == Intro.CHAPTERS[number][1] and ("1 Samuel" if number <= 7 else ("2 Samuel" if number <= 10 else ("Psaume" if number == 11 else "Chroniques"))) in intro.reference_label.text, "Story reference preserved")
		check(controls_ignore(intro) and not paused, "New content does not intercept controls")
		intro._process(Intro.FADE_IN)
		for res in [Vector2i(1280,720), Vector2i(640,360), Vector2i(568,320), Vector2i(375,667)]:
			root.content_scale_size = Vector2i.ZERO
			root.size = res
			for i in range(4): await process_frame
			var screen := Rect2(Vector2.ZERO, Vector2(res))
			check(screen.encloses(intro.panel.get_global_rect()) and intro.panel.get_global_rect().encloses(intro.reflection_label.get_global_rect()), "Card and reflection fit at %s" % res)
		intro.skip()
		await process_frame
		check(not is_instance_valid(intro), "No lingering presentation node")
	print("SPRINT18 INTRO RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
