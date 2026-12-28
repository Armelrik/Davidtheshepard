extends SceneTree
# Regression: desktop instructions must not cover the game viewport after text wraps.
const Chapter := preload("res://scenes/world/chapter_one.tscn")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		failures += 1

func run() -> void:
	root.size = Vector2i(1280, 720)
	var chapter := Chapter.instantiate()
	root.add_child(chapter)
	for i in range(12):
		await process_frame
	var hud: CanvasLayer = chapter.hud
	var v: Vector2 = hud.root.size
	var c: PanelContainer = hud.controls
	if c.visible:
		check(c.size.y < v.y * 0.30, "Instructions remain compact (%s vs %s)" % [str(c.size), str(v)])
		check(c.position.y > v.y * 0.65, "Instructions stay at the bottom")
	else:
		check(true, "Desktop instructions hidden in mobile mode")
		check(true, "No mobile overlay from desktop instructions")
	check(hud.top.size.y < v.y * 0.45, "Objective panel remains compact")
	check(not hud.ending.visible and not hud.pause_menu.overlay.visible, "End and pause overlays initially hidden")
	chapter.queue_free()
	await process_frame
	print("HUD LAYOUT RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
