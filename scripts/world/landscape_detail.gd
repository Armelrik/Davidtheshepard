extends Node3D
## Original art pass: deterministic, vertex-colored geometry and instanced foliage.
## Purely cosmetic: no collision bodies, navigation changes, or gameplay state.

const MeadowClusters := preload("res://scripts/world/meadow_clusters.gd")
const PLOT_SEED := 270319
const GRASS_LIGHT := Color("#8da081")
const GRASS_DARK := Color("#5e775e")
const EARTH := Color("#a99f8d")
const PEN_EARTH := Color("#a59c90")
const PEN_SIDES := 40
const WIND_LIMIT := 36
const WIND_TILT := 0.075
const GOALS := [Vector2(0, 25), Vector2(0, -25), Vector2(-27, -4), Vector2(27, -6)]
const PATHS := [
	[Vector2(0, 0), Vector2(-0.5, 5), Vector2(-0.8, 8), Vector2(0.4, 12), Vector2(0, 18), Vector2(0, 25)],
	[Vector2(0, 0), Vector2(1.6, -7), Vector2(-0.5, -12), Vector2(0, -18), Vector2(0, -25)],
	[Vector2(0, 0), Vector2(-7, 1), Vector2(-14, -3), Vector2(-20, -4), Vector2(-27, -4)],
	[Vector2(0, 0), Vector2(8, -1), Vector2(15, -4), Vector2(21, -6), Vector2(27, -6)]
]
var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _wind_nodes: Array[Node3D] = []
var _wind_rest: Array[Basis] = []
var _wind_phase := 0.0

func _ready() -> void:
	_rng.seed = PLOT_SEED
	_noise.seed = PLOT_SEED
	_noise.frequency = 0.068
	_noise.fractal_octaves = 3
	var world := get_parent()
	# Keep named editor-authored nodes and all physics intact, replacing only the
	# visual surfaces with richer continuous geometry.
	for node in world.get_node("Terrain").get_children():
		if node is MeshInstance3D:
			node.hide()
	world.get_node("Paths").hide()
	world.get_node("DistantHills").hide()
	_build_ground()
	_build_hills()
	_build_paths()
	_build_pen_ground()
	_scatter_detail()
	_build_boundary_stones()
	var meadow_clusters := MeadowClusters.new()
	meadow_clusters.name = "CalcareousMeadow"
	add_child(meadow_clusters)
	meadow_clusters.build(world, PATHS)
	for grass in world.get_node("Scenery/Grass").get_children():
		var p := Vector2(grass.position.x, grass.position.z)
		if p.x > 14.0 and p.x < 39.5 and p.y > 14.0 and p.y < 39.0:
			grass.hide()
	_setup_wind(world)

# Reuse the authored mesh as a flat, irregular clearing, blending its border
# into the surrounding meadow. Neither collision nor objective position changes.
func _pen_point(radius: float, index: int) -> Vector3:
	var angle := TAU * float(index) / float(PEN_SIDES)
	var ripple := 1.0 + 0.045 * sin(angle * 3.0 + 0.6) + 0.022 * cos(angle * 5.0)
	return Vector3(radius * ripple * cos(angle), 0.026, radius * ripple * sin(angle))

func _pen_color(p: Vector3, radius: float, center: Vector3) -> Color:
	var world_p := center + p
	var tone := 0.5 + 0.5 * _noise.get_noise_2d(world_p.x * 2.8 + 22.0, world_p.z * 2.8)
	var earth := PEN_EARTH.darkened(0.055).lerp(PEN_EARTH.lightened(0.035), clampf(tone, 0.0, 1.0))
	return earth.lerp(_ground_color(Vector2(world_p.x, world_p.z)), smoothstep(5.3, 7.3, radius))

func _build_pen_ground() -> void:
	var pen := get_parent().get_node("Landmarks/Pen") as Node3D
	var disk := pen.get_node("WarmEarth") as MeshInstance3D
	var center := Vector3(0, 0.026, 0)
	var world_center := pen.position
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [2.4, 4.7, 5.9, 7.3]
	for i in range(PEN_SIDES):
		var a := _pen_point(rings[0], i)
		var b := _pen_point(rings[0], i + 1)
		_tri(st, center, a, b, PEN_EARTH, _pen_color(a, rings[0], world_center), _pen_color(b, rings[0], world_center))
		for ring in range(rings.size() - 1):
			var inner: float = rings[ring]
			var outer: float = rings[ring + 1]
			var p0 := _pen_point(inner, i)
			var p1 := _pen_point(inner, i + 1)
			var p2 := _pen_point(outer, i)
			var p3 := _pen_point(outer, i + 1)
			var c0 := _pen_color(p0, inner, world_center)
			var c1 := _pen_color(p1, inner, world_center)
			var c2 := _pen_color(p2, outer, world_center)
			var c3 := _pen_color(p3, outer, world_center)
			_tri(st, p0, p2, p3, c0, c2, c3)
			_tri(st, p0, p3, p1, c0, c3, c1)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	disk.position = Vector3.ZERO
	disk.mesh = st.commit()
	disk.material_override = material
	disk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pen.get_node("InnerEarth").hide()

# One bounded CPU loop, existing non-solid tufts only, no extra draw call.
func _setup_wind(world: Node3D) -> void:
	for path in ["Landmarks/Pasture", "Landmarks/Water", "Scenery/Grass"]:
		for child in world.get_node(path).get_children():
			if _wind_nodes.size() >= WIND_LIMIT:
				return
			if child is Node3D and child.visible and child.scene_file_path == "res://scenes/world/props/grass_tuft.tscn":
				_wind_nodes.append(child)
				_wind_rest.append(child.basis)

func _process(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0 or get_tree().paused:
		return
	_wind_phase = fposmod(_wind_phase + delta * 1.25, TAU)
	for i in range(_wind_nodes.size()):
		var tuft := _wind_nodes[i]
		if not is_instance_valid(tuft) or not tuft.visible:
			continue
		var p := tuft.global_position
		var spatial_phase := p.x * 0.29 + p.z * 0.17
		var tilt := WIND_TILT * (sin(_wind_phase + spatial_phase) * 0.76 + sin(2.0 * _wind_phase - spatial_phase) * 0.24)
		tuft.basis = Basis(Vector3(0.3, 0.0, 1.0).normalized(), tilt) * _wind_rest[i]

func _mesh(name_hint: String, st: SurfaceTool, double_sided := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = name_hint
	node.mesh = st.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	if double_sided:
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = material
	add_child(node)
	return node

func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	# Godot uses a clockwise front face.
	var normal := (c - a).cross(b - a).normalized()
	if normal.y < -0.99:
		normal = -normal
		var temp := b
		b = c
		c = temp
		var color_temp := cb
		cb = cc
		cc = color_temp
	st.set_normal(normal)
	st.set_color(ca)
	st.add_vertex(a)
	st.set_normal(normal)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_normal(normal)
	st.set_color(cc)
	st.add_vertex(c)

func _ground_color(p: Vector2) -> Color:
	var t := clampf(0.5 + 0.75 * _noise.get_noise_2dv(p), 0.0, 1.0)
	var dry := smoothstep(0.08, 0.8, _noise.get_noise_2d(p.x + 113, p.y - 71))
	return GRASS_DARK.lerp(GRASS_LIGHT, t).lerp(EARTH, dry * 0.63)

func _build_ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ix in range(28):
		for iz in range(28):
			var p := Vector2(-42 + ix * 3, -42 + iz * 3)
			var a := Vector3(p.x, 0.0, p.y)
			var b := a + Vector3(3, 0, 0)
			var c := a + Vector3(0, 0, 3)
			var d := a + Vector3(3, 0, 3)
			var ca := _ground_color(Vector2(a.x, a.z))
			var cb := _ground_color(Vector2(b.x, b.z))
			var cc := _ground_color(Vector2(c.x, c.z))
			var cd := _ground_color(Vector2(d.x, d.z))
			_tri(st, a, b, c, ca, cb, cc)
			_tri(st, b, d, c, cb, cd, cc)
	_mesh("MeadowTerrain", st).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _hill_vertex(p: Vector2) -> Vector3:
	var edge := maxf(absf(p.x), absf(p.y)) - 42.0
	var rise := smoothstep(0.0, 14.0, edge)
	var n := _noise.get_noise_2d(p.x * 0.50 + 157, p.y * 0.5)
	var ridge := 0.5 + 0.5 * sin(p.x * 0.075 + p.y * 0.043)
	var height := rise * (3.0 + 13.0 * ridge + 11.0 * n)
	return Vector3(p.x, maxf(-0.01, height), p.y)

func _hill_color(p: Vector3, shift: float) -> Color:
	var distance := maxf(absf(p.x), absf(p.z))
	var soil := _ground_color(Vector2(p.x, p.z)).lerp(Color("#a79c8c"), 0.27 + shift)
	# Layered haze is baked into the palette; works on Compatibility/WebGL.
	return soil.lerp(Color("#a6b0a7"), smoothstep(48.0, 132.0, distance) * 0.88)

func _build_hills() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-132, 132, 6):
		for z in range(-132, 132, 6):
			if x >= -42 and x < 42 and z >= -42 and z < 42:
				continue
			var a := _hill_vertex(Vector2(x, z))
			var b := _hill_vertex(Vector2(x + 6, z))
			var c := _hill_vertex(Vector2(x, z + 6))
			var d := _hill_vertex(Vector2(x + 6, z + 6))
			var shift := _rng.randf_range(-0.05, 0.05)
			_tri(st, a, b, c, _hill_color(a, shift), _hill_color(b, shift), _hill_color(c, shift))
			_tri(st, b, d, c, _hill_color(b, -shift), _hill_color(d, -shift), _hill_color(c, -shift))
	_mesh("JudeanHills", st).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_paths() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for path in PATHS:
		var curve := Curve3D.new()
		curve.bake_interval = 0.65
		for i in range(path.size()):
			var curr: Vector2 = path[i]
			var prev: Vector2 = path[maxi(0, i - 1)]
			var next: Vector2 = path[mini(path.size() - 1, i + 1)]
			var tangent := (next - prev).normalized() * 1.4
			curve.add_point(Vector3(curr.x, 0.012, curr.y), Vector3(-tangent.x, 0, -tangent.y), Vector3(tangent.x, 0, tangent.y))
		var points := curve.get_baked_points()
		for i in range(points.size() - 1):
			# Central portions overlap under the existing crossroads; paths blend
			# into the meadow with vertex color at the edges instead of box edges.
			var a := points[i]
			var b := points[i + 1]
			var before := points[maxi(0, i - 1)]
			var after := points[mini(points.size() - 1, i + 2)]
			var da := Vector3.UP.cross(b - before).normalized()
			var db := Vector3.UP.cross(after - a).normalized()
			var wa := 1.15 + 0.16 * sin(i * 1.7)
			var wb := 1.15 + 0.16 * sin((i + 1) * 1.7)
			for band in range(4):
				var u := float(band) * 0.5 - 1.0
				var v := u + 0.5
				var p1 := a + da * wa * u
				var p2 := a + da * wa * v
				var p3 := b + db * wb * u
				var p4 := b + db * wb * v
				_tri(st, p1, p2, p3, _path_color(p1, u), _path_color(p2, v), _path_color(p3, u))
				_tri(st, p2, p4, p3, _path_color(p2, v), _path_color(p4, v), _path_color(p3, u))
	_mesh("WindingFootpaths", st, true).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Restore the crossroads only, which is an authored landmark overlay.
	var cross := get_parent().get_node("Paths/Crossroads") as MeshInstance3D
	var cap := cross.duplicate() as MeshInstance3D
	cap.name = "CrossroadsClearing"
	add_child(cap)
	cap.show()
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _path_color(p: Vector3, u: float) -> Color:
	return Color("#b0a393").lerp(_ground_color(Vector2(p.x, p.z)), smoothstep(0.55, 1.0, absf(u)))

func _clearance(p: Vector2) -> bool:
	# Keep the village plaza, houses and western approach free of tall random foliage.
	if (p.x > 14.0 and p.x < 39.5 and p.y > 14.0 and p.y < 39.0) or (p.x > 7.0 and p.x < 16.0 and absf(p.y - 24.5) < 1.8):
		return false
	for goal in GOALS:
		if p.distance_to(goal) < 8.3:
			return false
	if p.distance_to(Vector2(-10, 29)) < 4.5:
		return false
	for path in PATHS:
		for i in range(path.size() - 1):
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, path[i], path[i + 1])) < 2.0:
				return false
	return true

func _batch(name_hint: String, source: Mesh, transforms: Array[Transform3D], colors: Array[Color], shadow := false) -> void:
	var mi := MultiMeshInstance3D.new()
	mi.name = name_hint
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = source
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, colors[i])
	mi.multimesh = mm
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = material
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _grass_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var white := Color.WHITE
	for i in range(5):
		var angle := TAU * float(i) / 5.0
		var side := Vector3(cos(angle), 0, sin(angle))
		var out := Vector3(-side.z, 0, side.x)
		var origin := out * 0.08
		var bottom_l := origin - side * 0.032
		var bottom_r := origin + side * 0.032
		var mid_l := origin - side * 0.024 + Vector3.UP * 0.22 + out * 0.05
		var mid_r := origin + side * 0.024 + Vector3.UP * 0.22 + out * 0.05
		var tip := origin + Vector3.UP * (0.32 + float(i % 3) * 0.05) + out * 0.15
		_tri(st, bottom_l, mid_l, bottom_r, Color("#a4b39b"), white, Color("#a4b39b"))
		_tri(st, bottom_r, mid_l, mid_r, Color("#a4b39b"), white, white)
		_tri(st, mid_l, tip, mid_r, white, Color("#d4d9c5"), white)
	return st.commit()

func _scatter_detail() -> void:
	var grass_t: Array[Transform3D] = []
	var grass_c: Array[Color] = []
	var stone_t: Array[Transform3D] = []
	var stone_c: Array[Color] = []
	var flower_t: Array[Transform3D] = []
	var flower_c: Array[Color] = []
	for i in range(1650):
		var p := Vector2(_rng.randf_range(-40.0, 40.0), _rng.randf_range(-40.0, 40.0))
		if not _clearance(p):
			continue
		if _noise.get_noise_2dv(p) < -0.13 and _rng.randf() < 0.8:
			continue
		var s := _rng.randf_range(0.58, 1.32)
		var basis := Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3(s, s, s))
		grass_t.append(Transform3D(basis, Vector3(p.x, 0.004, p.y)))
		grass_c.append(Color("#6c866b").lerp(Color("#aaa68e"), _rng.randf()))
		if i % 8 == 0:
			var r := _rng.randf_range(0.07, 0.17)
			stone_t.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(r * 1.6, r * 0.55, r)), Vector3(p.x + 0.28, 0.026, p.y)))
			stone_c.append(Color("#999087").lerp(Color("#c3b9ab"), _rng.randf()))
		if i % 18 == 0:
			flower_t.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(p.x, 0.012, p.y)))
			flower_c.append(Color("#d5b66e") if i % 36 == 0 else Color("#f1e9d8"))
	var stone := SphereMesh.new()
	stone.radial_segments = 5
	stone.rings = 2
	stone.radius = 0.5
	stone.height = 1.0
	_batch("WildGrass", _grass_mesh(), grass_t, grass_c)
	_batch("SmallLimestone", stone, stone_t, stone_c)
	var flower := SurfaceTool.new()
	flower.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(5):
		var angle := TAU * i / 5.0
		var tip := Vector3(cos(angle) * 0.065, 0.25, sin(angle) * 0.065)
		var center := Vector3(0, 0.23, 0)
		var side := Vector3(-sin(angle), 0, cos(angle)) * 0.034
		_tri(flower, center, tip + side, tip - side, Color("#eee5cc"), Color.WHITE, Color.WHITE)
	_batch("Wildflowers", flower.commit(), flower_t, flower_c)

func _build_boundary_stones() -> void:
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var mesh := SphereMesh.new()
	mesh.radial_segments = 7
	mesh.rings = 2
	mesh.radius = 0.5
	mesh.height = 1.0
	for side in range(4):
		for i in range(42):
			var t := -41.0 + i * 2.0
			var p := Vector3(42.0 if side == 0 else -42.0, 0.23, t) if side < 2 else Vector3(t, 0.23, 42.0 if side == 2 else -42.0)
			var width := _rng.randf_range(1.2, 2.3)
			var basis := Basis(Vector3.UP, _rng.randf_range(-0.2, 0.2) + (PI / 2.0 if side < 2 else 0.0)).scaled(Vector3(width, _rng.randf_range(0.55, 1.05), _rng.randf_range(0.7, 1.05)))
			transforms.append(Transform3D(basis, p))
			colors.append(Color("#7d897a").lerp(Color("#b4a798"), _rng.randf()))
	for node in get_parent().get_node("Boundaries").get_children():
		if node is MeshInstance3D:
			node.hide()
	_batch("LimestoneBorder", mesh, transforms, colors)
