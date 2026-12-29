extends SceneTree
## Verify real chapter wiring (not just stand-alone visual fixtures).
const PATHS := ["one","two","three","four","five","six","seven","eight","nine","ten","eleven","twelve"]
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + label)

func run() -> void:
	for i in range(PATHS.size()):
		var path := "res://scenes/world/chapter_%s.tscn" % PATHS[i]
		var chapter := load(path).instantiate() as Node3D
		root.add_child(chapter)
		await physics_frame
		await process_frame
		var stage := 0 if i < 7 else (2 if i == 11 else 1)
		check(chapter.player.life_stage == stage, "Actual chapter %d assigns life stage" % (i+1))
		check(chapter.player.visual.life_stage == stage, "Visual uses assigned stage")
		check(chapter.player.visual.model_driver.is_active(), "Rig remains active chapter %d" % (i+1))
		check(chapter.player.speed == 6.5 and chapter.player.get_node("Collision").shape is CapsuleShape3D, "Speed and collider retained")
		check(not chapter.has_node("ChapterIntro"), "Detached fixture has no current-scene presentation")
		if i == 8:
			var guest: Node3D = chapter.guest
			var guest_pose := guest.global_transform
			var collider := guest.get_node_or_null("StaticBody3D")
			if collider == null:
				for child in guest.get_children():
					if child is StaticBody3D:
						collider = child
						break
			check(is_instance_valid(collider), "Guest retains seat collider")
			chapter.player.global_position = guest.global_position + Vector3(0,0.1,1)
			check(guest.interact(chapter.player) and paused, "Seated guest still opens dialogue")
			guest.reaction._process(0.35)
			check(absf(guest.head_pivot.rotation.x) > 0.02 and guest.global_transform.is_equal_approx(guest_pose), "Only head reacts, guest remains seated")
			chapter.presenter.close_dialogue(false)
			check(not paused and guest.head_pivot.rotation.is_zero_approx(), "Guest returns to neutral on cancellation")
			check(chapter.step == chapter.Stage.MEET and not chapter.court.cleared, "Reaction has no gameplay authority")
		chapter.free()
		paused = false
		await process_frame
	print("S24 INTEGRATION RESULT: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
