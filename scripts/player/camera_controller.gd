extends Camera3D
## Mouse-controlled orbit with smooth camera movement and a solid-world sphere sweep.
## The player and flock are deliberately excluded from the collision mask.

const DEFAULT_DISTANCE := 17.0
const DEFAULT_ELEVATION := deg_to_rad(35.0)
const MIN_DISTANCE := 6.5
const MAX_DISTANCE := 22.0
const MIN_ELEVATION := deg_to_rad(20.0)
const MAX_ELEVATION := deg_to_rad(65.0)
const FOCUS_HEIGHT := 1.05
const CAMERA_RADIUS := 0.32

@export_range(0.001, 0.012, 0.001) var orbit_sensitivity := 0.004
var target: Node3D
var yaw := 0.0
var elevation := DEFAULT_ELEVATION
var distance := DEFAULT_DISTANCE
var requested_yaw := 0.0
var requested_elevation := DEFAULT_ELEVATION
var requested_distance := DEFAULT_DISTANCE
var _initialized := false
var _sphere := SphereShape3D.new()

func _ready() -> void:
	fov = 52.0
	near = 0.08
	_sphere.radius = CAMERA_RADIUS

func set_target(node: Node3D) -> void:
	target = node
	_initialized = false

func orbit(relative: Vector2) -> void:
	requested_yaw = wrapf(requested_yaw - relative.x * orbit_sensitivity, -PI, PI)
	requested_elevation = clampf(requested_elevation - relative.y * orbit_sensitivity, MIN_ELEVATION, MAX_ELEVATION)

func zoom(steps: float) -> void:
	requested_distance = clampf(requested_distance - steps * 1.5, MIN_DISTANCE, MAX_DISTANCE)

func reset_view() -> void:
	requested_yaw = 0.0
	requested_elevation = DEFAULT_ELEVATION
	requested_distance = DEFAULT_DISTANCE

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
		orbit(event.relative)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom(1.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom(-1.0)
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_C:
		reset_view()

func update_follow(delta: float) -> void:
	if not is_instance_valid(target):
		return
	var alpha := 1.0 - exp(-10.0 * delta)
	yaw = lerp_angle(yaw, requested_yaw, alpha)
	elevation = lerpf(elevation, requested_elevation, alpha)
	distance = lerpf(distance, requested_distance, alpha)
	var focus := target.global_position + Vector3.UP * FOCUS_HEIGHT
	var offset := Vector3(sin(yaw) * cos(elevation), sin(elevation), cos(yaw) * cos(elevation)) * distance
	var desired := focus + offset
	# Smooth position before clamping. Retraction is immediate, recovery is smooth.
	var candidate := desired if not _initialized else global_position.lerp(desired, alpha)
	var travel := candidate - focus
	if travel.length() < 0.1:
		travel = offset.normalized() * 0.1
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _sphere
	query.transform = Transform3D(Basis.IDENTITY, focus)
	query.motion = travel
	query.collision_mask = 1
	query.collide_with_bodies = true
	query.collide_with_areas = false
	var fractions := get_world_3d().direct_space_state.cast_motion(query)
	var safe := clampf(fractions[0], 0.0, 1.0) if fractions.size() >= 2 else 1.0
	global_position = focus + travel * safe
	if global_position.distance_to(focus) > 0.005:
		look_at(focus)
	_initialized = true
