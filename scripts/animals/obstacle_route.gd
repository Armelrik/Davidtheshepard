extends RefCounted
## One route per sheep; retain a stable detour while the moving target stays nearby.
const Map := preload("res://scripts/animals/obstacle_navigation.gd")
const REPLAN_SECONDS := 0.35
const GOAL_CHANGE := 2.5
var map: RefCounted
var path := PackedVector2Array()
var planned_goal := Vector2.ZERO
var replan_remaining := 0.0
var detouring := false

func waypoint(scope: Node, mask: int, from: Vector3, requested: Vector3, delta: float) -> Vector3:
	if map == null:
		map = Map.for_scope(scope, mask)
	var start := Map.planar(from)
	var goal: Vector2 = map.nearest_free(Map.planar(requested))
	replan_remaining = maxf(replan_remaining - delta, 0.0)
	detouring = goal.distance_squared_to(Map.planar(requested)) > 0.001
	# Physics contacts or separation may push the sheep into the clearance zone.
	# Steer out of that zone before navigating; never set the body position.
	if not map.is_free(start):
		path.clear()
		replan_remaining = 0.0
		detouring = true
		return _world(map.nearest_free(start), from.y)
	if map.segment_clear(start, goal):
		path.clear()
		return _world(goal, from.y)
	detouring = true
	while path.size() > 1 and map.segment_clear(start, path[1]):
		path.remove_at(0)
	var invalid: bool = path.is_empty() or not map.segment_clear(start, path[0])
	var moved := goal.distance_squared_to(planned_goal) > GOAL_CHANGE * GOAL_CHANGE
	if path.size() == 1 and goal.distance_squared_to(planned_goal) > 0.04:
		moved = true
	if replan_remaining <= 0.0 and (invalid or moved):
		path = map.route(start, goal)
		planned_goal = goal
		replan_remaining = REPLAN_SECONDS
	if not path.is_empty() and map.segment_clear(start, path[0]):
		return _world(path[0], from.y)
	# If no path is currently available, wait and retry rather than pushing a wall.
	return from

func safe_velocity(from: Vector3, combined: Vector3, primary: Vector3, delta: float) -> Vector3:
	if map == null:
		return combined
	var start := Map.planar(from)
	if not map.is_free(start):
		return primary
	# Reject a repulsion/feed-forward vector that cuts into an obstacle, while
	# preserving separation in free space. A short horizon protects the turn.
	var horizon := maxf(0.20, delta)
	if map.segment_clear(start, start + Map.planar(combined) * horizon):
		return combined
	if map.segment_clear(start, start + Map.planar(primary) * horizon):
		return primary
	# Inertia and leader anticipation may point toward the wall. Retain the
	# largest safe planar component so that the sheep can slide along the edge.
	var first := Vector3(primary.x, 0, 0)
	var second := Vector3(0, 0, primary.z)
	if first.length_squared() < second.length_squared():
		var temporary := first
		first = second
		second = temporary
	for candidate: Vector3 in [first, second]:
		if candidate.length_squared() > 0.0 and map.segment_clear(start, start + Map.planar(candidate) * horizon):
			return candidate
	return Vector3.ZERO

func _world(point: Vector2, y: float) -> Vector3:
	return Vector3(point.x, y, point.y)
