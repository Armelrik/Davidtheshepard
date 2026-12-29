extends Node3D
## Reusable local NPC: optional dialogue and opt-in deterministic local routine.
const DialogueData = preload("res://resources/dialogues/dialogue_data.gd")
const DialoguePresenter = preload("res://scripts/narrative/dialogue_presenter.gd")
const Geometry = preload("res://scripts/world/geometry.gd")
const Interaction = preload("res://scripts/player/interaction.gd")
const MobileControls = preload("res://scripts/ui/mobile_controls.gd")
const NavigationMap := preload("res://scripts/animals/obstacle_navigation.gd")
const NPCVisual := preload("res://scripts/narrative/npc_rigged_visual.gd")
const CastStyle := preload("res://scripts/narrative/npc_cast_style.gd")
const CHARACTER_MODELS := "res://assets/models/quaternius/"
const WALK_SPEED := 1.25
const STOP_RADIUS := 4.0
const INITIAL_WAIT := 2.0
const STOP_WAIT := 1.2
const MAX_OFFSET := 12.0

@export var dialogue_resource: DialogueData
@export var visual_override: PackedScene
## Disable automatic CC0 models for an authored placeholder or QA fixture.
@export var use_character_model := true
## Local XZ offsets from initial NPC location; must start at zero. A closed
## route is accepted only when every leg is clear of the world colliders.
@export var routine_offsets: PackedVector3Array = PackedVector3Array()
@export var routine_initial_wait := INITIAL_WAIT
var presenter: DialoguePresenter
var actor: Node3D
var interaction_enabled := true
var _visual: Node3D
var _rigged: NPCVisual
var _nameplate: Label3D
var _prompt: Label3D
var _arms: Array[Node3D] = []
var _feet: Array[MeshInstance3D] = []
var _route: PackedVector3Array = PackedVector3Array()
var _route_checked := false
var _route_index := 1
var _dwell := INITIAL_WAIT
var _walking := false
var _step := 0.0
var _idle := 0.0
var _walk_blend := 0.0
var _head_pivot: Node3D
var _placeholder_expression: PlaceholderExpression
var _cast_role: StringName = &""

# Keep only the original head pivot alive while the modal freezes gameplay.
# No change to arms, feet, root transforms or custom visual_override models.
class PlaceholderExpression extends Node:
	var head: Node3D
	var presenter: DialoguePresenter
	var data: DialogueData
	var selected := false
	var _last_line := -1
	var _elapsed := 0.0

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func clear() -> void:
		selected = false
		_last_line = -1
		if is_instance_valid(head):
			head.rotation.x = 0.0

	func _process(delta: float) -> void:
		if not selected or not is_instance_valid(head) or not is_instance_valid(presenter) or not get_tree().paused or not presenter.is_active() or presenter.current != data:
			clear()
			return
		if not is_finite(delta) or delta <= 0.0:
			return
		if _last_line != presenter.line_index:
			_last_line = presenter.line_index
			_elapsed = 0.0
		_elapsed = minf(NPCVisual.NOD_SECONDS, _elapsed + delta)
		head.rotation.x = NPCVisual.acknowledgement(_elapsed)

func _ready() -> void:
	# Lock the identity before the first scene import; later dialogue IDs may
	# change (chapter conclusions) without physically recasting the character.
	_cast_role = _resolve_cast_role()
	add_to_group(Interaction.TARGET_GROUP)
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	if visual_override != null:
		var model := visual_override.instantiate()
		if model is Node3D:
			_visual.add_child(model)
		else:
			model.free()
			_build_placeholder()
	elif not _try_character_model():
		_build_placeholder()
	_nameplate = _label(dialogue_resource.speaker_name if dialogue_resource != null else "Villageois", 2.45, 28, Color("#f1f5f2"))
	_prompt = _label("Parler" if MobileControls.enabled() else "E : parler", 2.12, 24, Color("#d7eee3"))
	_prompt.hide()
	if not is_instance_valid(actor):
		# Integration normally assigns actor directly; a packed scene can also
		# discover a player sibling through the existing Interaction child.
		for child in get_parent().get_children():
			if child is Node3D and child != self and child.has_node("Interaction"):
				actor = child
				break

## Stable role independent of changes to the current dialogue page or text.
func _resolve_cast_role() -> StringName:
	if dialogue_resource == null:
		return &"villager"
	return CastStyle.role_for(dialogue_resource.dialogue_id, dialogue_resource.speaker_name)

func character_role() -> StringName:
	return _cast_role if not _cast_role.is_empty() else _resolve_cast_role()

## Only the approved local cast is eligible for story tailoring.
func character_model_path() -> String:
	return CastStyle.model_path(character_role())

func has_rigged_visual() -> bool:
	return is_instance_valid(_rigged) and _rigged.is_active()

func rigged_clip() -> StringName:
	return _rigged.current_clip() if has_rigged_visual() else &""

func _try_character_model() -> bool:
	if not use_character_model:
		return false
	var path := character_model_path()
	# Missing optional assets or incompatible scene imports must never break
	# a chapter or interaction; display the original procedural NPC instead.
	if not ResourceLoader.exists(path, "PackedScene"):
		return false
	var scene := ResourceLoader.load(path, "PackedScene") as PackedScene
	if scene == null:
		return false
	var driver := NPCVisual.new()
	driver.name = "RiggedModel"
	driver.model_scene = scene
	driver.model_scale = 1.0
	# NPCs orient the visual toward +Z; David's controller uses -Z.
	driver.model_yaw_degrees = 0.0
	driver.idle_animation = &"Idle"
	driver.walk_animation = &"Walk"
	driver.run_animation = &""
	driver.call_animation = &""
	driver.presenter = presenter
	driver.dialogue_resource = dialogue_resource
	driver.requires_dialogue_selection = true
	_visual.add_child(driver)
	if not driver.is_active():
		_visual.remove_child(driver)
		driver.queue_free()
		return false
	_rigged = driver
	CastStyle.apply(driver._mount, character_role())
	return true

func can_interact(candidate: Node3D) -> bool:
	if not interaction_enabled:
		return false
	if not is_instance_valid(candidate) or not candidate.is_inside_tree() or not is_instance_valid(presenter):
		return false
	if is_instance_valid(actor) and candidate != actor:
		return false
	var parent := get_parent()
	return parent != null and parent.is_ancestor_of(candidate) and global_position.distance_squared_to(candidate.global_position) <= Interaction.TARGET_RADIUS * Interaction.TARGET_RADIUS and presenter.can_open(dialogue_resource)

func interact(candidate: Node3D) -> bool:
	if not can_interact(candidate):
		return false
	if not presenter.open_dialogue(dialogue_resource):
		return false
	# This actor alone owns the gesture, even if another NPC uses the same
	# dialogue resource. The presenter still owns all pause and dialogue state.
	if not presenter.dialogue_closed.is_connected(_on_dialogue_closed):
		presenter.dialogue_closed.connect(_on_dialogue_closed)
	if has_rigged_visual():
		_rigged.select_for_dialogue()
	if is_instance_valid(_placeholder_expression):
		_placeholder_expression.presenter = presenter
		_placeholder_expression.data = dialogue_resource
		_placeholder_expression.selected = true
	return true

func _on_dialogue_closed(_id: StringName, _completed: bool) -> void:
	if has_rigged_visual():
		_rigged.deselect_dialogue()
	if is_instance_valid(_placeholder_expression):
		_placeholder_expression.clear()

## Read-only routine status for the integration and tests.
func routine_is_valid() -> bool:
	return not _route.is_empty()

func is_walking() -> bool:
	return _walking

func _validate_route() -> void:
	_route_checked = true
	if routine_offsets.size() < 2 or routine_offsets.size() > 12:
		return
	if routine_offsets[0] != Vector3.ZERO:
		return
	var scope := get_parent() as Node3D
	if scope == null:
		return
	var nav: RefCounted = NavigationMap.for_scope(scope, 1)
	# Failing closed avoids walking out of an unbounded or unprepared world.
	if not nav.has_bounds:
		return
	var candidate := PackedVector3Array()
	for offset in routine_offsets:
		if not offset.is_finite() or not is_zero_approx(offset.y) or offset.length() > MAX_OFFSET:
			return
		var point := scope.to_global(position + offset)
		if not is_equal_approx(point.y, global_position.y):
			return
		candidate.append(point)
	for index in range(candidate.size()):
		var start := NavigationMap.planar(candidate[index])
		var finish := NavigationMap.planar(candidate[(index + 1) % candidate.size()])
		if start.distance_to(finish) < 0.2 or not nav.segment_clear(start, finish):
			return
	_route = candidate
	_dwell = clampf(routine_initial_wait, 0.0, 20.0) if is_finite(routine_initial_wait) else INITIAL_WAIT

func _physics_process(delta: float) -> void:
	if not _route_checked:
		_validate_route()
	_walking = false
	# Stop outside the interaction radius, including during any active modal.
	# Nodes inherit pausable processing; the explicit guard also covers tests.
	if get_tree().paused or _route.is_empty() or not is_finite(delta) or delta <= 0.0:
		return
	if is_instance_valid(actor) and actor.global_position.distance_squared_to(global_position) <= STOP_RADIUS * STOP_RADIUS:
		return
	if _dwell > 0.0:
		_dwell = maxf(0.0, _dwell - delta)
		return
	var target := _route[_route_index]
	var difference := target - global_position
	global_position = global_position.move_toward(target, WALK_SPEED * delta)
	_walking = true
	if difference.length_squared() > 0.00001:
		var yaw := atan2(difference.x, difference.z)
		_visual.rotation.y = lerp_angle(_visual.rotation.y, yaw, clampf(delta * 6.0, 0.0, 1.0))
	if global_position.is_equal_approx(target):
		_route_index = (_route_index + 1) % _route.size()
		_dwell = STOP_WAIT

func _process(delta: float) -> void:
	var nearby := can_interact(actor)
	_prompt.visible = nearby
	if is_instance_valid(actor):
		var difference := actor.global_position - global_position
		var distance := difference.length()
		_nameplate.visible = distance < 15.0
		if distance <= STOP_RADIUS and distance > 0.01:
			var yaw := atan2(difference.x, difference.z)
			_visual.rotation.y = lerp_angle(_visual.rotation.y, yaw, clampf(delta * 6.0, 0.0, 1.0))
	if has_rigged_visual():
		_rigged.update_pose(delta, WALK_SPEED if _walking else 0.0, WALK_SPEED)
	else:
		_animate_placeholder(delta)

func _animate_placeholder(delta: float) -> void:
	# User-supplied visual_override models keep their authored animation poses.
	if _arms.is_empty():
		return
	_idle = fmod(_idle + delta * 1.7, TAU)
	_step = fmod(_step + delta * 7.5, TAU)
	_walk_blend = move_toward(_walk_blend, 1.0 if _walking else 0.0, delta * 4.0)
	var stride := sin(_step) * _walk_blend
	_visual.position.y = absf(stride) * 0.024 + sin(_idle) * 0.006
	for i in range(_arms.size()):
		var sign := -1.0 if i == 0 else 1.0
		_arms[i].rotation.x = sign * stride * 0.26 + sin(_idle) * 0.025
		_feet[i].position.y = 0.12 + maxf(0.0, stride * sign) * 0.065
		_feet[i].position.z = 0.02 + stride * sign * 0.14

func _label(caption: String, height: float, font_size: int, color: Color) -> Label3D:
	var text := Label3D.new()
	text.text = caption
	text.position.y = height
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.font_size = font_size
	text.outline_size = 6
	text.modulate = color
	text.pixel_size = 0.0045
	add_child(text)
	return text

func _build_placeholder() -> void:
	# Deliberate temporary original meshes, replace visual_override with an
	# approved rigged model without changing interaction or dialogue identity.
	var elder := dialogue_resource != null and dialogue_resource.dialogue_id == &"jesse_greeting"
	var skin := Color("#b17c56")
	var robe := CastStyle.fallback_fabric(character_role(), Color("#c4a26a") if elder else Color("#b76d43"))
	var accent := Color("#69533d") if elder else Color("#547a74")
	var hair := Color("#6a5a46") if elder else Color("#453a2d")
	Geometry.cylinder(_visual, Vector3(0, 0.98, 0), 0.29, 0.43, 1.27, robe, 10)
	Geometry.cylinder(_visual, Vector3(0, 1.09, 0), 0.33, 0.35, 0.11, accent, 10)
	_head_pivot = Node3D.new()
	_head_pivot.name = "HeadPivot"
	_head_pivot.position = Vector3(0, 1.62, 0)
	_visual.add_child(_head_pivot)
	Geometry.sph(_head_pivot, Vector3(0, 0.17, 0), Vector3(0.55,0.65,0.52), skin)
	Geometry.sph(_head_pivot, Vector3(0, 0.39,-0.01), Vector3(0.57,0.28,0.54), hair)
	Geometry.sph(_head_pivot, Vector3(0, 0.15,0.26), Vector3(0.12,0.14,0.12), skin.lightened(0.06))
	if elder:
		Geometry.sph(_head_pivot, Vector3(0, -0.04,0.19), Vector3(0.45,0.32,0.27), hair)
	_placeholder_expression = PlaceholderExpression.new()
	_placeholder_expression.name = "DialogueExpression"
	_placeholder_expression.head = _head_pivot
	_visual.add_child(_placeholder_expression)
	for side in [-1, 1]:
		var arm_pivot := Node3D.new()
		arm_pivot.position = Vector3(side * 0.31, 1.42, 0)
		_visual.add_child(arm_pivot)
		_arms.append(arm_pivot)
		var shoulder := Geometry.sph(arm_pivot, Vector3.ZERO, Vector3(0.25,0.34,0.29), accent)
		shoulder.rotation.z = side * 0.17
		var arm := Geometry.cylinder(arm_pivot, Vector3(side * 0.09,-0.30,0.04), 0.095, 0.08, 0.53, skin, 7)
		arm.rotation.z = side * 0.17
		Geometry.sph(arm_pivot, Vector3(side * 0.13,-0.56,0.05), Vector3(0.19,0.24,0.18), skin)
		Geometry.sph(_head_pivot, Vector3(side * 0.105,0.21,0.23), Vector3(0.075,0.075,0.042), Color("#302b22"))
		_feet.append(Geometry.box(_visual, Vector3(side * 0.16,0.12,0.02), Vector3(0.21,0.22,0.39), Color("#67503b")))
