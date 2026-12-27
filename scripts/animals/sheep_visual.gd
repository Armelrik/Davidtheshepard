extends Node3D
## Original, reusable low-poly shepherd-flock art.
## Meshes are baked once per fleece variant; all parts use one shared vertex-colour
## material. The visible rig has no physics bodies and never changes gameplay.

static var _sets: Dictionary = {}
static var _material: StandardMaterial3D

const FLEECE := [Color("#ece1c7"), Color("#f9edd8"), Color("#d8c6a9")]
const FACE := [Color("#a58260"), Color("#bc9a77"), Color("#79604e")]
const LEG := Color("#856c50")
const HOOF := Color("#473d32")
const EAR_INNER := Color("#d3a68e")
const EYE := Color("#292723")
const NOSE := Color("#604a3b")

var _body: MeshInstance3D
var _head: MeshInstance3D
var _legs: Array[MeshInstance3D] = []
var _step := 0.0
var _walk := 0.0
var _idle := 0.0

func build(id: int) -> void:
	var variant := posmod(id, FLEECE.size())
	if not _sets.has(variant):
		_sets[variant] = _make_set(variant)
	var models: Dictionary = _sets[variant]
	_body = _part(models["body"], Vector3.ZERO, "Fleece")
	_head = _part(models["head"], Vector3(0, 0.78, -0.43), "Head")
	for z in [-0.31, 0.37]:
		for x in [-0.27, 0.27]:
			_legs.append(_part(models["leg"], Vector3(x, 0.52, z), "Leg"))
	_idle = float(id) * 1.73
	_step = float(id) * 0.93

func update_pose(delta: float, speed: float, recruited: bool) -> void:
	_idle = fmod(_idle + delta * 0.92, TAU)
	_step = fmod(_step + minf(speed * 7.5, 28.0) * delta, TAU)
	var blend := 1.0 - exp(-10.0 * delta)
	_walk = lerpf(_walk, clampf(speed / 1.8, 0.0, 1.0), blend)
	var stride := sin(_step) * _walk
	for i in range(_legs.size()):
		# Diagonal pairs alternate. Hooves rest on the ground at idle.
		_legs[i].rotation.x = stride * (0.50 if i == 0 or i == 3 else -0.50)
	_body.position.y = absf(stride) * 0.024 + sin(_idle) * 0.008
	var graze := (0.0 if recruited else smoothstep(0.25, 0.85, sin(_idle))) * (1.0 - _walk * 0.7)
	_head.position.y = lerpf(_head.position.y, 0.78 + _body.position.y - graze * 0.16, blend)
	_head.rotation.x = lerpf(_head.rotation.x, -graze * 1.05 - stride * 0.10, blend)
	_head.rotation.z = sin(_idle * 2.0) * 0.035

func _part(mesh: Mesh, position_in_rig: Vector3, part_name: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	part.mesh = mesh
	part.position = position_in_rig
	add_child(part)
	return part

static func _make_set(variant: int) -> Dictionary:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 1.0
	var wool: Color = FLEECE[variant]
	var skin: Color = FACE[variant]
	var body := _builder()
	# Sweeping main silhouette with individually sculpted, overlapping fleece clumps.
	_oval(body, Vector3(0, 0.70, 0.02), Vector3(0.46, 0.42, 0.59), wool.darkened(0.065), 10, 5)
	for side in [-1.0, 1.0]:
		for row in range(3):
			var z := -0.34 + float(row) * 0.33
			_oval(body, Vector3(side * 0.33, 0.70, z), Vector3(0.20, 0.25, 0.27), wool.lightened(0.015 * row), 8, 4)
		_oval(body, Vector3(side * 0.24, 0.90, -0.21), Vector3(0.24, 0.25, 0.31), wool.lightened(0.04), 8, 4)
		_oval(body, Vector3(side * 0.23, 0.89, 0.27), Vector3(0.26, 0.24, 0.29), wool.lightened(0.025), 8, 4)
		_oval(body, Vector3(side * 0.21, 0.48, 0.27), Vector3(0.23, 0.17, 0.28), wool.darkened(0.02), 8, 4)
	for z in [-0.29, 0.04, 0.35]:
		_oval(body, Vector3(0, 1.00, z), Vector3(0.28, 0.20, 0.28), wool.lightened(0.045), 8, 4)
	_oval(body, Vector3(0, 0.73, 0.63), Vector3(0.16, 0.18, 0.24), wool, 8, 4, Basis(Vector3.RIGHT, -0.4))
	# Long young sheep face, wool crest, swept ears and dark button eyes.
	var head := _builder()
	_oval(head, Vector3(0, -0.01, -0.13), Vector3(0.23, 0.25, 0.26), skin, 10, 5)
	_oval(head, Vector3(0, -0.08, -0.34), Vector3(0.18, 0.17, 0.20), skin.lightened(0.055), 10, 4)
	_oval(head, Vector3(0, 0.17, -0.08), Vector3(0.23, 0.16, 0.22), wool, 8, 4)
	_oval(head, Vector3(-0.09, 0.19, -0.20), Vector3(0.13, 0.12, 0.16), wool.lightened(0.06), 8, 4)
	_oval(head, Vector3(0.10, 0.20, -0.12), Vector3(0.14, 0.13, 0.16), wool.lightened(0.04), 8, 4)
	for side in [-1.0, 1.0]:
		var tilt := Basis(Vector3.FORWARD, side * 0.42)
		_oval(head, Vector3(side * 0.30, 0.075, -0.03), Vector3(0.22, 0.075, 0.12), skin.darkened(0.15), 8, 4, tilt)
		_oval(head, Vector3(side * 0.33, 0.065, -0.115), Vector3(0.14, 0.043, 0.044), EAR_INNER, 8, 4, tilt)
		_oval(head, Vector3(side * 0.207, 0.035, -0.213), Vector3(0.042, 0.056, 0.043), EYE, 8, 4)
		_oval(head, Vector3(side * 0.228, 0.052, -0.229), Vector3(0.012, 0.014, 0.012), Color("#eee8db"), 6, 3)
		_oval(head, Vector3(side * 0.066, -0.082, -0.504), Vector3(0.035, 0.021, 0.018), NOSE, 6, 3)
	_oval(head, Vector3(0, -0.169, -0.455), Vector3(0.087, 0.014, 0.032), NOSE, 6, 3)
	# Four shared articulated legs: a wool cuff, tapered shank and broad hoof.
	var leg := _builder()
	_oval(leg, Vector3(0, -0.035, 0), Vector3(0.13, 0.15, 0.13), wool, 8, 4)
	_oval(leg, Vector3(0, -0.23, 0), Vector3(0.075, 0.25, 0.081), LEG.lerp(skin, 0.45), 8, 4)
	_oval(leg, Vector3(0, -0.463, -0.019), Vector3(0.095, 0.057, 0.115), HOOF, 8, 4)
	return {"body": _finish(body), "head": _finish(head), "leg": _finish(leg)}

static func _builder() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(_material)
	return surface

static func _finish(surface: SurfaceTool) -> ArrayMesh:
	# A single material surface per piece: six draw calls per animal before shadows.
	surface.index()
	return surface.commit()

static func _point(radial: int, ring: int, segments: int, rings: int) -> Vector3:
	var t := PI * float(ring) / float(rings)
	var p := TAU * float(radial % segments) / float(segments)
	return Vector3(sin(t) * cos(p), cos(t), sin(t) * sin(p))

static func _oval(surface: SurfaceTool, center: Vector3, radii: Vector3, tint: Color, segments: int, rings: int, orientation := Basis.IDENTITY) -> void:
	for y in range(rings):
		for x in range(segments):
			var a := _point(x, y, segments, rings)
			var b := _point(x + 1, y, segments, rings)
			var c := _point(x, y + 1, segments, rings)
			var d := _point(x + 1, y + 1, segments, rings)
			if y != 0:
				_triangle(surface, [a, b, d], center, radii, tint, orientation)
			if y != rings - 1:
				_triangle(surface, [a, d, c], center, radii, tint, orientation)

static func _triangle(surface: SurfaceTool, points: Array[Vector3], center: Vector3, radii: Vector3, tint: Color, orientation: Basis) -> void:
	var a := orientation * (points[0] * radii)
	var b := orientation * (points[1] * radii)
	var c := orientation * (points[2] * radii)
	var outward := (b - a).cross(c - a).normalized()
	# Godot's front face is clockwise; retain outward normal, reverse order as needed.
	if outward.dot(a + b + c) > 0.0:
		var temporary := b
		b = c
		c = temporary
	else:
		outward = -outward
	for vertex in [a, b, c]:
		surface.set_color(tint)
		surface.set_normal(outward)
		surface.add_vertex(center + vertex)
