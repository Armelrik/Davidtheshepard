extends Node3D
## A purely authored 3D vignette. No physics, collision, ammunition or targeting.
## The abstract meter owns success; presentation can only show its result.
signal finished

const Geometry := preload("res://scripts/world/geometry.gd")
const WINDUP := 0.72
const FLIGHT := 0.60
const FALL := 1.45
const MISS := 0.42
const VICTORY_HOLD := 0.95
const WIDE_FOV := 52.0
const VICTORY_FOV := 49.0

var actor: CharacterBody3D
var giant: Node3D
var follow_camera: Camera3D
var playing := false
var visible_flight := false
var victory_hold := false
var _active := false
var _elapsed := 0.0
var _result := false
var _strength := 0.0
var _shot_camera: Camera3D
var _orb: MeshInstance3D
var _sling: Node3D
var _visual: Node3D
var _skeleton: Skeleton3D
var _arm_bone := -1
var _lower_bone := -1
var _hand_bone := -1
var _saved_pose := Transform3D.IDENTITY
var _saved_rotation := Quaternion.IDENTITY
var _fallback_arm: Node3D
var _fallback_rotation := Vector3.ZERO
var _start := Vector3.ZERO
var _end := Vector3.ZERO

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shot_camera = Camera3D.new()
	_shot_camera.name = "DuelCamera"
	_shot_camera.fov = WIDE_FOV
	add_child(_shot_camera)
	_shot_camera.current = false
	_sling = Node3D.new()
	_sling.name = "StylisedSling"
	add_child(_sling)
	# Decorative folded strap; intentionally an abstract stage prop.
	var ring := TorusMesh.new()
	ring.inner_radius = 0.18
	ring.outer_radius = 0.23
	ring.rings = 12
	ring.ring_segments = 5
	Geometry.mesh(_sling, ring, Vector3.ZERO, Color("#785c45"), Vector3(0.65, 1.0, 1.0))
	_sling.hide()
	_orb = Geometry.sph(self, Vector3.ZERO, Vector3(0.32, 0.32, 0.32), Color("#e0d9c6"))
	_orb.name = "CinematicStone"
	_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_orb.hide()

## Keep exploration frozen while framing both characters.
func begin() -> void:
	if _active:
		return
	_active = true
	_shot_camera.fov = WIDE_FOV
	_visual = actor.get_node("Visual") as Node3D
	var aim := giant.global_position - actor.global_position
	if Vector2(aim.x, aim.z).length_squared() > 0.001:
		_visual.rotation.y = atan2(-aim.x, -aim.z)
	_prepare_arm()
	var mid := (actor.global_position + giant.global_position) * 0.5
	var separation := maxf(actor.global_position.distance_to(giant.global_position), 4.0)
	var viewport_size := get_viewport().get_visible_rect().size
	var aspect := maxf(viewport_size.x / maxf(viewport_size.y, 1.0), 0.30)
	var portrait_pull := maxf(1.0, 1.30 / aspect)
	_shot_camera.global_position = mid + Vector3(separation * 0.93, separation * 0.40, separation * 0.62) * portrait_pull
	_shot_camera.look_at(mid + Vector3.UP * 1.9)
	_shot_camera.make_current()

func throw(success: bool, strength: float) -> void:
	if not _active or playing:
		return
	playing = true
	_result = success
	_strength = strength
	_elapsed = 0.0
	victory_hold = false
	_shot_camera.fov = WIDE_FOV
	_orb.hide()
	visible_flight = false
	_sling.show()
	_start = _visual.global_position + Vector3.UP * 1.6
	# A fixed storybook arc to a cue beside the giant, or the open ground.
	# Strength parameter only selects the fictional result, never ballistic speed.
	_end = giant.global_position + (Vector3(0.0, 2.4, 0.9) if success else Vector3(-2.2 if _strength < 0.3 else 2.2, 0.4, 1.4))

func _prepare_arm() -> void:
	_skeleton = null
	for node in _visual.find_children("*", "Skeleton3D", true, false):
		if node is Skeleton3D and node.find_bone("upperarm_l") >= 0 and node.find_bone("lowerarm_l") >= 0 and node.find_bone("hand_l") >= 0:
			_skeleton = node
			break
	if is_instance_valid(_skeleton):
		_arm_bone = _skeleton.find_bone("upperarm_l")
		_lower_bone = _skeleton.find_bone("lowerarm_l")
		_hand_bone = _skeleton.find_bone("hand_l")
		_saved_pose = _skeleton.get_bone_global_pose(_arm_bone)
		_saved_rotation = _skeleton.get_bone_pose_rotation(_arm_bone)
	else:
		_fallback_arm = _visual.get_node_or_null("BodyRig/LeftShoulder") as Node3D
		if is_instance_valid(_fallback_arm):
			_fallback_rotation = _fallback_arm.rotation

func _pose_arm(weight: float, sweep: float) -> void:
	if is_instance_valid(_skeleton):
		var shoulder := _saved_pose.origin
		var elbow := _skeleton.get_bone_global_pose(_lower_bone).origin
		# Use absolute current rotation and a gentle visual gesture; no training model.
		var source := (elbow - shoulder).normalized()
		var target_world := _visual.global_basis * Vector3(-0.80, 0.65, sweep).normalized()
		var target := (_skeleton.global_basis.inverse() * target_world).normalized()
		_skeleton.set_bone_global_pose(_arm_bone, Transform3D(Basis(Quaternion(source, target)).slerp(Basis.IDENTITY, 1.0 - weight) * _skeleton.get_bone_global_pose(_arm_bone).basis, shoulder))
		_skeleton.force_update_all_bone_transforms()
		_sling.global_position = _skeleton.to_global(_skeleton.get_bone_global_pose(_hand_bone).origin)
	elif is_instance_valid(_fallback_arm):
		_fallback_arm.rotation = _fallback_rotation.lerp(Vector3(0.65 * sweep, 0.0, -2.0), weight)
		_sling.global_position = _fallback_arm.to_global(Vector3(0.0, -0.40, 0.0))
	else:
		_sling.global_position = _visual.to_global(Vector3(-0.40, 1.45, 0.0))

func _reset_arm() -> void:
	if is_instance_valid(_skeleton):
		_skeleton.set_bone_pose_rotation(_arm_bone, _saved_rotation)
		_skeleton.force_update_all_bone_transforms()
	elif is_instance_valid(_fallback_arm):
		_fallback_arm.rotation = _fallback_rotation

func _process(delta: float) -> void:
	if not playing:
		return
	_elapsed += delta
	if _elapsed < WINDUP:
		var t := clampf(_elapsed / WINDUP, 0.0, 1.0)
		_reset_arm()
		_pose_arm(smoothstep(0.0, 0.42, t), lerpf(0.50, -0.55, smoothstep(0.45, 1.0, t)))
		_sling.rotation_degrees = Vector3(25.0, -20.0, t * 225.0)
		_start = _sling.global_position
		return
	_sling.hide()
	if _elapsed < WINDUP + FLIGHT:
		var t := clampf((_elapsed - WINDUP) / FLIGHT, 0.0, 1.0)
		_reset_arm()
		_pose_arm(1.0 - smoothstep(0.0, 0.72, t), -0.75)
		_orb.show()
		visible_flight = true
		_orb.global_position = _start.lerp(_end, t) + Vector3.UP * sin(t * PI) * 0.85
		_orb.rotation.y = t * TAU
		return
	_orb.hide()
	_reset_arm()
	visible_flight = false
	var reaction := (_elapsed - WINDUP - FLIGHT) / (FALL if _result else MISS)
	if _result:
		# A brief quiet tableau: both characters stay framed, the camera
		# gently closes in, and the chapter waits before recording completion.
		var hold_time := maxf(0.0, _elapsed - WINDUP - FLIGHT - FALL)
		victory_hold = reaction >= 1.0
		_shot_camera.fov = lerpf(WIDE_FOV, VICTORY_FOV, smoothstep(0.0, VICTORY_HOLD, hold_time))
		giant.animate_defeat(minf(reaction, 0.99) if hold_time < VICTORY_HOLD else 1.0)
		if reaction < 1.0 or hold_time < VICTORY_HOLD:
			return
	else:
		giant.react_miss(reaction)
		if reaction < 1.0:
			return
		giant.reset_reaction()
	playing = false
	victory_hold = false
	finished.emit()

func end() -> void:
	playing = false
	visible_flight = false
	victory_hold = false
	_shot_camera.fov = WIDE_FOV
	_active = false
	_orb.hide()
	_sling.hide()
	_reset_arm()
	if is_instance_valid(giant):
		giant.reset_reaction()
	if is_instance_valid(follow_camera):
		follow_camera.make_current()
