extends Node3D
## An original, fictional hamlet inspired by the pastoral setting of Bethlehem.
## Only house footprints collide; the plaza, lanes, stalls and pottery are decorative.
## Detailed shapes are baked into a handful of vertex-colored meshes for Web/mobile.

const STONE_BASE := Color("#a59a8b")
const STONE_LIGHT := Color("#c7b9aa")
const STONE_DARK := Color("#80766b")
const MUD := Color("#95816c")
const WOOD := Color("#705a4c")
const WOOD_LIGHT := Color("#927760")
const SHADOW := Color("#46413b")
const LINEN := Color("#d4c9b9")
const OCHRE := Color("#aa725e")
const TEAL := Color("#66817c")
const EARTH := Color("#b3a797")
const PALE_EARTH := Color("#c4b8a8")
const PLAZA_Y := 0.024

var _rng := RandomNumberGenerator.new()
var _material: StandardMaterial3D
var _cloth_panels: Array[Node3D] = []
var _wind_time: float = 0.0

func _ready() -> void:
	_rng.seed = 42716
	_material = StandardMaterial3D.new()
	_material.vertex_color_use_as_albedo = true
	_material.vertex_color_is_srgb = true
	_material.roughness = 1.0
	# Village entrances remain open on the north and west.
	_build_plaza()
	_make_house("TerraceHouse", Vector3(-7.8, 0, 8.4), Vector2(5.5, 4.2), 2.8, 0.0, TEAL)
	_make_house("NorthHouse", Vector3(6, 0, -7), Vector2(5.4, 4.3), 3.1, PI, OCHRE)
	_make_house("EastHouse", Vector3(10, 0, 3.5), Vector2(4.5, 4.8), 3.4, PI / 2.0, LINEN)
	_make_house("SouthHouse", Vector3(3.8, 0, 11.6), Vector2(6.0, 4.4), 3.0, 0.0, TEAL)
	_build_market()
	_build_well()
	_build_courtyard_props()
	_build_rooftop_activity()
	_build_market_produce()
	preload("res://scripts/world/court_craft_detail.gd").install(self, "bethlehem")

func _process(delta: float) -> void:
	# Wind movement is bounded, cosmetic and inherits normal game pause.
	_wind_time = fmod(_wind_time + delta, TAU / 1.7)
	for i in range(_cloth_panels.size()):
		_cloth_panels[i].rotation.x = 0.075 * sin(_wind_time * 1.7 + float(i) * 1.4)

func _surface() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func _finish(parent: Node3D, node_name: String, st: SurfaceTool, shadows := true) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = node_name
	mesh.mesh = st.commit()
	mesh.material_override = _material
	if not shadows:
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh

func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, outward: Vector3) -> void:
	# Godot's front face winding is clockwise. Orient every triangle outwards.
	var normal := (c - a).cross(b - a).normalized()
	if normal.dot(outward) < 0:
		var temporary := b
		b = c
		c = temporary
		normal = -normal
	for vertex in [a, b, c]:
		st.set_normal(normal)
		st.set_color(col)
		st.add_vertex(vertex)

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, normal: Vector3) -> void:
	_triangle(st, a, b, c, col, normal)
	_triangle(st, a, c, d, col, normal)

func _block(st: SurfaceTool, center: Vector3, size: Vector3, col: Color) -> void:
	var half := size * 0.5
	var a := center + Vector3(-half.x, -half.y, -half.z)
	var b := center + Vector3(half.x, -half.y, -half.z)
	var c := center + Vector3(half.x, -half.y, half.z)
	var d := center + Vector3(-half.x, -half.y, half.z)
	var e := a + Vector3.UP * size.y
	var f := b + Vector3.UP * size.y
	var g := c + Vector3.UP * size.y
	var h := d + Vector3.UP * size.y
	_quad(st, a, b, f, e, col, Vector3.FORWARD)
	_quad(st, b, c, g, f, col.darkened(0.035), Vector3.RIGHT)
	_quad(st, c, d, h, g, col, Vector3.BACK)
	_quad(st, d, a, e, h, col.darkened(0.035), Vector3.LEFT)
	_quad(st, e, f, g, h, col.lightened(0.03), Vector3.UP)
	_quad(st, a, b, c, d, col.darkened(0.13), Vector3.DOWN)

func _ring(st: SurfaceTool, center: Vector3, profile: Array[Vector2], col: Color, sides := 10) -> void:
	# Each profile point is (radius, elevation). The profile can double back to
	# form a visible hollow lip, useful for ceramic jars and stone well rims.
	for row in range(profile.size() - 1):
		var r0 := profile[row].x
		var r1 := profile[row + 1].x
		var y0 := profile[row].y
		var y1 := profile[row + 1].y
		for i in range(sides):
			var a0 := TAU * float(i) / float(sides)
			var a1 := TAU * float(i + 1) / float(sides)
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var normal := (d0 + d1).normalized() * (y1 - y0) + Vector3.UP * (r0 - r1)
			var a := center + d0 * r0 + Vector3.UP * y0
			var b := center + d1 * r0 + Vector3.UP * y0
			var c := center + d1 * r1 + Vector3.UP * y1
			var d := center + d0 * r1 + Vector3.UP * y1
			_quad(st, a, b, c, d, col.lerp(col.lightened(0.08), float(i % 3) * 0.2), normal)

func _jar(st: SurfaceTool, center: Vector3, radius: float, height: float, col: Color) -> void:
	var profile: Array[Vector2] = [
		Vector2(radius * 0.57, 0.0), Vector2(radius * 0.83, height * 0.09),
		Vector2(radius, height * 0.38), Vector2(radius * 0.87, height * 0.7),
		Vector2(radius * 0.47, height * 0.86), Vector2(radius * 0.47, height * 0.93),
		Vector2(radius * 0.60, height * 0.93), Vector2(radius * 0.60, height),
		Vector2(radius * 0.44, height), Vector2(radius * 0.37, height * 0.91),
		Vector2(radius * 0.37, height * 0.84)]
	_ring(st, center, profile, col, 10)
	_ring(st, center, [Vector2(radius * 0.91, height * 0.19), Vector2(radius * 0.95, height * 0.235)], col.darkened(0.20), 10)

func _make_house(node_name: String, at: Vector3, size: Vector2, height: float, yaw: float, accent: Color) -> void:
	var house := Node3D.new()
	house.name = node_name
	house.position = at
	house.rotation.y = yaw
	add_child(house)
	var st := _surface()
	var w := size.x
	var d := size.y
	# Plastered core with individual limestone facing blocks and a wooden door.
	_block(st, Vector3(0, height * 0.5, 0), Vector3(w, height, d), STONE_DARK)
	var rows := ceili(height / 0.42)
	for side in range(4):
		var span := w if side % 2 == 0 else d
		var count := ceili(span / 0.64)
		var unit := span / float(count)
		var base_height := height / float(rows)
		for row in range(rows):
			for i in range(count + 1):
				var s := -span / 2.0 + unit * (float(i) + (0.25 if row % 2 == 0 else -0.25))
				var low := maxf(-span / 2.0, s - unit * 0.5 + 0.018)
				var high := minf(span / 2.0, s + unit * 0.5 - 0.018)
				if high <= low:
					continue
				var h := (float(row) + 0.5) * base_height
				var x := (high + low) * 0.5
				# Door and high window silhouettes remain visible on the front.
				if side == 0 and ((absf(x) < 0.67 and h < 1.88) or (absf(x - (w * 0.31)) < 0.39 and h > 1.58 and h < 2.39)):
					continue
				var tint := STONE_BASE.lerp(STONE_LIGHT, _rng.randf_range(0.18, 0.8)).darkened(_rng.randf_range(0.0, 0.10))
				var depth := _rng.randf_range(0.115, 0.18)
				var brick_size := Vector3(high - low, base_height - 0.028, depth)
				var brick_pos := Vector3(x, h, -d / 2.0) if side == 0 else Vector3(-x, h, d / 2.0)
				if side == 1 or side == 3:
					brick_size = Vector3(depth, brick_size.y, brick_size.x)
					brick_pos = Vector3(w / 2.0 if side == 1 else -w / 2.0, h, x)
				_block(st, brick_pos, brick_size, tint)
	# Flat packed-earth roof, timber beam ends and low parapet.
	_block(st, Vector3(0, height + 0.055, 0), Vector3(w + 0.24, 0.23, d + 0.24), MUD)
	for i in range(ceili(w / 0.60)):
		var x := -w / 2.0 + 0.30 + float(i) * 0.60
		_block(st, Vector3(x, height - 0.10, 0), Vector3(0.115, 0.145, d + 0.45), WOOD)
	for z in [-d / 2.0, d / 2.0]:
		_block(st, Vector3(0, height + 0.34, z), Vector3(w + 0.18, 0.46, 0.22), STONE_BASE)
		_block(st, Vector3(0, height + 0.59, z), Vector3(w + 0.24, 0.11, 0.26), STONE_LIGHT)
	for x in [-w / 2.0, w / 2.0]:
		_block(st, Vector3(x, height + 0.34, 0), Vector3(0.22, 0.46, d - 0.22), STONE_BASE)
		_block(st, Vector3(x, height + 0.59, 0), Vector3(0.26, 0.11, d - 0.16), STONE_LIGHT)
	# Inset door jamb, raised lintel, individual vertical planks, small ring grip.
	var front := -d * 0.5 - 0.13
	_block(st, Vector3(0, 0.93, front + 0.015), Vector3(1.38, 1.87, 0.14), SHADOW)
	for side in [-1, 1]:
		_block(st, Vector3(side * 0.70, 0.94, front - 0.04), Vector3(0.22, 1.88, 0.25), STONE_LIGHT)
	_block(st, Vector3(0, 1.94, front - 0.04), Vector3(1.68, 0.25, 0.25), STONE_LIGHT)
	for i in range(6):
		var col := WOOD.lerp(WOOD_LIGHT, _rng.randf_range(0.2, 0.8))
		_block(st, Vector3(-0.49 + float(i) * 0.194, 0.91, front - 0.06), Vector3(0.176, 1.72, 0.15), col)
	for y in [0.4, 1.42]:
		_block(st, Vector3(0, y, front - 0.15), Vector3(1.16, 0.13, 0.10), WOOD)
	_block(st, Vector3(0.39, 0.91, front - 0.21), Vector3(0.15, 0.11, 0.07), STONE_DARK)
	_block(st, Vector3(0, 0.075, front - 0.24), Vector3(1.7, 0.15, 0.62), STONE_LIGHT)
	# Deep little high window, lintel and two timber shutters.
	var wx := w * 0.31
	_block(st, Vector3(wx, 1.98, front + 0.02), Vector3(0.77, 0.66, 0.15), SHADOW)
	for side in [-1, 1]:
		_block(st, Vector3(wx + float(side) * 0.48, 1.98, front - 0.055), Vector3(0.19, 0.72, 0.23), accent)
	_block(st, Vector3(wx, 1.61, front - 0.07), Vector3(0.97, 0.17, 0.34), STONE_LIGHT)
	_block(st, Vector3(wx, 2.37, front - 0.04), Vector3(0.93, 0.16, 0.26), STONE_LIGHT)
	# A few handmade pots sit out of the doorway beneath the wall.
	_jar(st, Vector3(-w / 2.0 + 0.58, 0.02, front - 0.53), 0.27, 0.73, OCHRE)
	_jar(st, Vector3(-w / 2.0 + 1.02, 0.02, front - 0.79), 0.23, 0.48, MUD)
	_add_domestic_facade_details(st, w, d, height, accent)
	_finish(house, "StoneworkAndRoof", st)
	var solid := StaticBody3D.new()
	solid.name = "HouseCollision"
	solid.position.y = height / 2.0
	solid.collision_layer = 1
	solid.collision_mask = 0
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(w + 0.06, height, d + 0.06)
	collider.shape = shape
	solid.add_child(collider)
	house.add_child(solid)

# Small domestic details are baked into the existing house surface. All doors
# remain closed: the solid footprints, navigation and interactions stay intact.
# The geometry evokes a fictional village, not a reconstruction of ancient buildings.
func _add_domestic_facade_details(st: SurfaceTool, w: float, d: float, height: float, accent: Color) -> void:
	# A narrow woven sunshade protects the threshold. It stays above the player
	# and no farther out than the existing doorstep, keeping the lane readable.
	var front := -d * 0.5
	var inner := front - 0.17
	var outer := front - 0.63
	var upper_y := 2.36
	var lower_y := 2.24
	var awning_accent := accent.lerp(LINEN, 0.24)
	for x in [-0.84, 0.84]:
		_block(st, Vector3(x, 2.26, (inner + outer) * 0.5), Vector3(0.10, 0.11, 0.56), WOOD)
	_block(st, Vector3(0, 2.24, outer + 0.025), Vector3(1.82, 0.08, 0.09), WOOD_LIGHT)
	for i in range(7):
		var x0 := -0.91 + 1.82 * float(i) / 7.0
		var x1 := -0.91 + 1.82 * float(i + 1) / 7.0
		var tint := awning_accent if i % 3 != 1 else LINEN
		var a := Vector3(x0, upper_y, inner)
		var b := Vector3(x1, upper_y, inner)
		var c := Vector3(x1, lower_y, outer)
		var e := Vector3(x0, lower_y, outer)
		_quad(st, a, b, c, e, tint, Vector3.UP)
		_quad(st, a - Vector3.UP * 0.014, b - Vector3.UP * 0.014, c - Vector3.UP * 0.014, e - Vector3.UP * 0.014, tint.darkened(0.07), Vector3.DOWN)
		_quad(st, e, c, c - Vector3.UP * 0.09, e - Vector3.UP * 0.09, tint.darkened(0.04), Vector3.FORWARD)
	# Shuttered high windows on the rear and right elevations are readable from
	# the elevated camera; they are shallow closed trim against the existing core.
	var y := height * 0.69
	_add_shuttered_window(st, Vector3(-w * 0.23, y, d * 0.5), Vector3.BACK, accent)
	_add_shuttered_window(st, Vector3(w * 0.5, y, -d * 0.19), Vector3.RIGHT, accent)

func _add_shuttered_window(st: SurfaceTool, at: Vector3, outward: Vector3, accent: Color) -> void:
	var across := Vector3.RIGHT if outward == Vector3.BACK else Vector3.BACK
	# Width and depth axes swap for the side wall without changing collision.
	var horizontal := func(width: float, h: float, depth: float) -> Vector3:
		return Vector3(width, h, depth) if outward == Vector3.BACK else Vector3(depth, h, width)
	var c := at + outward * 0.13
	_block(st, c, horizontal.call(0.78, 0.63, 0.10), SHADOW)
	for offset in [-0.31, 0.31]:
		var shutter := c + across * float(offset) + outward * 0.07
		_block(st, shutter, horizontal.call(0.29, 0.55, 0.11), accent.darkened(0.04))
		for k in range(3):
			_block(st, shutter + Vector3.UP * (-0.17 + float(k) * 0.17) + outward * 0.063, horizontal.call(0.24, 0.045, 0.025), WOOD_LIGHT)
	_block(st, c + Vector3.UP * -0.37 + outward * 0.015, horizontal.call(0.99, 0.13, 0.26), STONE_LIGHT)
	_block(st, c + Vector3.UP * 0.36, horizontal.call(0.97, 0.12, 0.20), STONE_LIGHT)

func _build_plaza() -> void:
	var st := _surface()
	# Unraised packed-earth apron and open irregular plaza, with stone path from
	# the enclos to the west. A foliage exclusion makes the lane legible.
	var center := Vector3(-0.8, PLAZA_Y, 0.6)
	var vertices := [
		Vector3(-11, PLAZA_Y, -1.5), Vector3(-6, PLAZA_Y, -8.0), Vector3(3.8, PLAZA_Y, -7.5),
		Vector3(9.4, PLAZA_Y, -2.0), Vector3(7.7, PLAZA_Y, 7.3), Vector3(2.0, PLAZA_Y, 10.1),
		Vector3(-8.8, PLAZA_Y, 9.0)]
	for i in range(vertices.size()):
		_triangle(st, center, vertices[i], vertices[(i + 1) % vertices.size()], EARTH.lerp(PALE_EARTH, _rng.randf_range(0.1, 0.45)), Vector3.UP)
	var from := Vector3(-18.4, PLAZA_Y + 0.002, 0.6)
	var to := Vector3(-8.4, PLAZA_Y + 0.002, -0.1)
	_quad(st, from + Vector3(0, 0, -1.15), to + Vector3(0, 0, -1.5), to + Vector3(0, 0, 1.5), from + Vector3(0, 0, 1.15), EARTH, Vector3.UP)
	_finish(self, "PackedEarthPlaza", st, false)
	var paving := _surface()
	# Hand-laid flat stepping stones, irregular spacing/width. The surface never
	# creates a physics bump. A few sets cross the plaza between exterior doors.
	for i in range(24):
		var phase := float(i) / 23.0
		var p := from.lerp(to, phase)
		p.z += sin(phase * PI) * -0.26
		var wide := _rng.randf_range(1.05, 1.35)
		_block(paving, Vector3(p.x, 0.045, p.z), Vector3(_rng.randf_range(0.25, 0.39), 0.035, wide), STONE_LIGHT.lerp(STONE_BASE, _rng.randf()))
	for i in range(43):
		var x := _rng.randf_range(-6.3, 5.2)
		var z := _rng.randf_range(-6, 7.6)
		_block(paving, Vector3(x, 0.045, z), Vector3(_rng.randf_range(0.24, 0.50), 0.034, _rng.randf_range(0.23, 0.50)), STONE_BASE.lerp(STONE_LIGHT, _rng.randf()))
	_finish(self, "FootpathStonePaving", paving, false)

func _build_market() -> void:
	var stall := Node3D.new()
	stall.name = "LinenMarketAwning"
	stall.position = Vector3(-0.5, 0, -7.1)
	add_child(stall)
	var st := _surface()
	# Timber shade frame and alternating flax/teal cloth. The canopy has a
	# raised ridge and a draped edge, not a modern market tent.
	for x in [-1.75, 1.75]:
		for z in [-1.22, 1.22]:
			_block(st, Vector3(x, 1.26, z), Vector3(0.13, 2.52, 0.13), WOOD)
		_block(st, Vector3(x, 2.43, 0), Vector3(0.11, 0.12, 2.65), WOOD)
		_block(st, Vector3(x, 2.65, 0), Vector3(0.11, 0.54, 0.11), WOOD)
	_block(st, Vector3(0, 2.91, 0), Vector3(3.78, 0.10, 0.11), WOOD)
	for i in range(8):
		var x0 := -1.92 + float(i) * 0.48
		var x1 := x0 + 0.48
		var tint := LINEN if i % 4 != 0 else TEAL
		for side in [-1, 1]:
			var z_end := float(side) * 1.45
			var a := Vector3(x0, 2.98, 0)
			var b := Vector3(x1, 2.98, 0)
			var c := Vector3(x1, 2.50, z_end)
			var d := Vector3(x0, 2.50, z_end)
			_quad(st, a, b, c, d, tint, Vector3.UP)
			_quad(st, a - Vector3.UP * 0.012, b - Vector3.UP * 0.012, c - Vector3.UP * 0.012, d - Vector3.UP * 0.012, tint.darkened(0.08), Vector3.DOWN)
			_quad(st, d, c, c - Vector3.UP * (0.21 if i % 2 == 0 else 0.15), d - Vector3.UP * (0.21 if i % 2 == 0 else 0.15), tint, Vector3(0, 0, side))
	_block(st, Vector3(0, 0.75, 0.5), Vector3(2.72, 0.16, 0.86), WOOD_LIGHT)
	for x in [-1.13, 1.13]:
		for z in [0.20, 0.80]:
			_block(st, Vector3(x, 0.36, z), Vector3(0.14, 0.73, 0.14), WOOD)
	_jar(st, Vector3(-0.88, 0.84, 0.5), 0.22, 0.47, OCHRE)
	_jar(st, Vector3(-0.31, 0.84, 0.5), 0.19, 0.34, MUD)
	_jar(st, Vector3(0.35, 0.84, 0.5), 0.24, 0.35, OCHRE.lightened(0.12))
	_jar(st, Vector3(0.94, 0.84, 0.52), 0.18, 0.28, LINEN)
	_finish(stall, "FrameCanopyAndCeramics", st)

func _build_well() -> void:
	var well := Node3D.new()
	well.name = "CourtyardWell"
	well.position = Vector3(-0.4, 0, 3.8)
	add_child(well)
	var st := _surface()
	# Raised rim of irregular courses. A dark inner bowl is symbolic and visual;
	# no hazard/collision because the first chapter has no falling mechanic.
	_ring(st, Vector3.ZERO, [Vector2(0.98, 0.03), Vector2(0.96, 0.68), Vector2(0.86, 0.76), Vector2(0.59, 0.76), Vector2(0.57, 0.13)], STONE_BASE, 12)
	for row in range(3):
		for i in range(12):
			var a := TAU * (float(i) + float(row % 2) * 0.5) / 12.0
			var radius := 0.96
			var p := Vector3(cos(a) * radius, 0.14 + float(row) * 0.20, sin(a) * radius)
			_ring(st, p, [Vector2(0.17, -0.075), Vector2(0.19, 0.0), Vector2(0.16, 0.075)], STONE_LIGHT.lerp(STONE_DARK, _rng.randf_range(0.2, 0.5)), 6)
	var water_color := Color("#416b79")
	for i in range(18):
		var a := TAU * float(i) / 18.0
		var b := TAU * float(i + 1) / 18.0
		_triangle(st, Vector3.UP * 0.21, Vector3(cos(a) * 0.57, 0.21, sin(a) * 0.57), Vector3(cos(b) * 0.57, 0.21, sin(b) * 0.57), water_color, Vector3.UP)
	for x in [-0.73, 0.73]:
		_block(st, Vector3(x, 1.23, 0), Vector3(0.13, 2.46, 0.16), WOOD)
	_block(st, Vector3(0, 2.36, 0), Vector3(1.82, 0.15, 0.16), WOOD)
	_block(st, Vector3(0, 1.87, 0), Vector3(1.73, 0.10, 0.10), WOOD_LIGHT)
	_block(st, Vector3(0, 1.35, 0), Vector3(0.035, 1.05, 0.035), LINEN)
	_jar(st, Vector3(1.25, 0.02, 0.38), 0.29, 0.70, OCHRE)
	_finish(well, "StoneRimAndDrawbeam", st)

func _build_courtyard_props() -> void:
	var st := _surface()
	for i in range(3):
		var p := Vector3(-4.8 + float(i) * 0.45, 0.03, 6.0)
		_jar(st, p, 0.22 + i * 0.026, 0.53 + i * 0.10, OCHRE.lerp(MUD, float(i) * 0.3))
	# Short, non-solid bench under shade tree.
	_block(st, Vector3(-4.3, 0.43, 4.9), Vector3(1.65, 0.17, 0.46), STONE_LIGHT)
	for x in [-4.9, -3.7]:
		_block(st, Vector3(x, 0.19, 4.9), Vector3(0.29, 0.39, 0.37), STONE_BASE)
	_finish(self, "CourtyardCeramicsAndBench", st)

func _build_rooftop_activity() -> void:
	# Quiet everyday life: linen dries above the terrace, not in the open
	# walking lanes. All details sit within the existing solid house.
	var roof := Node3D.new()
	roof.name = "TerraceDailyLife"
	get_node("TerraceHouse").add_child(roof)
	roof.position.y = 2.98
	var st := _surface()
	# Reed mat with subtle bands, a low basket and rolled woven cloth.
	_block(st, Vector3(-1.36, 0.018, 0.4), Vector3(1.63, 0.036, 0.95), LINEN)
	for i in range(7):
		var x := -2.05 + float(i) * 0.23
		_block(st, Vector3(x, 0.041, 0.4), Vector3(0.048, 0.018, 0.91), TEAL.lerp(LINEN, 0.35))
	_ring(st, Vector3(1.45, 0.012, 0.66), [Vector2(0.27, 0), Vector2(0.39, 0.3), Vector2(0.36, 0.32), Vector2(0.32, 0.29), Vector2(0.24, 0.06)], WOOD_LIGHT.lerp(LINEN, 0.4), 12)
	for i in range(3):
		_block(st, Vector3(1.39 + 0.10 * float(i), 0.17, 0.62), Vector3(0.18, 0.16, 0.39), LINEN.lerp(TEAL, float(i) * 0.3))
	# Cloth line posts rest on the rooftop and never extend over its footprint.
	for x in [-1.89, 1.89]:
		_block(st, Vector3(x, 0.77, -0.75), Vector3(0.11, 1.54, 0.11), WOOD)
	_block(st, Vector3(0, 1.46, -0.75), Vector3(3.79, 0.026, 0.026), LINEN.darkened(0.15))
	_finish(roof, "ReedMatBasketAndDryingLine", st)
	_add_cloth_panel(roof, Vector3(-0.88, 1.46, -0.75), 0.93, 0.67, LINEN, TEAL)
	_add_cloth_panel(roof, Vector3(0.54, 1.46, -0.75), 1.13, 0.81, TEAL.lerp(LINEN, 0.4), LINEN)

func _add_cloth_panel(parent: Node3D, at: Vector3, width: float, height: float, col: Color, stripe: Color) -> void:
	# Double-sided folded fabric triangles, pivoting from the top rope edge;
	# paired folds prevent a flat billboard appearance from either side.
	var panel := Node3D.new()
	panel.name = "LinenPanel%d" % (_cloth_panels.size() + 1)
	panel.position = at
	parent.add_child(panel)
	_cloth_panels.append(panel)
	var st := _surface()
	for i in range(6):
		var x0 := -width * 0.5 + width * float(i) / 6.0
		var x1 := -width * 0.5 + width * float(i + 1) / 6.0
		var z0 := 0.035 if i % 2 == 0 else -0.035
		var z1 := -z0
		var a := Vector3(x0, 0, 0)
		var b := Vector3(x1, 0, 0)
		var c := Vector3(x1, -height * 0.84, z1)
		var d := Vector3(x0, -height * 0.84, z0)
		var e := Vector3(x0, -height, z0)
		var f := Vector3(x1, -height, z1)
		_quad(st, a, b, c, d, col, Vector3.BACK)
		_quad(st, a, b, c, d, col.darkened(0.04), Vector3.FORWARD)
		_quad(st, d, c, f, e, stripe, Vector3.BACK)
		_quad(st, d, c, f, e, stripe.darkened(0.04), Vector3.FORWARD)
	_finish(panel, "WovenLinen", st, false)

func _build_market_produce() -> void:
	# Goods tucked under the back of the pre-existing canopy. No walkable
	# routes or mission targets are moved, and no interactable is registered.
	var stall := get_node("LinenMarketAwning") as Node3D
	var st := _surface()
	for x in [-1.16, 0.0, 1.16]:
		var basket := Vector3(x, 0.025, -0.65)
		_ring(st, basket, [Vector2(0.26, 0), Vector2(0.40, 0.28), Vector2(0.38, 0.31), Vector2(0.33, 0.28), Vector2(0.22, 0.04)], WOOD_LIGHT.lerp(LINEN, 0.28), 12)
		_ring(st, basket, [Vector2(0.38, 0.19), Vector2(0.39, 0.215)], WOOD, 12)
		var fruit_color := Color("#829378") if x == 0.0 else OCHRE.lerp(LINEN, 0.25)
		for j in range(7):
			var angle := TAU * float(j) / 6.0
			var fruit_pos := basket + Vector3(cos(angle) * 0.215, 0.23, sin(angle) * 0.215) if j < 6 else basket + Vector3.UP * 0.29
			_ring(st, fruit_pos, [Vector2(0.0, 0), Vector2(0.105, 0.055), Vector2(0.085, 0.14), Vector2(0.0, 0.16)], fruit_color.lightened(float(j % 3) * 0.04), 6)
	_finish(stall, "WovenBasketsAndProduce", st)
