extends Node3D
## Stylized valley inspired by 1 Samuel 17, not a reconstruction.
## Floor y=0; central path and all quest positions remain unobstructed.
const Geometry := preload("res://scripts/world/geometry.gd")
const SAND := Color("#a49b89")
const OLIVE := Color("#647b68")
const ROCK := Color("#827b73")
const WOOD := Color("#68564b")
const BLUE := Color("#527587")
const RED := Color("#9c6657")
const LINEN := Color("#b8aea0")
const HALF_X := 29.0
const HALF_Z := 26.0
const OUTER_X := 96
const OUTER_Z := 93
const GROUND_Y := 0.006
const DETAIL_SEED := 170417
const DRY_GRASS := Color("#89967e")
const GREEN_GRASS := Color("#708970")
const TRAIL := Color("#b5aa98")
const HAZE := Color("#a9b5b3")
var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _terrain: Node3D
var _camps: Node3D
var _nature: Node3D

func _ready() -> void:
	_noise.seed = DETAIL_SEED
	_noise.frequency = 0.082
	_noise.fractal_octaves = 3
	_rng.seed = DETAIL_SEED
	_terrain = _section("Terrain")
	_camps = _section("Camps")
	_nature = _section("Landscape")
	_lighting()
	_ground_and_brook()
	_hills()
	_camp(1.0, BLUE, "Camp d’Israël")
	_camp(-1.0, RED, "Camp des Philistins")
	_landscape()

func _section(section_name: String) -> Node3D:
	var section := Node3D.new()
	section.name = section_name
	add_child(section)
	return section

func _collision(parent: Node3D, collision_name: String, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = collision_name
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	parent.add_child(body)

func _lighting() -> void:
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#87afc4")
	sky_material.sky_horizon_color = Color("#dce4e4")
	sky_material.ground_bottom_color = Color("#828a83")
	sky_material.ground_horizon_color = Color("#bac6c5")
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#e8eff4")
	environment.ambient_light_energy = 0.38
	var world := WorldEnvironment.new()
	world.name = "ValleyEnvironment"
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.name = "ValleySun"
	sun.rotation_degrees = Vector3(-49, -32, 0)
	sun.light_color = Color("#f7f7f5")
	sun.light_energy = 0.48
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 42.0
	add_child(sun)

# Original terrain mesh: all physics remain on the pre-existing flat box.
# The sculpted hills START outside both boundary walls and soft ground detail
# never changes elevation on the playable area.
func _surface(parent: Node3D, mesh_name: String, st: SurfaceTool, double_sided := false) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = mesh_name
	mesh.mesh = st.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	if double_sided:
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh

func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	var normal := (c - a).cross(b - a).normalized()
	st.set_normal(normal)
	st.set_color(ca)
	st.add_vertex(a)
	st.set_normal(normal)
	st.set_color(cb)
	st.add_vertex(b)
	st.set_normal(normal)
	st.set_color(cc)
	st.add_vertex(c)

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	_tri(st, a, b, c, ca, cb, cc)
	_tri(st, b, d, c, cb, cd, cc)

func _brook_z(x: float) -> float:
	return -2.0 + 0.40 * sin(x * 0.14) + 0.45 * smoothstep(13.0, 60.0, absf(x)) * sin(x * 0.29)

func _river_width(x: float) -> float:
	return 1.14 + 0.17 * sin(x * 0.24 + 1.3) + 0.11 * sin(x * 0.61)

func _hill_height(x: float, z: float) -> float:
	var edge := maxf(absf(x) - 30.0, absf(z) - 27.0)
	var rise := smoothstep(0.0, 19.0, edge)
	var ridge := 0.5 + 0.5 * sin(x * 0.064 + z * 0.081)
	var rough := _noise.get_noise_2d(x * 0.52 + 143.0, z * 0.52 - 23.0)
	var carved := smoothstep(3.0, 17.0, absf(z - _brook_z(x)))
	return rise * maxf(0.0, 4.5 + 9.0 * ridge + 8.0 * rough) * carved

func _vertex(x: float, z: float) -> Vector3:
	return Vector3(x, GROUND_Y + _hill_height(x, z), z)

func _terrain_color(p: Vector3) -> Color:
	var n := _noise.get_noise_2d(p.x, p.z)
	var m := _noise.get_noise_2d(p.x * 2.7 + 34.0, p.z * 2.7 - 79.0)
	var vegetation := clampf(0.44 + n * 0.85 + m * 0.17, 0.0, 1.0)
	var green := DRY_GRASS.lerp(GREEN_GRASS, clampf(0.4 + n * 0.75, 0.0, 1.0))
	var color := SAND.lerp(green, vegetation)
	var path_center := 0.65 * sin(p.z * 0.27)
	var trail := (1.0 - smoothstep(1.9, 3.8, absf(p.x - path_center))) * (1.0 - smoothstep(23.0, 28.0, absf(p.z)))
	# Weathered soil beside the encampments, gradually fading into grass.
	var camp_soil := (1.0 - smoothstep(3.8, 8.1, absf(absf(p.x) - 16.8))) * (1.0 - smoothstep(3.1, 7.3, absf(absf(p.z) - 17.2)))
	color = color.lerp(TRAIL, maxf(trail * 0.85, camp_soil * 0.60))
	var wet_bank := 1.0 - smoothstep(2.4, 5.2, absf(p.z - _brook_z(p.x)))
	color = color.lerp(Color("#9e9d8e"), wet_bank * 0.66)
	var dist := maxf(absf(p.x), absf(p.z))
	color = color.lerp(Color("#9ca79c"), smoothstep(3.0, 17.0, p.y) * 0.33)
	return color.lerp(HAZE, smoothstep(39.0, 96.0, dist) * 0.85)

func _ground_grid(st: SurfaceTool, exterior: bool) -> void:
	for x in range(-OUTER_X, OUTER_X, 3):
		for z in range(-OUTER_Z, OUTER_Z, 3):
			var inner := x >= -30 and x < 30 and z >= -27 and z < 27
			if exterior == inner:
				continue
			var a := _vertex(float(x), float(z))
			var b := _vertex(float(x + 3), float(z))
			var c := _vertex(float(x), float(z + 3))
			var d := _vertex(float(x + 3), float(z + 3))
			_quad(st, a, b, c, d, _terrain_color(a), _terrain_color(b), _terrain_color(c), _terrain_color(d))

func _ground_and_brook() -> void:
	_collision(_terrain, "Ground", Vector3(0, -0.5, 0), Vector3(58, 1, 52))
	for side in [-1, 1]:
		_collision(_terrain, "EdgeX%d" % (side + 1), Vector3(side * HALF_X, 2, 0), Vector3(1, 4, 53))
		_collision(_terrain, "EdgeZ%d" % (side + 1), Vector3(0, 2, side * HALF_Z), Vector3(59, 4, 1))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ground_grid(st, false)
	_surface(_terrain, "ValleyFloor", st)
	_build_brook()

func _hills() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ground_grid(st, true)
	_surface(_nature, "OuterRidges", st)

func _ribbon_vertex(x: float, cross: float, y: float, bank: bool) -> Vector3:
	var w := _river_width(x) + (0.91 if bank else 0.0)
	return Vector3(x, y, _brook_z(x) + w * cross)

func _ribbon_color(cross: float, bank: bool) -> Color:
	if bank:
		return Color("#a4a295").lerp(Color("#898e84"), 1.0 - absf(cross))
	return Color("#86aeb3").lerp(Color("#527d8a"), 1.0 - absf(cross))

func _build_brook() -> void:
	# Two continuous strips, rather than overlapping boxes. A meandering but
	# shallow wadi keeps the exact five collectible positions and is walkable.
	for bank in [true, false]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var y := 0.024 if bank else 0.041
		for i in range(-OUTER_X, OUTER_X, 2):
			for row in range(4):
				var u0 := -1.0 + row * 0.5
				var u1 := u0 + 0.5
				var a := _ribbon_vertex(float(i), u0, y, bank)
				var b := _ribbon_vertex(float(i + 2), u0, y, bank)
				var c := _ribbon_vertex(float(i), u1, y, bank)
				var d := _ribbon_vertex(float(i + 2), u1, y, bank)
				var c0 := _ribbon_color(u0, bank)
				var c1 := _ribbon_color(u1, bank)
				_quad(st, a, b, c, d, c0, c0, c1, c1)
		_surface(_terrain, "BrookBanks" if bank else "BrookWater", st)
	var ripples := SurfaceTool.new()
	ripples.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(45):
		var x := -57.0 + i * 2.6
		var z := _brook_z(x) + _rng.randf_range(-0.67, 0.67)
		var length := _rng.randf_range(0.38, 1.2)
		var a := Vector3(x, 0.045, z)
		var b := a + Vector3(length * 0.5, 0, -0.027)
		var c := a + Vector3(length * 0.5, 0, 0.033)
		var d := a + Vector3(length, 0, 0.01)
		var pale := Color("#bed4d5")
		_tri(ripples, a, b, c, pale, pale, pale)
		_tri(ripples, b, d, c, pale, pale, pale)
	_surface(_terrain, "BrookRipples", ripples)

func _camp(north_sign: float, accent: Color, camp_name: String) -> void:
	# Two distinct canvas colors are an artistic aid, not historical uniforms.
	var camp := Node3D.new()
	camp.name = "IsraeliteCamp" if north_sign > 0 else "PhilistineCamp"
	_camps.add_child(camp)
	var z := north_sign * 17.0
	for side in [-1, 1]:
		for i in range(2):
			var x: float = side * (15.0 + i * 5.3)
			_tent(camp, Vector3(x, 0, z + north_sign * (i % 2) * 2.5), accent, north_sign < 0)
			# Supplies remain by the tents, out of the quest corridor.
			Geometry.box(camp, Vector3(x, 0.32, z - north_sign * 3.6), Vector3(0.65, 0.64, 0.65), WOOD, true)
			Geometry.cylinder(camp, Vector3(x + side, 0.40, z - north_sign * 3.5), 0.25, 0.31, 0.8, Color("#a37861"), 7)
		var flag := Vector3(side * 12.0, 0, z)
		_banner(camp, flag, accent)
	_camp_details(camp, north_sign, accent)
	var label := Label3D.new()
	label.text = camp_name
	label.position = Vector3(0, 3.25, z + north_sign * 5.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 42
	label.outline_size = 8
	label.modulate = Color("#f2eee7")
	camp.add_child(label)

func _camp_details(camp: Node3D, sign_z: float, accent: Color) -> void:
	# Flat woven surfaces and canvas ties, visual-only and outside the quest lane.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trim := accent.lerp(LINEN, 0.35)
	for side in [-1, 1]:
		for i in range(2):
			var x: float = side * (15.0 + i * 5.3)
			var z: float = sign_z * (17.0 + (i % 2) * 2.5)
			var mat_pos := Vector3(x + side * 0.4, 0.025, z - sign_z * 2.75)
			for stripe in range(7):
				var low := mat_pos.x - 0.75 + stripe * 0.215
				var shade := trim if stripe % 2 == 0 else LINEN
				var a := Vector3(low, mat_pos.y, mat_pos.z - 0.46)
				var b := a + Vector3(0.215, 0, 0)
				var c := a + Vector3(0, 0, 0.92)
				var d := b + Vector3(0, 0, 0.92)
				_quad(st, a, b, c, d, shade, shade, shade, shade)
			# Narrow ties integrated into one mesh; do not extend into main lane.
			for tie_side in [-1, 1]:
				for offset in [-1.6, 1.6]:
					var anchor := Vector3(x + tie_side * 1.61, 0.27, z + offset)
					var stake := Vector3(x + tie_side * 2.05, 0.04, z + offset * 1.16)
					var strip_width := Vector3(0, 0, 0.018)
					_quad(st, anchor - strip_width, stake - strip_width, anchor + strip_width, stake + strip_width, WOOD, WOOD, WOOD, WOOD)
	_surface(camp, "WovenCampDetails", st, true)

func _tent(parent: Node3D, pos: Vector3, accent: Color, face_south: bool) -> void:
	var structure := Node3D.new()
	structure.position = pos
	if face_south:
		structure.rotation.y = PI
	parent.add_child(structure)
	# Three-dimensional folded canvas: two inclined rectangular roof panels.
	for side in [-1, 1]:
		var panel := Geometry.box(structure, Vector3(side * 0.83, 1.23, 0), Vector3(2.84, 0.12, 4.0), LINEN)
		panel.rotation.z = -side * atan2(2.25, 1.65)
		var stripe := Geometry.box(structure, Vector3(side * 0.83, 1.24, -1.78), Vector3(2.87, 0.15, 0.32), accent)
		stripe.rotation.z = panel.rotation.z
	# Rear/front walls are triangular polygon meshes. Double-sided canvas is intentional.
	var mesh := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = accent
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, mat)
	for z in [-1.97, 1.97]:
		mesh.surface_set_normal(Vector3(0, 0, -1 if z < 0 else 1))
		for p in [Vector3(-1.67, 0.02, z), Vector3(1.67, 0.02, z), Vector3(0, 2.42, z)]:
			mesh.surface_add_vertex(p)
	mesh.surface_end()
	var end_canvas := MeshInstance3D.new()
	end_canvas.mesh = mesh
	structure.add_child(end_canvas)
	Geometry.box(structure, Vector3(0, 0.65, -2.0), Vector3(0.95, 1.3, 0.035), Color("#4c4540"))
	Geometry.box(structure, Vector3(0, 0.67, 2.0), Vector3(0.95, 1.3, 0.035), Color("#4c4540"))
	Geometry.cylinder(structure, Vector3(0, 1.23, -2.02), 0.05, 0.07, 2.4, WOOD, 6)
	_collision(structure, "TentCollision", Vector3(0, 1.0, 0), Vector3(3.2, 2, 3.9))

func _banner(parent: Node3D, pos: Vector3, accent: Color) -> void:
	Geometry.cylinder(parent, pos + Vector3(0, 1.65, 0), 0.07, 0.10, 3.3, WOOD, 7)
	Geometry.box(parent, pos + Vector3(0.48, 2.65, 0), Vector3(0.96, 0.88, 0.065), accent)
	Geometry.box(parent, pos + Vector3(0.48, 2.35, 0), Vector3(0.96, 0.09, 0.075), LINEN)
	Geometry.sph(parent, pos + Vector3(0, 3.4, 0), Vector3.ONE * 0.18, LINEN)

func _landscape() -> void:
	# Tree spacing (and trunk collisions) unchanged; all new scatter is visual-only
	# and kept low and clear of the primary quest area, x=[-10,10].
	for side in [-1, 1]:
		for i in range(4):
			var z := -11.0 + i * 7.0
			var x: float = side * (20.2 + (i % 2) * 2)
			_tree(Vector3(x, 0, z))
	_scatter_rock_banks()
	_scatter_grass()

func _batch(mesh: Mesh, batch_name: String, transforms: Array[Transform3D], colors: Array[Color]) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.WHITE
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i, transforms[i])
		multimesh.set_instance_color(i, colors[i])
	var batch := MultiMeshInstance3D.new()
	batch.name = batch_name
	batch.material_override = material
	batch.multimesh = multimesh
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nature.add_child(batch)

func _scatter_rock_banks() -> void:
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	for side in [-1, 1]:
		for i in range(43):
			var x: float = side * _rng.randf_range(10.8, 28.0)
			var z: float = _brook_z(x) + _rng.randf_range(1.6, 3.7) * (1.0 if i % 2 == 0 else -1.0)
			var size := _rng.randf_range(0.16, 0.66)
			var basis := Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3(size, size * 0.54, size * 0.77))
			transforms.append(Transform3D(basis, Vector3(x, size * 0.20, z)))
			colors.append(ROCK.lerp(Color("#c1bba8"), _rng.randf_range(0.08, 0.72)))
	var shape := SphereMesh.new()
	shape.radial_segments = 6
	shape.rings = 3
	shape.radius = 0.5
	shape.height = 1.0
	_batch(shape, "BankPebbles", transforms, colors)

func _scatter_grass() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Five angular blades per tuft, one mesh shared by all instances.
	for i in range(5):
		var angle := i * TAU / 5.0
		var direction := Vector3(cos(angle), 0, sin(angle))
		var cross := Vector3(-direction.z, 0.0, direction.x)
		var height := 0.26 + 0.08 * float(i % 3)
		_tri(st, direction * 0.03 - cross * 0.039, direction * 0.03 + cross * 0.039,
			direction * (0.10 + 0.02 * i) + Vector3.UP * height,
			Color("#c5d0bc"), Color("#c5d0bc"), Color.WHITE)
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	for i in range(500):
		var x := _rng.randf_range(-27.6, 27.6)
		var z := _rng.randf_range(-24.4, 24.4)
		# Open, lightly trampled center and camp approaches. No visual clutter
		# around the stones nor tent/prop intersections.
		if absf(x) < 10.4 or (absf(z) > 12.0 and absf(x) > 12.0 and absf(x) < 24.5):
			continue
		var bank_distance := absf(z - _brook_z(x))
		if bank_distance < 1.7:
			continue
		if _noise.get_noise_2d(x, z) < -0.10 and bank_distance > 5.2:
			continue
		var size := _rng.randf_range(0.50, 1.14)
		var basis := Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3.ONE * size)
		transforms.append(Transform3D(basis, Vector3(x, GROUND_Y, z)))
		colors.append(DRY_GRASS.lerp(GREEN_GRASS, _rng.randf()))
	_batch(st.commit(), "MeadowTufts", transforms, colors)

func _tree(pos: Vector3) -> void:
	var tree := Node3D.new()
	tree.position = pos
	_nature.add_child(tree)
	Geometry.cylinder(tree, Vector3(0, 0.95, 0), 0.16, 0.28, 1.9, WOOD, 7)
	Geometry.sph(tree, Vector3(0, 2.45, 0), Vector3(2.05, 1.42, 1.85), OLIVE)
	Geometry.sph(tree, Vector3(-0.9, 2.05, 0.25), Vector3(1.75, 1.2, 1.55), Color("#819680"))
	Geometry.sph(tree, Vector3(0.9, 2.17, -0.2), Vector3(1.85, 1.2, 1.55), Color("#5f7563"))
	_collision(tree, "Trunk", Vector3(0, 0.95, 0), Vector3(0.55, 1.9, 0.55))
