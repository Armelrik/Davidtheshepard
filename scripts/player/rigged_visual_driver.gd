extends Node3D
## Cosmetic adapter for an imported (in-place) animated model. No collision,
## input, movement, quest, or recruitment authority lives here.
## Without a valid assigned scene the caller keeps its original visual.

const WALK_THRESHOLD := 0.08
const STUDIO_CAST_PATH := "res://assets/models/quaternius/"

@export_group("Modèle 3D optionnel")
@export var model_scene: PackedScene
@export_range(0.01, 50.0, 0.01) var model_scale := 1.0
@export var model_offset := Vector3.ZERO
@export_range(-180.0, 180.0, 1.0) var model_yaw_degrees := 0.0

@export_group("Animations de la scène importée")
## Relative to the imported scene root. Leave empty to auto-detect a single player.
@export var animation_player_path: NodePath
@export var idle_animation: StringName = &"idle"
@export var walk_animation: StringName = &"walk"
@export var run_animation: StringName = &"run"
@export var call_animation: StringName = &"call"
@export var pickup_animation: StringName = &""
@export_range(0.0, 0.5, 0.01) var blend_seconds := 0.12
@export_range(0.4, 1.0, 0.01) var run_speed_ratio := 0.9
@export_range(0.1, 3.0, 0.1) var maximum_call_seconds := 1.5

var _mount: Node3D
var _animation: AnimationPlayer
var _locomotion: StringName = &""
var _call_left := 0.0
var validation_message := ""

func _ready() -> void:
	rebuild()

## Assign the exported properties in the editor (preferred), or assign them and
## call rebuild() on an existing driver. False means continue using the fallback.
func rebuild() -> bool:
	_clear_model()
	validation_message = ""
	if model_scene == null:
		validation_message = "Aucun modèle : visuel original conservé."
		return false
	if not is_finite(model_scale) or model_scale <= 0.0 or not model_offset.is_finite() or not is_finite(model_yaw_degrees):
		validation_message = "Transformation du modèle invalide."
		return false
	if not model_scene.can_instantiate():
		validation_message = "La scène du modèle est vide."
		return false
	var node := model_scene.instantiate()
	if not node is Node3D:
		node.free()
		validation_message = "La scène du modèle doit avoir une racine Node3D."
		return false
	if _contains_non_visual_node(node):
		node.free()
		validation_message = "La scène du modèle doit être purement visuelle (sans script, collision, caméra, lumière ou autre contrôle autonome)."
		return false
	if not _contains_mesh(node):
		node.free()
		validation_message = "Aucun maillage 3D dans la scène du modèle."
		return false
	var players: Array[AnimationPlayer] = []
	_collect_players(node, players)
	var selected: AnimationPlayer
	if not animation_player_path.is_empty():
		selected = node.get_node_or_null(animation_player_path) as AnimationPlayer
		if selected != null and not (selected in players):
			selected = null
	elif players.size() == 1:
		selected = players[0]
	var animation_root := selected.get_node_or_null(selected.root_node) if selected != null else null
	if animation_root == null or not (animation_root == node or node.is_ancestor_of(animation_root)):
		node.free()
		validation_message = "AnimationPlayer introuvable, ambigu ou hors du modèle."
		return false
	if idle_animation == walk_animation or not _has_valid_animation(selected, idle_animation) or not _has_valid_animation(selected, walk_animation):
		node.free()
		validation_message = "AnimationPlayer introuvable/ambigu, ou clips idle et marche invalides."
		return false

	# Runtime-only matte finish for the approved CC0 cast. Imported resources
	# and textures remain untouched; generic replacement models keep their finish.
	if _is_studio_cast():
		_apply_cast_finish(node, {})

	# Keep unrelated animation players inactive and avoid automatic autoplay before
	# configuring the selected one. Only the cosmetic model is ever transformed.
	for player in players:
		player.autoplay = ""
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		player.active = player == selected
	_mount = Node3D.new()
	_mount.name = "ImportedModel"
	_mount.position = model_offset
	_mount.scale = Vector3.ONE * model_scale
	_mount.rotation_degrees.y = model_yaw_degrees
	_mount.add_child(node)
	add_child(_mount)
	_animation = selected
	_play(idle_animation, 0.0)
	_locomotion = idle_animation
	validation_message = "Modèle animé actif."
	return true

## The approved cast is the only one with these authored material roles.
func _is_studio_cast() -> bool:
	return model_scene != null and model_scene.resource_path.begins_with(STUDIO_CAST_PATH)

## Share duplicates inside one actor (arms/tunic/boots may use the same material),
## never between actors. Preserve albedo, normal and AO textures and eye highlights.
func _apply_cast_finish(node: Node, cache: Dictionary) -> void:
	if node is MeshInstance3D and node.mesh != null:
		var mesh := node as MeshInstance3D
		for surface in range(mesh.mesh.get_surface_count()):
			var source := mesh.get_active_material(surface) as StandardMaterial3D
			if source == null:
				continue
			var role := source.resource_name.to_lower()
			var roughness: float
			var specular: float
			if role.begins_with("mi_peasant"):
				roughness = 0.94
				specular = 0.16
			elif role.begins_with("mi_superhero"):
				roughness = 0.86
				specular = 0.22
			elif role.begins_with("mi_hair"):
				roughness = 0.94
				specular = 0.18
			elif role == "olivewood":
				roughness = 0.90
				specular = 0.19
			else:
				continue
			var key := source.get_instance_id()
			if not cache.has(key):
				var matte := source.duplicate(false) as StandardMaterial3D
				matte.metallic = 0.0
				matte.metallic_texture = null
				matte.metallic_specular = specular
				matte.roughness = roughness
				matte.roughness_texture = null
				cache[key] = matte
			mesh.set_surface_override_material(surface, cache[key])
	for child in node.get_children():
		_apply_cast_finish(child, cache)

func is_active() -> bool:
	return is_instance_valid(_mount) and is_instance_valid(_animation) and _animation.active

func current_clip() -> StringName:
	return StringName(_animation.current_animation) if is_active() else &""

func is_calling() -> bool:
	return is_active() and _call_left > 0.0

func play_call() -> bool:
	return _play_gesture(call_animation)

func play_pickup() -> bool:
	return _play_gesture(pickup_animation)

func _play_gesture(clip: StringName) -> bool:
	if not is_active() or not _has_valid_animation(_animation, clip) or clip == idle_animation or clip == walk_animation or clip == run_animation:
		return false
	# Gesture remains cosmetic and never changes gameplay or root motion.
	var duration := _animation.get_animation(clip).length
	_call_left = minf(duration, maxf(0.1, maximum_call_seconds))
	_animation.speed_scale = 1.0
	if _animation.current_animation == String(clip) and _animation.is_playing():
		_animation.seek(0.0, true)
	else:
		_play(clip, blend_seconds)
	return true

func update_pose(delta: float, planar_speed: float, nominal_speed: float) -> void:
	if not is_active() or not is_finite(delta) or delta < 0.0:
		return
	var speed := maxf(planar_speed, 0.0) if is_finite(planar_speed) else 0.0
	var nominal := maxf(nominal_speed, 0.1) if is_finite(nominal_speed) else 0.1
	var ratio := speed / nominal
	var desired := idle_animation
	if speed > WALK_THRESHOLD:
		desired = walk_animation
		# Hysteresis avoids repeatedly crossing from walk to run near the threshold.
		var threshold := run_speed_ratio - (0.10 if _locomotion == run_animation else 0.0)
		if ratio >= threshold and run_animation != call_animation and _has_valid_animation(_animation, run_animation) and run_animation != idle_animation and run_animation != walk_animation:
			desired = run_animation
	_locomotion = desired

	if _call_left > 0.0:
		var step := minf(delta, _call_left)
		_animation.advance(step)
		_call_left = maxf(0.0, _call_left - step)
		if _call_left > 0.0 and _animation.is_playing():
			return
		_call_left = 0.0
		delta -= step

	# A non-looping idle/walk/run clip can still be used: repeat it on completion.
	# Looping in-place clips are strongly recommended for seamless locomotion.
	if _animation.current_animation != String(desired) or not _animation.is_playing():
		_play(desired, blend_seconds if _animation.is_playing() else 0.0)
	_animation.speed_scale = clampf(ratio / (1.0 if desired == run_animation else 0.6), 0.5, 1.5) if desired != idle_animation else 1.0
	_animation.advance(delta)

func _play(clip: StringName, blend: float) -> void:
	_animation.play(clip, maxf(0.0, blend))
	_animation.advance(0.0)

func _clear_model() -> void:
	_animation = null
	_call_left = 0.0
	_locomotion = &""
	if is_instance_valid(_mount):
		remove_child(_mount)
		_mount.queue_free()
	_mount = null

static func _has_valid_animation(player: AnimationPlayer, clip: StringName) -> bool:
	if clip.is_empty() or not player.has_animation(clip):
		return false
	var animation := player.get_animation(clip)
	if animation == null or animation.length <= 0.0 or not is_finite(animation.length):
		return false
	# This adapter is for visual-only animation tracks, never method/audio calls.
	for index in range(animation.get_track_count()):
		var kind := animation.track_get_type(index)
		if kind == Animation.TYPE_METHOD or kind == Animation.TYPE_AUDIO or kind == Animation.TYPE_ANIMATION:
			return false
		# Reject absolute paths or parent escapes (including access to the actor).
		var target := animation.track_get_path(index)
		if target.is_absolute():
			return false
		for name_index in range(target.get_name_count()):
			if target.get_name(name_index) == &"..":
				return false
	return true

static func _contains_non_visual_node(node: Node) -> bool:
	if node.get_script() != null or node is CollisionObject3D or node is Camera3D or node is WorldEnvironment or node is Light3D or node is AnimationTree or node is NavigationRegion3D or node is NavigationObstacle3D or node is AudioStreamPlayer3D:
		return true
	for child in node.get_children():
		if _contains_non_visual_node(child):
			return true
	return false

static func _contains_mesh(node: Node) -> bool:
	if node is MeshInstance3D and node.mesh != null:
		return true
	for child in node.get_children():
		if _contains_mesh(child):
			return true
	return false

static func _collect_players(node: Node, result: Array[AnimationPlayer]) -> void:
	if node is AnimationPlayer:
		result.append(node)
	for child in node.get_children():
		_collect_players(child, result)
