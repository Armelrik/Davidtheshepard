extends CharacterBody3D

const Geometry = preload("res://scripts/world/geometry.gd")
const Steering = preload("res://scripts/animals/flock_controller.gd")
const ObstacleRoute := preload("res://scripts/animals/obstacle_route.gd")
const SheepVisual := preload("res://scripts/animals/sheep_visual.gd")
const GRAZE_SPEED := 0.8
const ACCELERATION := 18.0
const BRAKING := 20.0
@export var sheep_id := 0
var following := false
var leader: Node3D
var home := Vector3.ZERO
var visual: SheepVisual
var phase := 0.0
var lost_marker: MeshInstance3D
var _route := ObstacleRoute.new()

func _ready() -> void:
	home = global_position
	add_to_group(Steering.GROUP)
	phase = float(sheep_id) * 1.73
	visual = SheepVisual.new()
	visual.name = "SheepVisual"
	add_child(visual)
	visual.build(sheep_id)
	lost_marker = Geometry.sph(visual, Vector3(0, 1.45, 0), Vector3(0.21, 0.21, 0.21), Color("#e6bc51"))
	lost_marker.visible = sheep_id == 9

func recruit(player: Node3D) -> void:
	leader = player
	following = true
	lost_marker.visible = false

func _physics_process(delta: float) -> void:
	phase += delta * 0.48
	var desired := _desired_planar_velocity(delta)
	var current := Steering.planar(velocity)
	var acceleration := BRAKING if desired.length_squared() < current.length_squared() else ACCELERATION
	current = current.move_toward(desired, acceleration * delta)
	velocity.x = current.x
	velocity.z = current.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - delta * 20.0
	move_and_slide()
	var actual := Steering.planar(get_real_velocity())
	if actual.length_squared() > 0.01:
		var direction := actual.normalized()
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-direction.x, -direction.z), minf(delta * 8.0, 1.0))
	visual.update_pose(delta, actual.length(), following)

func _desired_planar_velocity(delta: float) -> Vector3:
	var desired: Vector3
	var leader_push := Vector3.ZERO
	var speed_limit := GRAZE_SPEED
	if following and is_instance_valid(leader):
		var target := leader.global_position + Steering.formation_offset(sheep_id)
		var offset := Steering.planar(target - global_position)
		var leader_velocity := Vector3.ZERO
		if leader is CharacterBody3D:
			leader_velocity = (leader as CharacterBody3D).get_real_velocity()
		var waypoint := _route.waypoint(get_parent(), collision_mask, global_position, target, delta)
		var route_offset := Steering.planar(waypoint - global_position)
		desired = Steering.follow_velocity(route_offset, Vector3.ZERO if _route.detouring else leader_velocity)
		if _route.detouring:
			desired = desired.limit_length(4.5)
		speed_limit = Steering.CATCH_UP_SPEED if offset.length() > Steering.CATCH_UP_DISTANCE else Steering.CRUISE_SPEED
		leader_push = Steering.leader_separation(Steering.planar(global_position - leader.global_position), sheep_id)
	else:
		# Slow grazing stays around the original home, including the lost sheep.
		var target := home + Vector3(cos(phase) * 1.4, 0.0, sin(phase) * 1.4)
		var waypoint := _route.waypoint(get_parent(), collision_mask, global_position, target, delta)
		desired = (Steering.planar(waypoint - global_position) * 1.6).limit_length(GRAZE_SPEED)

	# Avoid physical crowd collisions (which may trap sheep), while repelling local peers.
	# Same-parent filter keeps distinct chapter instances independent.
	var separation := Vector3.ZERO
	for peer in get_tree().get_nodes_in_group(Steering.GROUP):
		if peer == self or peer.get_parent() != get_parent() or not (peer is CharacterBody3D):
			continue
		var offset := Steering.planar(global_position - (peer as CharacterBody3D).global_position)
		separation += Steering.separation(offset, sheep_id, int(peer.sheep_id))
	var combined := (desired + leader_push + separation.limit_length(Steering.SEPARATION_SPEED)).limit_length(speed_limit)
	return _route.safe_velocity(global_position, combined, desired, delta).limit_length(speed_limit)
