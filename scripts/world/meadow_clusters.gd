extends Node3D
## Original clusters of limestone, sage and tiny blooms. Two static batches,
## no collision or state: placement reserves all authored gameplay corridors.
const SEED := 16028
const MAX_CLUSTERS := 18
const MAIN_GOALS := [Vector2(0, 25), Vector2(0, -25), Vector2(-27, -4), Vector2(27, -6)]
const CANDIDATES := [
	Vector2(-7, 11), Vector2(7, 11), Vector2(-15, 14), Vector2(13, 10),
	Vector2(-18, 6), Vector2(20, 2), Vector2(-11, -11), Vector2(9, -10),
	Vector2(-22, -15), Vector2(20, -17), Vector2(13, -24), Vector2(-15, -25),
	Vector2(-31, 13), Vector2(34, 7), Vector2(9, 36), Vector2(15, -35),
	Vector2(-12, -36), Vector2(-35, -19), Vector2(34, -18), Vector2(-32, 3),
	Vector2(-21, 17), Vector2(9, 19), Vector2(13, -6), Vector2(-8, -20)
]
var centers: Array[Vector2] = []
var _rng := RandomNumberGenerator.new()

func build(world: Node3D, paths: Array) -> void:
	_rng.seed = SEED
	var stone := _surface()
	var foliage := _surface()
	for p: Vector2 in CANDIDATES:
		if centers.size() >= MAX_CLUSTERS:
			break
		if not clear_of_routes(p, paths) or not _clear_of_props(world, p):
			continue
		if centers.any(func(other: Vector2) -> bool: return other.distance_to(p) < 3.5):
			continue
		centers.append(p)
		_build_cluster(stone, foliage, Vector3(p.x, 0.0, p.y))
	_finish("LimestoneOutcrops", stone, true)
	_finish("SageAndMeadowFlowers", foliage, false)

static func clear_of_routes(p: Vector2, paths: Array) -> bool:
	# Entire 1.35m cluster footprint stays outside the village and its approach,
	# camp and olive trail in the south-west, landmarks, and main footpaths.
	if p.x < -3.0 and p.y > 19.0:
		return false
	if p.x > 10.0 and p.y > 12.0:
		return false
	if absf(p.x) > 37.5 or absf(p.y) > 37.5:
		return false
	for goal: Vector2 in MAIN_GOALS:
		if goal.distance_to(p) < 10.0:
			return false
	for path in paths:
		for i in range(path.size() - 1):
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, path[i], path[i + 1])) < 3.7:
				return false
	# Shortcuts between goals stay open as well as the authored winding paths.
	for i in range(MAIN_GOALS.size()):
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, MAIN_GOALS[i], MAIN_GOALS[(i + 1) % MAIN_GOALS.size()])) < 2.8:
			return false
	return true

func _clear_of_props(world: Node3D, p: Vector2) -> bool:
	for location in ["Scenery/Trees", "Scenery/Rocks"]:
		for prop in world.get_node(location).get_children():
			if prop is Node3D:
				var pos: Vector3 = prop.position
				if p.distance_to(Vector2(pos.x, pos.z)) < 2.9:
					return false
	return true

func _surface() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color, outward: Vector3) -> void:
	var normal := (c - a).cross(b - a).normalized()
	if normal.dot(outward) < 0.0:
		var temp := b
		b = c
		c = temp
		normal = -normal
	for point in [a, b, c]:
		st.set_normal(normal)
		st.set_color(tint)
		st.add_vertex(point)

func _finish(node_name: String, st: SurfaceTool, shadows: bool) -> void:
	if centers.is_empty():
		return
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	var mesh := MeshInstance3D.new()
	mesh.name = node_name
	mesh.mesh = st.commit()
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)

# A low asymmetric six-sided limestone fragment. The irregular top ring,
# individual shaded facets and half-buried base avoid a repeated primitive look.
func _rock(st: SurfaceTool, at: Vector3, radius: Vector2, h: float, color: Color) -> void:
	var base := PackedVector3Array()
	var crown := PackedVector3Array()
	var phase := _rng.randf_range(0, TAU)
	for i in range(6):
		var a := phase + TAU * float(i) / 6.0
		var variation := _rng.randf_range(0.82, 1.08)
		var radial := Vector3(cos(a) * radius.x * variation, 0, sin(a) * radius.y * variation)
		base.append(at + radial + Vector3.DOWN * 0.02)
		crown.append(at + radial * 0.68 + Vector3.UP * h * _rng.randf_range(0.65, 1.0))
	var top := at + Vector3(0.04, h * 1.04, -0.035)
	for i in range(6):
		var j := (i + 1) % 6
		var outward := (base[i] + base[j]) * 0.5 - at
		_triangle(st, base[i], crown[i], crown[j], color.darkened(0.12 + i * 0.012), outward)
		_triangle(st, base[i], crown[j], base[j], color.darkened(0.10), outward)
		_triangle(st, crown[i], top, crown[j], color.lightened(0.11), Vector3.UP)

# Faceted leaf volumes form a compact, soft sage silhouette; each leaf is a
# small closed tetrahedral fold, not crossed billboard cards.
func _shrub(st: SurfaceTool, at: Vector3, size: float) -> void:
	var phase := _rng.randf_range(0, TAU)
	for k in range(8):
		var a := phase + TAU * float(k % 5) / 5.0 + (0.6 if k >= 5 else 0.0)
		var dir := Vector3(cos(a), 0.0, sin(a))
		var lateral := Vector3(-dir.z, 0.0, dir.x)
		var root := at + dir * (0.025 * size) + Vector3.UP * 0.08 * size
		var tip := at + dir * size * (0.40 if k < 5 else 0.22) + Vector3.UP * size * (0.29 if k < 5 else 0.48)
		var middle := root.lerp(tip, 0.62)
		var a1 := middle + lateral * 0.14 * size
		var a2 := middle - lateral * 0.14 * size
		var peak := middle + Vector3.UP * 0.095 * size
		var tint := Color("#738d7a").lerp(Color("#9fb5a0"), _rng.randf())
		_triangle(st, root, a1, peak, tint, Vector3.UP)
		_triangle(st, root, peak, a2, tint.darkened(0.08), Vector3.UP)
		_triangle(st, a1, tip, peak, tint.lightened(0.06), Vector3.UP)
		_triangle(st, peak, tip, a2, tint, Vector3.UP)
		_triangle(st, root, a1, tip, tint.darkened(0.22), Vector3.DOWN)
		_triangle(st, root, tip, a2, tint.darkened(0.22), Vector3.DOWN)

func _flower(st: SurfaceTool, at: Vector3, height: float, tint: Color) -> void:
	var top := at + Vector3.UP * height
	for i in range(3):
		var a := TAU * float(i) / 3.0
		var d := Vector3(cos(a), 0, sin(a)) * 0.018
		var b := d.rotated(Vector3.UP, TAU / 3.0)
		_triangle(st, at + d, top + d, top + b, Color("#718a74"), d+b)
		_triangle(st, at + d, top + b, at + b, Color("#718a74"), d+b)
	for i in range(5):
		var a := TAU * float(i) / 5.0
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x)
		_triangle(st, top, top + d * 0.10 + side * 0.043 + Vector3.UP * 0.035, top + d * 0.10 - side * 0.043 + Vector3.UP * 0.035, tint, Vector3.UP)

func _build_cluster(stone: SurfaceTool, foliage: SurfaceTool, at: Vector3) -> void:
	var yaw := _rng.randf_range(0.0, TAU)
	var dir := Vector3(cos(yaw), 0, sin(yaw))
	var across := Vector3(-dir.z, 0, dir.x)
	_rock(stone, at, Vector2(0.59, 0.43), 0.42, Color("#b7b2a7"))
	_rock(stone, at + across * 0.58 - dir * 0.19, Vector2(0.32, 0.29), 0.25, Color("#a6a7a0"))
	_rock(stone, at - across * 0.50 + dir * 0.18, Vector2(0.28, 0.30), 0.17, Color("#c0bdb4"))
	for k in range(4):
		var a := yaw + float(k) * TAU / 4.0
		var radial := Vector3(cos(a), 0, sin(a))
		_shrub(foliage, at + radial * _rng.randf_range(0.76, 0.92), _rng.randf_range(0.58, 0.86))
	for k in range(5):
		var a := yaw + float(k) * TAU / 5.0 + 0.28
		var offset := Vector3(cos(a), 0, sin(a)) * 0.76
		_flower(foliage, at + offset, _rng.randf_range(0.22, 0.37), Color("#b39dc3") if k % 2 == 0 else Color("#e8e4de"))
