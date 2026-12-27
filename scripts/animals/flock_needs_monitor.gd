extends Node
## Samples the live bodies once per simulated second, independently of quest progression.
## Owns one transient SheepNeeds state per configured sheep ID and never mutates bodies.

signal summary_changed(text: String)

const SheepNeeds := preload("res://scripts/animals/sheep_needs.gd")
const SAMPLE_SECONDS := 1.0
const ZONE_RADIUS := 12.0

var _animals: Dictionary = {}
var _states: Dictionary = {}
var _pasture := Vector3.ZERO
var _water := Vector3.ZERO
var _pen := Vector3.ZERO
var _elapsed := 0.0
var _last_summary := "Brebis : aucun suivi"

func _init() -> void:
	name = "FlockNeedsMonitor"
	process_mode = Node.PROCESS_MODE_PAUSABLE

func configure(animals: Array[CharacterBody3D], pasture: Vector3, water: Vector3, pen: Vector3) -> void:
	# Each chapter (and reconfiguration) gets fresh, separate transient state.
	_animals.clear()
	_states.clear()
	_pasture = pasture
	_water = water
	_pen = pen
	_elapsed = 0.0
	for animal in animals:
		if not is_instance_valid(animal):
			continue
		var id = animal.get("sheep_id")
		if not (id is int) or id < 0 or _animals.has(id):
			continue
		_animals[id] = animal
		_states[id] = SheepNeeds.new()
	_publish_summary()

func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	_elapsed += delta
	if _elapsed + 0.000001 < SAMPLE_SECONDS:
		return
	# Physics delta, not wall-clock time; consume each complete fixed sample.
	while _elapsed + 0.000001 >= SAMPLE_SECONDS:
		_elapsed = maxf(0.0, _elapsed - SAMPLE_SECONDS)
		_sample()
	_publish_summary()

func needs_for(sheep_id: int) -> Dictionary:
	if not _is_live(sheep_id):
		return {}
	return _states[sheep_id].snapshot()

func snapshot() -> Dictionary:
	var result := {
		"count": 0,
		"hungry_count": 0,
		"thirsty_count": 0,
		"tired_count": 0,
		"average_satiety": 0.0,
		"average_hydration": 0.0,
		"average_energy": 0.0,
	}
	for id in _animals:
		if not _is_live(id):
			continue
		var state: Dictionary = _states[id].snapshot()
		result.count += 1
		result.hungry_count += int(state.satiety < SheepNeeds.ATTENTION_THRESHOLD)
		result.thirsty_count += int(state.hydration < SheepNeeds.ATTENTION_THRESHOLD)
		result.tired_count += int(state.energy < SheepNeeds.ATTENTION_THRESHOLD)
		result.average_satiety += state.satiety
		result.average_hydration += state.hydration
		result.average_energy += state.energy
	if result.count > 0:
		result.average_satiety /= result.count
		result.average_hydration /= result.count
		result.average_energy /= result.count
	return result

func summary_text() -> String:
	# Cheap per-frame HUD lookup; the count text changes only on a needs sample.
	return _last_summary

func _format_summary() -> String:
	var info := snapshot()
	if info.count == 0:
		return "Brebis : aucun suivi"
	if info.hungry_count + info.thirsty_count + info.tired_count == 0:
		return "Brebis : tous les besoins couverts"
	return "Brebis à aider : faim %d · soif %d · fatigue %d" % [info.hungry_count, info.thirsty_count, info.tired_count]

func _is_live(id: int) -> bool:
	var animal = _animals.get(id)
	return is_instance_valid(animal) and animal.is_inside_tree() and not animal.is_queued_for_deletion()

func _sample() -> void:
	for id in _animals:
		if not _is_live(id):
			continue
		var animal: CharacterBody3D = _animals[id]
		var position := animal.global_position
		var velocity := animal.get_real_velocity()
		var speed := Vector2(velocity.x, velocity.z).length()
		_states[id].advance(SAMPLE_SECONDS,
			_in_zone(position, _pasture),
			_in_zone(position, _water),
			_in_zone(position, _pen),
			speed)

func _in_zone(position: Vector3, centre: Vector3) -> bool:
	# Ignore jump/floor height; chapter landmarks represent horizontal areas in metres.
	return Vector2(position.x - centre.x, position.z - centre.z).length_squared() <= ZONE_RADIUS * ZONE_RADIUS

func _publish_summary() -> void:
	var latest := _format_summary()
	if latest != _last_summary:
		_last_summary = latest
		summary_changed.emit(latest)
