extends RefCounted
## Planar static-box visibility graph for the Chapter One terrain.
## Shared, immutable map data: no scene mutation beyond caching this RefCounted.
const CACHE_KEY := &"sheep_navigation_map"
const CLEARANCE := 0.80 # includes 0.33 m body radius and turning allowance
const CORNER_GAP := 0.12
const EPSILON := 0.0001

var obstacles: Array[Rect2] = []
var corners: Array[Vector2] = []
var links: Array[PackedInt32Array] = []
var bounds := Rect2()
var has_bounds := false

static func for_scope(scope: Node, mask: int) -> RefCounted:
	if scope.has_meta(CACHE_KEY):
		return scope.get_meta(CACHE_KEY)
	var map: RefCounted = load("res://scripts/animals/obstacle_navigation.gd").new()
	map._collect(scope, mask)
	map._build_graph()
	scope.set_meta(CACHE_KEY, map)
	return map

static func planar(position: Vector3) -> Vector2:
	return Vector2(position.x, position.z)

func _collect(node: Node, mask: int) -> void:
	if node is CollisionShape3D and node.get_parent() is StaticBody3D:
		var collider := node as CollisionShape3D
		var body := node.get_parent() as StaticBody3D
		if not collider.disabled and body.collision_layer & mask != 0 and collider.shape is BoxShape3D:
			var half := (collider.shape as BoxShape3D).size * 0.5
			var pose := collider.global_transform
			# A conservative world AABB also supports translated/rotated/scaled boxes.
			var extent := pose.basis.x.abs() * half.x + pose.basis.y.abs() * half.y + pose.basis.z.abs() * half.z
			var rect := Rect2(planar(pose.origin - extent), planar(extent * 2.0))
			var bottom := pose.origin.y - extent.y
			var top := pose.origin.y + extent.y
			if top <= 0.12 and rect.size.x >= 10.0 and rect.size.y >= 10.0:
				if not has_bounds or rect.get_area() > bounds.get_area():
					bounds = rect.grow(-CLEARANCE)
					has_bounds = true
			elif top > 0.12 and bottom < 1.0:
				obstacles.append(rect.grow(CLEARANCE))
	for child in node.get_children():
		_collect(child, mask)

func is_free(point: Vector2) -> bool:
	if has_bounds and not bounds.has_point(point):
		return false
	for rect in obstacles:
		if rect.has_point(point):
			return false
	return true

func clamp_to_bounds(point: Vector2) -> Vector2:
	if not has_bounds:
		return point
	var gap := Vector2.ONE * CORNER_GAP
	return point.clamp(bounds.position + gap, bounds.end - gap)

func nearest_free(point: Vector2) -> Vector2:
	# A formation slot can fall inside a house or beyond the map boundary.
	# Pick a nearby free edge, not the inaccessible nominal slot.
	var p := clamp_to_bounds(point)
	if is_free(p):
		return p
	var best := p
	var best_distance := INF
	for rect in obstacles:
		var outer := rect.grow(CORNER_GAP)
		var q := p.clamp(outer.position, outer.end)
		for candidate: Vector2 in [Vector2(outer.position.x, q.y), Vector2(outer.end.x, q.y),
				Vector2(q.x, outer.position.y), Vector2(q.x, outer.end.y),
				outer.position, outer.end, Vector2(outer.position.x, outer.end.y), Vector2(outer.end.x, outer.position.y)]:
			candidate = clamp_to_bounds(candidate)
			var distance := p.distance_squared_to(candidate)
			if distance < best_distance and is_free(candidate):
				best = candidate
				best_distance = distance
	return best

func _intersects_segment(rect: Rect2, a: Vector2, b: Vector2) -> bool:
	# Slab intersection. Touching a closed inflated box counts as blocked.
	var displacement := b - a
	var enter := 0.0
	var leave := 1.0
	for axis in range(2):
		if absf(displacement[axis]) < EPSILON:
			if a[axis] < rect.position[axis] or a[axis] > rect.end[axis]:
				return false
		else:
			var t1 := (rect.position[axis] - a[axis]) / displacement[axis]
			var t2 := (rect.end[axis] - a[axis]) / displacement[axis]
			enter = maxf(enter, minf(t1, t2))
			leave = minf(leave, maxf(t1, t2))
			if enter > leave:
				return false
	return true

func segment_clear(a: Vector2, b: Vector2) -> bool:
	if not is_free(a) or not is_free(b):
		return false
	for rect in obstacles:
		if _intersects_segment(rect, a, b):
			return false
	return true

func _build_graph() -> void:
	for rect in obstacles:
		var outer := rect.grow(CORNER_GAP)
		for point: Vector2 in [outer.position, Vector2(outer.end.x, outer.position.y), outer.end, Vector2(outer.position.x, outer.end.y)]:
			if is_free(point):
				corners.append(point)
	for i in range(corners.size()):
		links.append(PackedInt32Array())
		for j in range(corners.size()):
			if i != j and segment_clear(corners[i], corners[j]):
				links[i].append(j)

func route(start: Vector2, goal: Vector2) -> PackedVector2Array:
	if not is_free(start) or not is_free(goal):
		return PackedVector2Array()
	if segment_clear(start, goal):
		return PackedVector2Array([goal])
	# Dijkstra, with virtual source/goal and precomputed corner visibility.
	var count := corners.size()
	var distances := PackedFloat32Array()
	distances.resize(count)
	distances.fill(INF)
	var previous := PackedInt32Array()
	previous.resize(count)
	previous.fill(-1)
	var visited := PackedByteArray()
	visited.resize(count)
	for i in range(count):
		if segment_clear(start, corners[i]):
			distances[i] = start.distance_to(corners[i])
	var best_goal := INF
	var last := -1
	for step in range(count):
		var next := -1
		var cheapest := best_goal
		for i in range(count):
			if visited[i] == 0 and distances[i] < cheapest:
				cheapest = distances[i]
				next = i
		if next < 0:
			break
		visited[next] = 1
		if segment_clear(corners[next], goal):
			var cost := cheapest + corners[next].distance_to(goal)
			if cost < best_goal:
				best_goal = cost
				last = next
		for neighbor in links[next]:
			var cost := cheapest + corners[next].distance_to(corners[neighbor])
			if cost < distances[neighbor]:
				distances[neighbor] = cost
				previous[neighbor] = next
	if last < 0:
		return PackedVector2Array()
	var result := PackedVector2Array([goal])
	while last >= 0:
		result.insert(0, corners[last])
		last = previous[last]
	return result
