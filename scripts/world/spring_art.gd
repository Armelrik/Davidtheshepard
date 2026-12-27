extends Node3D
## Decorative shallow spring: irregular banks, blue-green depth and slow ripples.
## Original vertex-colored geometry; no shader, texture or collision added.
## The water remains walkable for the existing shepherd/flock objective.

const SIDES := 40
const SAND := Color("#bca984")
const WET_SAND := Color("#a1a48b")
const SHALLOW := Color("#739d9e")
const DEEP := Color("#4b7f91")
const HIGHLIGHT := Color("#92b8be")
var _phase := 0.0
var _ripples: Array[MeshInstance3D] = []
var _ripple_origins: Array[Vector3] = []
var _material: StandardMaterial3D

func _ready() -> void:
	_material = StandardMaterial3D.new()
	_material.vertex_color_use_as_albedo = true
	_material.vertex_color_is_srgb = true
	_material.roughness = 0.85
	_set_surface($SandyBank, 6.63, 0.024, WET_SAND, SAND)
	_set_surface($ShallowRim, 5.57, 0.040, DEEP, SHALLOW)
	_set_surface($DeepWater, 4.55, 0.052, DEEP.darkened(0.06), DEEP)
	var positions: Array[Vector3] = [
		Vector3(-1.4, 0.068, -1.7), Vector3(1.8, 0.068, -1.0), Vector3(-0.3, 0.068, 1.6),
		Vector3(2.0, 0.068, 2.2), Vector3(-2.6, 0.068, 0.5), Vector3(0.2, 0.068, -3.4),
		Vector3(2.9, 0.068, -2.35), Vector3(-2.0, 0.068, 2.75)]
	var shared_ripple_mesh := _ripple_mesh()
	for i in range(positions.size()):
		var ripple: MeshInstance3D
		if i < 5:
			ripple = get_node("Ripple%d" % (i + 1)) as MeshInstance3D
		else:
			ripple = MeshInstance3D.new()
			ripple.name = "Ripple%d" % (i + 1)
			add_child(ripple)
		ripple.mesh = shared_ripple_mesh
		ripple.material_override = _material
		ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ripple.rotation = Vector3(0, -0.22 + 0.07 * float(i % 4), 0)
		ripple.position = positions[i]
		ripple.scale = Vector3(0.72 + 0.20 * float(i % 3), 1.0, 1.0)
		_ripples.append(ripple)
		_ripple_origins.append(positions[i])

func _point(angle: float, radius: float, y: float) -> Vector3:
	var irregularity := 1.0 + 0.105 * sin(angle * 3.0 + 0.6) + 0.047 * sin(angle * 7.0 - 0.2)
	return Vector3(cos(angle) * radius * irregularity * 1.06, y, sin(angle) * radius * irregularity * 0.95)

func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	# Positive Y normal; use clockwise winding for compatibility.
	if (c - a).cross(b - a).y < 0:
		var temporary := b
		b = c
		c = temporary
		var tint := cb
		cb = cc
		cc = tint
	st.set_normal(Vector3.UP)
	st.set_color(ca)
	st.add_vertex(a)
	st.set_normal(Vector3.UP)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_normal(Vector3.UP)
	st.set_color(cc)
	st.add_vertex(c)

func _set_surface(node: MeshInstance3D, radius: float, y: float, inner_col: Color, outer_col: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Three radial rings visually blend tones rather than hard flat circles.
	for i in range(SIDES):
		var a := TAU * float(i) / float(SIDES)
		var b := TAU * float(i + 1) / float(SIDES)
		var tint := outer_col.lerp(outer_col.lightened(0.07), 0.5 + 0.5 * sin(a * 2.0))
		_triangle(st, Vector3(0, y, 0), _point(a, radius * 0.45, y), _point(b, radius * 0.45, y), inner_col, inner_col, inner_col)
		for ring in range(2):
			var inner := radius * (0.45 if ring == 0 else 0.78)
			var outer := radius * (0.78 if ring == 0 else 1.0)
			var c0 := inner_col.lerp(outer_col, 0.0 if ring == 0 else 0.55)
			var c1 := inner_col.lerp(tint, 0.55 if ring == 0 else 1.0)
			_triangle(st, _point(a, inner, y), _point(a, outer, y), _point(b, outer, y), c0, c1, c1)
			_triangle(st, _point(a, inner, y), _point(b, outer, y), _point(b, inner, y), c0, c1, c0)
	node.position = Vector3.ZERO
	node.mesh = st.commit()
	node.material_override = _material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _ripple_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(7):
		var u0 := float(i) / 7.0
		var u1 := float(i + 1) / 7.0
		var a := Vector3((u0 - 0.5) * 1.25, 0, sin(u0 * PI) * 0.12)
		var b := Vector3((u1 - 0.5) * 1.25, 0, sin(u1 * PI) * 0.12)
		var half0 := 0.024 * sin(u0 * PI)
		var half1 := 0.024 * sin(u1 * PI)
		var ap := a + Vector3(0, 0, half0)
		var am := a - Vector3(0, 0, half0)
		var bp := b + Vector3(0, 0, half1)
		var bm := b - Vector3(0, 0, half1)
		_triangle(st, ap, am, bm, HIGHLIGHT, HIGHLIGHT, HIGHLIGHT)
		_triangle(st, ap, bm, bp, HIGHLIGHT, HIGHLIGHT, HIGHLIGHT)
	return st.commit()

func _process(delta: float) -> void:
	_phase = fmod(_phase + delta * 0.71, TAU)
	for i in range(_ripples.size()):
		var cycle := _phase + float(i) * 0.8
		var ripple := _ripples[i]
		ripple.position = _ripple_origins[i] + Vector3(sin(cycle) * 0.16, 0, cos(cycle * 0.72) * 0.12)
		ripple.scale.x = 0.70 + 0.20 * float(i % 3) + sin(cycle) * 0.13
