extends Node3D
## Stylized valley inspired by 1 Samuel 17, not a reconstruction.
## Floor y=0; central path and all quest positions remain unobstructed.
const Geometry := preload("res://scripts/world/geometry.gd")
const SAND := Color("#bfa776")
const OLIVE := Color("#78834e")
const ROCK := Color("#91836a")
const WOOD := Color("#654c35")
const BLUE := Color("#447585")
const RED := Color("#a05039")
const LINEN := Color("#d2b88a")
const HALF_X := 29.0
const HALF_Z := 26.0
var _terrain: Node3D
var _camps: Node3D
var _nature: Node3D

func _ready() -> void:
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
	sky_material.sky_top_color = Color("#678fa4")
	sky_material.sky_horizon_color = Color("#e8d8b8")
	sky_material.ground_bottom_color = Color("#817e67")
	sky_material.ground_horizon_color = Color("#c2b08b")
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#fff5e0")
	environment.ambient_light_energy = 0.32
	var world := WorldEnvironment.new()
	world.name = "ValleyEnvironment"
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.name = "ValleySun"
	sun.rotation_degrees = Vector3(-49, -32, 0)
	sun.light_color = Color("#fff0d6")
	sun.light_energy = 0.73
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 42.0
	add_child(sun)

func _ground_and_brook() -> void:
	Geometry.box(_terrain, Vector3(0, -0.5, 0), Vector3(58, 1, 52), SAND)
	_collision(_terrain, "Ground", Vector3(0, -0.5, 0), Vector3(58, 1, 52))
	for side in [-1, 1]:
		_collision(_terrain, "EdgeX%d" % (side + 1), Vector3(side * HALF_X, 2, 0), Vector3(1, 4, 53))
		_collision(_terrain, "EdgeZ%d" % (side + 1), Vector3(0, 2, side * HALF_Z), Vector3(59, 4, 1))
	# Flat, shallow stylized wadi. The brook is non-solid and can be crossed.
	# Long overlapping strips follow the curve, with the five collectible sites on it.
	for j in range(13):
		var x := -27.0 + j * 4.5
		var z := -2.0 + 0.4 * sin(x * 0.14)
		var bank := Geometry.box(_terrain, Vector3(x, 0.012, z), Vector3(4.6, 0.024, 3.9), Color("#a79a79"))
		bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var water := Geometry.box(_terrain, Vector3(x, 0.046, z), Vector3(4.58, 0.027, 2.45), Color("#648f96"))
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ripple := Geometry.box(_terrain, Vector3(x + 0.9, 0.064, z - 0.4), Vector3(1.4, 0.006, 0.06), Color("#b2cbbe"))
		ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Pale paths in the two camps and worn tracks toward the brook.
	for sign_z in [-1, 1]:
		Geometry.box(_terrain, Vector3(0, 0.008, sign_z * 14.0), Vector3(5, 0.016, 19.5), Color("#d4bb89")).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _hills() -> void:
	# Two opposing slopes evoke the valley without blocking its central arena.
	for side in [-1, 1]:
		for i in range(6):
			var z := -28.0 + i * 11.0
			var x: float = side * (28.2 + 1.4 * float(i % 2))
			var height := 4.2 + float((i * 3 + side + 1) % 4)
			var hill := Geometry.sph(_nature, Vector3(x, 1.0, z), Vector3(10.0, height, 13.0), OLIVE if i % 2 == 0 else Color("#928d59"))
			hill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var slope := Geometry.sph(_nature, Vector3(side * 26.0, -0.4, z - 1.4), Vector3(6.7, 2.7, 8.0), Color("#a39b68"))
			slope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Distant silhouette, outside the playable boundary.
	for i in range(5):
		Geometry.sph(_nature, Vector3(-26.0 + i * 13, 1.5, -31), Vector3(14, 6 + (i % 3), 9), Color("#a19d73")).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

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
			Geometry.cylinder(camp, Vector3(x + side, 0.40, z - north_sign * 3.5), 0.25, 0.31, 0.8, Color("#ad754b"), 7)
		var flag := Vector3(side * 12.0, 0, z)
		_banner(camp, flag, accent)
	var label := Label3D.new()
	label.text = camp_name
	label.position = Vector3(0, 3.25, z + north_sign * 5.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 42
	label.outline_size = 8
	label.modulate = Color("#f4e3b6")
	camp.add_child(label)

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
	Geometry.box(structure, Vector3(0, 0.65, -2.0), Vector3(0.95, 1.3, 0.035), Color("#493c2d"))
	Geometry.box(structure, Vector3(0, 0.67, 2.0), Vector3(0.95, 1.3, 0.035), Color("#493c2d"))
	Geometry.cylinder(structure, Vector3(0, 1.23, -2.02), 0.05, 0.07, 2.4, WOOD, 6)
	_collision(structure, "TentCollision", Vector3(0, 1.0, 0), Vector3(3.2, 2, 3.9))

func _banner(parent: Node3D, pos: Vector3, accent: Color) -> void:
	Geometry.cylinder(parent, pos + Vector3(0, 1.65, 0), 0.07, 0.10, 3.3, WOOD, 7)
	Geometry.box(parent, pos + Vector3(0.48, 2.65, 0), Vector3(0.96, 0.88, 0.065), accent)
	Geometry.box(parent, pos + Vector3(0.48, 2.35, 0), Vector3(0.96, 0.09, 0.075), LINEN)
	Geometry.sph(parent, pos + Vector3(0, 3.4, 0), Vector3.ONE * 0.18, LINEN)

func _landscape() -> void:
	# Tree spacing and rocks leave x=[-10,10] wholly available for the quest.
	for side in [-1, 1]:
		for i in range(4):
			var z := -11.0 + i * 7.0
			var x: float = side * (20.2 + (i % 2) * 2)
			_tree(Vector3(x, 0, z))
		for i in range(9):
			var x: float = side * (11.8 + (i % 3) * 2.3)
			var z := -4.8 + (i % 4) * 2.0
			var rock := Geometry.sph(_nature, Vector3(x, 0.15, z), Vector3(0.9 + (i % 2) * 0.6, 0.6, 0.85), ROCK)
			rock.rotation.y = i * 0.8
			rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in range(15):
			var x: float = side * (11.2 + ((i * 11) % 13))
			var z := -23.0 + float((i * 7) % 46)
			Geometry.sph(_nature, Vector3(x, 0.10, z), Vector3(0.57, 0.22, 0.62), OLIVE).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _tree(pos: Vector3) -> void:
	var tree := Node3D.new()
	tree.position = pos
	_nature.add_child(tree)
	Geometry.cylinder(tree, Vector3(0, 0.95, 0), 0.16, 0.28, 1.9, WOOD, 7)
	Geometry.sph(tree, Vector3(0, 2.45, 0), Vector3(2.05, 1.42, 1.85), OLIVE)
	Geometry.sph(tree, Vector3(-0.9, 2.05, 0.25), Vector3(1.75, 1.2, 1.55), Color("#8d985c"))
	Geometry.sph(tree, Vector3(0.9, 2.17, -0.2), Vector3(1.85, 1.2, 1.55), Color("#697847"))
	_collision(tree, "Trunk", Vector3(0, 0.95, 0), Vector3(0.55, 1.9, 0.55))
