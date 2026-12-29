extends Node3D
## Cosmetic rig only: procedural body animation and a ground-level call cue.
## The player and chapter keep all movement, collision and recruitment authority.

const RiggedVisualDriver := preload("res://scripts/player/rigged_visual_driver.gd")
const DavidLifeStage := preload("res://scripts/player/david_life_stage.gd")

const CALL_DURATION := 0.85
const PICKUP_DURATION := 0.68
const HIPS_HEIGHT := 0.66
const WALK_THRESHOLD := 0.08

@onready var body: Node3D = $BodyRig
@onready var head: Node3D = $BodyRig/HeadPivot
@onready var left_arm: Node3D = $BodyRig/LeftShoulder
@onready var right_arm: Node3D = $BodyRig/RightShoulder
@onready var left_elbow: Node3D = $BodyRig/LeftShoulder/Elbow
@onready var right_elbow: Node3D = $BodyRig/RightShoulder/Elbow
@onready var left_leg: Node3D = $LeftHip
@onready var right_leg: Node3D = $RightHip
@onready var left_knee: Node3D = $LeftHip/Knee
@onready var right_knee: Node3D = $RightHip/Knee
@onready var call_pulse: MeshInstance3D = $CallPulse
@onready var model_driver: RiggedVisualDriver = $RiggedModel

var _idle_phase := 0.0
var _stride := 0.0
var _walk_weight := 0.0
var _call_left := 0.0
var _pickup_left := 0.0
var _pulse_material: StandardMaterial3D
var _using_external_model := false
## Public cosmetic stage for chapter integration and verification.
var life_stage := DavidLifeStage.YOUNG
var _life_stage_visual := DavidLifeStage.new()

func _ready() -> void:
	# A unique material per instance avoids cross-instance cue alpha changes.
	_pulse_material = call_pulse.material_override.duplicate() as StandardMaterial3D
	call_pulse.material_override = _pulse_material
	call_pulse.hide()
	_sync_fallback()

func set_life_stage(value: int) -> void:
	life_stage = clampi(value, DavidLifeStage.YOUNG, DavidLifeStage.ELDER)
	if is_node_ready():
		_life_stage_visual.sync(model_driver, self, life_stage)

func play_call() -> void:
	_pickup_left = 0.0
	_call_left = CALL_DURATION
	call_pulse.scale = Vector3(0.45, 1.0, 0.45)
	_set_pulse_alpha(0.72)
	call_pulse.show()
	if model_driver.is_active():
		model_driver.play_call()

func play_pickup() -> bool:
	if model_driver.is_active():
		if not model_driver.play_pickup():
			return false
	else:
		# The original model is still a fully playable fallback: animate its
		# free hand without moving David or touching the imported skeleton.
		_pickup_left = PICKUP_DURATION
	_call_left = 0.0
	call_pulse.hide()
	return true

func update_pose(delta: float, planar_speed: float, nominal_speed: float) -> void:
	_sync_fallback()
	if _using_external_model:
		model_driver.update_pose(delta, planar_speed, nominal_speed)
	_idle_phase = fmod(_idle_phase + delta * 2.2, TAU)
	var walk_target := 0.0
	if planar_speed > WALK_THRESHOLD:
		walk_target = clampf(planar_speed / maxf(nominal_speed, 0.1), 0.0, 1.0)
		# Steps are distance-driven: no "walking in place" against a wall.
		_stride = fmod(_stride + planar_speed * 1.8 * delta, TAU)
	var smooth := 1.0 - exp(-12.0 * delta)
	_walk_weight = lerpf(_walk_weight, walk_target, smooth)
	var swing := sin(_stride) * _walk_weight

	left_leg.rotation.x = swing * 0.55
	right_leg.rotation.x = -swing * 0.55
	left_knee.rotation.x = -maxf(0.0, -swing) * 0.45
	right_knee.rotation.x = -maxf(0.0, swing) * 0.45

	# Soft idle breathing and walk weight shift, without moving the collision.
	var breath := sin(_idle_phase) * (1.0 - _walk_weight)
	body.position.y = absf(sin(_stride)) * 0.045 * _walk_weight + breath * 0.012
	body.rotation.z = cos(_stride) * 0.045 * _walk_weight
	head.rotation.z = -body.rotation.z * 0.6
	left_arm.rotation.x = lerpf(left_arm.rotation.x, -swing * 0.52, smooth)
	right_arm.rotation.x = lerpf(right_arm.rotation.x, swing * 0.18, smooth)
	right_arm.rotation.z = 0.12
	right_elbow.rotation.x = 0.08
	var call_blend := 0.0
	if _call_left > 0.0:
		var progress := 1.0 - _call_left / CALL_DURATION
		# An arm-up gesture overlays gait: walking and turning continue.
		call_blend = minf(clampf(progress / 0.18, 0.0, 1.0), clampf((1.0 - progress) / 0.22, 0.0, 1.0))
		_update_call_pulse(progress)
		_call_left = maxf(0.0, _call_left - delta)
	else:
		call_pulse.hide()

	left_arm.rotation.z = lerpf(-0.15, -2.05, call_blend)
	left_elbow.rotation.x = lerpf(0.05, 0.65, call_blend)
	head.rotation.x = lerpf(0.0, -0.08, call_blend)

	# Short, non-blocking pickup overlay on the original rig. Bend around
	# the waist, not the feet, and never move the visual/root collision.
	var pickup_blend := 0.0
	if _pickup_left > 0.0:
		_pickup_left = maxf(0.0, _pickup_left - delta)
		var progress := 1.0 - _pickup_left / PICKUP_DURATION
		pickup_blend = smoothstep(0.0, 0.30, progress) * (1.0 - smoothstep(0.57, 1.0, progress))
	body.rotation.x = -0.46 * pickup_blend
	var pivot := Vector3(0, HIPS_HEIGHT, 0)
	var correction := pivot - pivot.rotated(Vector3.RIGHT, body.rotation.x)
	body.position.y += correction.y
	body.position.z = correction.z
	left_arm.rotation.x = lerpf(left_arm.rotation.x, 0.48, pickup_blend)
	left_arm.rotation.z = lerpf(left_arm.rotation.z, -0.08, pickup_blend)
	left_elbow.rotation.x = lerpf(left_elbow.rotation.x, 0.12, pickup_blend)
	head.rotation.x = lerpf(head.rotation.x, -0.16, pickup_blend)

func _sync_fallback() -> void:
	# Cheap no-op unless a stage or mount changes. Also handles rebuilds.
	_life_stage_visual.sync(model_driver, self, life_stage)
	var active := model_driver.is_active()
	model_driver.visible = active
	if active == _using_external_model:
		return
	_using_external_model = active
	_pickup_left = 0.0
	body.visible = not active
	left_leg.visible = not active
	right_leg.visible = not active

func _update_call_pulse(progress: float) -> void:
	var radius := lerpf(0.45, 2.8, progress)
	call_pulse.scale = Vector3(radius, 1.0, radius)
	_set_pulse_alpha(0.72 * (1.0 - progress))

func _set_pulse_alpha(alpha: float) -> void:
	var tint := _pulse_material.albedo_color
	tint.a = clampf(alpha, 0.0, 1.0)
	_pulse_material.albedo_color = tint
