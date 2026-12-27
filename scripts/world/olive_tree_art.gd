extends Node3D
## Original irregular olive tree, built once as a shared vertex-colored mesh.
## Each existing tree retains its editor-authored footprint and transform.

static var _shared_mesh: ArrayMesh
static var _shared_material: StandardMaterial3D

func _ready() -> void:
	if _shared_mesh == null:
		_shared_mesh = _make_tree()
		_shared_material = StandardMaterial3D.new()
		_shared_material.vertex_color_use_as_albedo = true
		_shared_material.vertex_color_is_srgb = true
		_shared_material.roughness = 1.0
	for child in get_children():
		if child is MeshInstance3D:
			child.hide()
	var trunk := $Trunk as MeshInstance3D
	trunk.transform = Transform3D.IDENTITY
	trunk.mesh = _shared_mesh
	trunk.material_override = _shared_material
	trunk.show()

func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3, color: Color) -> void:
	var normal := (c - a).cross(b - a).normalized()
	if normal.dot(outward) < 0.0:
		var temp := b
		b = c
		c = temp
		normal = -normal
	for p in [a, b, c]:
		st.set_normal(normal)
		st.set_color(color)
		st.add_vertex(p)

func _wood(st: SurfaceTool, points: Array[Vector3], radii: Array[float], tint: Color, phase: float) -> void:
	const SEGMENTS := 7
	var rings: Array[PackedVector3Array] = []
	for i in range(points.size()):
		var tangent := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var right := tangent.cross(Vector3.FORWARD).normalized()
		if right.length_squared() < 0.1:
			right = tangent.cross(Vector3.RIGHT).normalized()
		var forward := tangent.cross(right).normalized()
		var ring := PackedVector3Array()
		for j in range(SEGMENTS):
			var angle := TAU * float(j) / SEGMENTS + i * 0.16 + phase
			var r := radii[i] * (1.0 + 0.14 * sin(j * 3.7 + phase))
			ring.append(points[i] + (right * cos(angle) + forward * sin(angle)) * r)
		rings.append(ring)
	for i in range(rings.size() - 1):
		for j in range(SEGMENTS):
			var k := (j + 1) % SEGMENTS
			var a := rings[i][j]
			var b := rings[i][k]
			var c := rings[i + 1][j]
			var d := rings[i + 1][k]
			var outward := (a + b + c + d) * 0.25 - (points[i] + points[i + 1]) * 0.5
			var color := tint.lerp(Color("#a78d65"), (0.5 + 0.5 * sin(j * 2.4 + phase)) * 0.48)
			_face(st, a, b, c, outward, color)
			_face(st, b, d, c, outward, color.darkened(0.055))

func _leaf_point(center: Vector3, size: Vector3, lat: int, lon: int, phase: float) -> Vector3:
	var phi := PI * float(lat) / 5.0
	var theta := TAU * float(lon % 9) / 9.0 + phase + 0.15 * float(lat % 2)
	var fluctuation := 1.0 + 0.16 * sin(theta * 3.0 + phi * 5.0 + phase)
	return center + Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta)) * size * fluctuation

func _foliage(st: SurfaceTool, center: Vector3, size: Vector3, tint: Color, phase: float) -> void:
	for lat in range(5):
		for lon in range(9):
			var a := _leaf_point(center, size, lat, lon, phase)
			var b := _leaf_point(center, size, lat, lon + 1, phase)
			var c := _leaf_point(center, size, lat + 1, lon, phase)
			var d := _leaf_point(center, size, lat + 1, lon + 1, phase)
			var color := tint.lerp(Color("#b5bd87"), clampf((0.55 - float(lat) * 0.1) + 0.08 * sin(float(lon) * 3.4), 0.0, 0.66))
			if lat > 0:
				_face(st, a, b, c, (a + b + c) / 3.0 - center, color)
			if lat < 4:
				_face(st, b, d, c, (b + c + d) / 3.0 - center, color.darkened(0.045))

func _make_tree() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color("#62513b")
	_wood(st, [Vector3(0, -0.07, 0), Vector3(-0.13, 0.5, 0.08), Vector3(0.05, 1.2, 0.05), Vector3(-0.15, 1.85, 0), Vector3(0.03, 2.42, -0.08)], [0.46, 0.33, 0.24, 0.24, 0.15], bark, 0.2)
	# Above-ground, flared roots and three forked branches.
	for i in range(5):
		var angle := TAU * i / 5.0
		var direction := Vector3(cos(angle), 0, sin(angle))
		_wood(st, [direction * 0.08 + Vector3(0, 0.49, 0), direction * 0.34 + Vector3(0, 0.18, 0), direction * 0.69 + Vector3(0, -0.045, 0)], [0.17, 0.15, 0.06], bark, angle)
	_wood(st, [Vector3(-0.07, 1.24, 0), Vector3(-0.52, 1.97, 0.15), Vector3(-1.12, 2.54, 0.18), Vector3(-1.38, 2.91, -0.17)], [0.19, 0.16, 0.12, 0.045], bark, 1.2)
	_wood(st, [Vector3(-0.1, 1.53, 0), Vector3(0.54, 2.10, -0.08), Vector3(1.02, 2.55, -0.37), Vector3(1.45, 2.93, -0.48)], [0.18, 0.15, 0.105, 0.045], bark, 2.0)
	_wood(st, [Vector3(-0.09, 1.86, 0), Vector3(0.12, 2.32, 0.65), Vector3(-0.1, 2.87, 0.92)], [0.15, 0.11, 0.04], bark, 0.8)
	_wood(st, [Vector3(0, 2.11, -0.03), Vector3(-0.22, 2.66, -0.62), Vector3(-0.39, 3.29, -0.76)], [0.14, 0.11, 0.055], bark, 2.4)
	# Wider, layered olive crowns: dark undersides, sage leaf tips, uneven profile.
	_foliage(st, Vector3(-1.09, 2.85, 0.07), Vector3(1.18, 0.67, 1.08), Color("#405c3c"), 0.3)
	_foliage(st, Vector3(1.16, 2.87, -0.29), Vector3(1.24, 0.72, 1.05), Color("#546e42"), 1.5)
	_foliage(st, Vector3(-0.54, 3.24, -0.80), Vector3(1.15, 0.72, 0.97), Color("#526a42"), 2.4)
	_foliage(st, Vector3(0.03, 2.90, 0.89), Vector3(0.98, 0.64, 0.99), Color("#3d6144"), 1.1)
	_foliage(st, Vector3(0.40, 3.49, 0.05), Vector3(1.15, 0.81, 1.03), Color("#6a8050"), 2.8)
	_foliage(st, Vector3(-1.58, 3.17, 0.03), Vector3(0.67, 0.52, 0.65), Color("#688052"), 0.9)
	_foliage(st, Vector3(1.60, 3.18, -0.65), Vector3(0.68, 0.45, 0.63), Color("#6c8554"), 3.2)
	_foliage(st, Vector3(-0.82, 3.73, -0.49), Vector3(0.75, 0.54, 0.73), Color("#76905b"), 2.6)
	_foliage(st, Vector3(0.34, 3.30, 1.27), Vector3(0.63, 0.52, 0.63), Color("#5c774d"), 0.7)
	return st.commit()
