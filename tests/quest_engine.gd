extends SceneTree

const State = preload("res://scripts/core/chapter_state.gd")
const Rules = preload("res://resources/quests/quest_rules.gd")
const DefaultRules = preload("res://resources/quests/chapter_one_rules.tres")
var checks := 0
var failures := 0
var transitions: Array[Vector2i] = []
var completions := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		push_error("FAIL: " + description)

func run() -> void:
	var model := State.new()
	model.objective_changed.connect(func(previous: int, next: int): transitions.append(Vector2i(previous, next)))
	model.chapter_completed.connect(func(): completions += 1)
	check(model.has_valid_rules(), "Default resource validated")
	check(model.stage == State.Stage.GATHER, "Starts at gather")
	check(State.TITLES.size() == State.Stage.COMPLETE + 1 and State.HINTS.size() == State.TITLES.size(), "Stable HUD API")
	for sample in [Vector2i(-1, 0), Vector2i(11, 0), Vector2i(9, -1), Vector2i(9, 10)]:
		check(not model.evaluate(sample.x, sample.y, true) and model.stage == State.Stage.GATHER, "Reject impossible counts %s" % sample)
	check(not model.evaluate(8, 8, true), "Gather rejects eight sheep")
	check(model.evaluate(9, 0, false) and model.stage == State.Stage.PASTURE, "Gather needs nine recruited but no destination")
	check(not model.evaluate(9, 8, true), "Pasture rejects insufficient nearby")
	check(not model.evaluate(9, 9, false), "Pasture rejects distance")
	check(model.evaluate(10, 9, true) and model.stage == State.Stage.WATER, "Pasture accepts nine nearby including early tenth")
	check(not model.evaluate(9, 8, true), "Water rejects insufficient nearby")
	check(not model.evaluate(9, 9, false), "Water rejects distance")
	check(model.evaluate(10, 10, true) and model.stage == State.Stage.LOST, "Water advances only one stage, despite ten sheep")
	check(not model.evaluate(9, 0, false), "Lost rejects fewer than ten")
	check(model.evaluate(10, 0, false) and model.stage == State.Stage.RETURN, "Lost accepts ten recruited, no required goal")
	check(not model.evaluate(10, 9, true), "Return rejects missing nearby sheep")
	check(not model.evaluate(10, 10, false), "Return rejects distance")
	check(not model.evaluate(9, 10, true), "Return rejects inconsistent counts")
	check(model.evaluate(10, 10, true) and model.stage == State.Stage.COMPLETE, "Return completes")
	check(not model.evaluate(10, 10, true) and not model.evaluate(0, 0, false), "Terminal idempotent")
	check(transitions == [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3), Vector2i(3, 4), Vector2i(4, 5)], "Exactly five ordered transition signals")
	check(completions == 1, "Completion signal emitted once")
	check(not model.restore_stage(-1) and not model.restore_stage(6) and model.stage == State.Stage.COMPLETE, "Invalid restoration rejected without mutation")
	model.stage = 999
	check(model.stage == State.Stage.COMPLETE, "Invalid direct stage write rejected")
	for stage_id in range(State.Stage.COMPLETE + 1):
		check(model.restore_stage(stage_id) and model.stage == stage_id, "Restores exact checkpoint %d" % stage_id)
	check(transitions.size() == 5 and completions == 1, "Restoration does not replay achievement signals")
	check(model.restore_stage(State.Stage.WATER) and model.evaluate(9, 9, true) and model.stage == State.Stage.LOST, "Resumed model follows same rules")
	var altered := DefaultRules.duplicate(true) as Rules
	altered.steps[0].minimum_recruited = 7
	var custom := State.new(altered)
	check(custom.has_valid_rules() and custom.evaluate(7, 0, false) and custom.stage == State.Stage.PASTURE, "Editor data controls threshold without code changes")
	var independent := State.new()
	check(not independent.evaluate(7, 0, false), "Default data unaffected")
	altered.steps[0].minimum_recruited = 2
	var snapshot := State.new(altered)
	altered.steps[0].minimum_recruited = 1
	check(not snapshot.evaluate(1, 0, false), "Running model snapshots resource")
	var invalid := DefaultRules.duplicate(true) as Rules
	invalid.steps[0].next_stage = State.Stage.WATER
	var rejected := State.new(invalid)
	check(not rejected.has_valid_rules() and not rejected.evaluate(10, 10, true) and not rejected.restore_stage(2), "Invalid transition graph fails closed")
	invalid = DefaultRules.duplicate(true) as Rules
	invalid.steps[2].minimum_nearby = 11
	check(not State.new(invalid).has_valid_rules(), "Invalid rule threshold rejected")
	invalid = DefaultRules.duplicate(true) as Rules
	invalid.steps[5].next_stage = 0
	check(not State.new(invalid).has_valid_rules(), "Terminal transition rejected")
	invalid = DefaultRules.duplicate(true) as Rules
	invalid.steps[1].id = invalid.steps[0].id
	check(not State.new(invalid).has_valid_rules(), "Duplicate rule IDs rejected")
	check(not State.new(null).has_valid_rules(), "Missing rules rejected")
	print("QUEST ENGINE RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
