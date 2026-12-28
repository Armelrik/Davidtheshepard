extends Node3D
## Original stylized roofless court. Not an archaeological reconstruction.
## World coordinates contract: floor at y = 0, player/NPC targets remain clear.
## The reusable map makes no changes to quests, input or player state.

const Geometry := preload("res://scripts/world/geometry.gd")
const SAND := Color("#ada195")
const CUT_STONE := Color("#d0c8ba")
const DEEP_STONE := Color("#998878")
const WOOD := Color("#6d564b")
const BRONZE := Color("#a58b63")
const TERRACOTTA := Color("#a56b5c")
const INDIGO := Color("#425d70")
const RUG := Color("#965951")
const OLIVE := Color("#64816b")
const IVORY := Color("#d8cbb1")

const MAP_HALF_X := 19.0
const MAP_HALF_Z := 22.0
var _decor: Node3D
var _walls: Node3D
var _architecture: Node3D
var _garden: Node3D
var _detail: Node3D

func _ready() -> void:
	_decor = _section("FloorAndTextiles")
	_walls = _section("Boundaries")
	_architecture = _section("Hall")
	_garden = _section("Courtyard")
	_lighting()
	_floor()
	_boundaries()
	_hall()
	_courtyard()
	_detail = _section("CraftDetail")
	_carved_masonry()
	_column_trim()
	_woven_patterns()
	_courtyard_craft()

func _section(section_name: String) -> Node3D:
	var section := Node3D.new()
	section.name = section_name
	add_child(section)
	return section

## Single collision body for the flat floor and each solid landmark.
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

## Efficient, shared material mesh for repeated visual-only trim.
func _box_batch(parent: Node3D, batch_name: String, size: Vector3, positions: Array[Vector3], color: Color) -> void:
	if positions.is_empty():
		return
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	box_mesh.material = material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = box_mesh
	multimesh.instance_count = positions.size()
	for i in range(positions.size()):
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, positions[i]))
	var batch := MultiMeshInstance3D.new()
	batch.name = batch_name
	batch.multimesh = multimesh
	parent.add_child(batch)

func _lighting() -> void:
	var environment := Environment.new()
	var sky := Sky.new()
	var material := ProceduralSkyMaterial.new()
	material.sky_top_color = Color("#8fb0c2")
	material.sky_horizon_color = Color("#d9e3e3")
	material.ground_bottom_color = Color("#8b8e86")
	material.ground_horizon_color = Color("#bcc5c2")
	sky.sky_material = material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#e8eff3")
	environment.ambient_light_energy = 0.44
	var world := WorldEnvironment.new()
	world.name = "CourtEnvironment"
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.name = "LateAfternoon"
	sun.rotation_degrees = Vector3(-47, -38, 0)
	sun.light_color = Color("#f8f7f3")
	sun.light_energy = 0.46
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 42.0
	add_child(sun)

func _floor() -> void:
	Geometry.box(_decor, Vector3(0, -0.5, 0), Vector3(40, 1, 46), SAND)
	_collision(_decor, "Floor", Vector3(0, -0.5, 0), Vector3(40, 1, 46))
	# Broad flagstone tiles leave thin seams, and sit just above the floor.
	var light: Array[Vector3] = []
	var warm: Array[Vector3] = []
	var neutral: Array[Vector3] = []
	for row in range(13):
		for col in range(11):
			var p := Vector3((col - 5) * 3.4, 0.006, -19.2 + row * 3.2)
			match (row * 7 + col * 3 + row * col) % 3:
				0: light.append(p)
				1: warm.append(p)
				2: neutral.append(p)
	_box_batch(_decor, "FlagstonesLight", Vector3(3.34, 0.012, 3.14), light, Color("#c6bdb0"))
	_box_batch(_decor, "FlagstonesWarm", Vector3(3.34, 0.012, 3.14), warm, Color("#c1b4a6"))
	_box_batch(_decor, "FlagstonesNeutral", Vector3(3.34, 0.012, 3.14), neutral, Color("#bcb1a4"))
	# A long woven runner leads from the open court to the throne alcove.
	_rug(Vector3(0, 0.026, -7.0), Vector2(4.0, 12.0), RUG)
	_rug(Vector3(-10.7, 0.026, -11.0), Vector2(3.4, 5.2), INDIGO)
	_rug(Vector3(10.7, 0.026, -11.0), Vector2(3.4, 5.2), INDIGO)

func _rug(pos: Vector3, size: Vector2, color: Color) -> void:
	Geometry.box(_decor, pos, Vector3(size.x, 0.024, size.y), color)
	for sign_x in [-1, 1]:
		Geometry.box(_decor, pos + Vector3(sign_x * (size.x / 2.0 - 0.15), 0.017, 0), Vector3(0.13, 0.012, size.y), IVORY)
	for sign_z in [-1, 1]:
		Geometry.box(_decor, pos + Vector3(0, 0.017, sign_z * (size.y / 2.0 - 0.15)), Vector3(size.x, 0.012, 0.13), IVORY)
	var stitches: Array[Vector3] = []
	for i in range(9):
		var z := pos.z - size.y * 0.38 + i * size.y * 0.095
		for sign_x in [-1, 1]:
			stitches.append(Vector3(pos.x + sign_x * (size.x * 0.33), pos.y + 0.016, z))
	_box_batch(_decor, "WovenMotif", Vector3(0.20, 0.012, 0.19), stitches, color.lightened(0.22))

func _boundaries() -> void:
	# Low edge walls keep the 3/4 camera high enough to see the chamber.
	for side in [-1, 1]:
		var x := float(side) * MAP_HALF_X
		Geometry.box(_walls, Vector3(x, 1.1, 0), Vector3(0.8, 2.2, 44), SAND)
		Geometry.box(_walls, Vector3(x, 2.28, 0), Vector3(1.0, 0.16, 44), CUT_STONE)
		_collision(_walls, "Side%d" % (side + 1), Vector3(x, 1.1, 0), Vector3(0.8, 2.2, 44))
	Geometry.box(_walls, Vector3(0, 2.0, -MAP_HALF_Z), Vector3(38.8, 4.0, 0.85), SAND)
	Geometry.box(_walls, Vector3(0, 4.12, -MAP_HALF_Z), Vector3(39.1, 0.24, 1.1), CUT_STONE)
	_collision(_walls, "North", Vector3(0, 2.0, -MAP_HALF_Z), Vector3(38.8, 4.0, 0.85))
	# Gate is suggested visually but this map is self-contained.
	for s in [-1, 1]:
		Geometry.box(_walls, Vector3(s * 11.0, 0.85, MAP_HALF_Z), Vector3(16, 1.7, 0.8), SAND)
		Geometry.box(_walls, Vector3(s * 11.0, 1.80, MAP_HALF_Z), Vector3(16, 0.2, 1.0), CUT_STONE)
	_geometry_gate()
	_collision(_walls, "South", Vector3(0, 1.0, MAP_HALF_Z), Vector3(39, 2.0, 0.8))
	var courses: Array[Vector3] = []
	for i in range(25):
		var x := -18.0 + i * 1.5
		courses.append(Vector3(x, 3.30, -21.52))
		courses.append(Vector3(x + 0.15, 1.8, -21.52))
	_box_batch(_walls, "NorthFacingCutBlocks", Vector3(1.37, 0.42, 0.075), courses, CUT_STONE)

func _geometry_gate() -> void:
	for s in [-1, 1]:
		Geometry.box(_walls, Vector3(s * 3.15, 1.7, 21.76), Vector3(1.0, 3.4, 1.1), CUT_STONE)
		Geometry.box(_walls, Vector3(s * 3.15, 3.5, 21.76), Vector3(1.26, 0.20, 1.36), DEEP_STONE)
		Geometry.box(_walls, Vector3(s * 2.95, 1.0, 21.2), Vector3(0.17, 2, 0.2), WOOD)
	Geometry.box(_walls, Vector3(0, 1.05, 22.04), Vector3(5.2, 2.1, 0.25), WOOD)
	var boards: Array[Vector3] = []
	for i in range(10):
		boards.append(Vector3(-2.33 + i * 0.52, 1.08, 21.89))
	_box_batch(_walls, "GateBoards", Vector3(0.45, 1.95, 0.10), boards, Color("#826b5b"))

func _hall() -> void:
	# Colonnade defines the roofless audience hall. Every column is outside the
	# carpet corridor and the scripted routes between chapter targets.
	for side in [-1, 1]:
		for z in [-2.5, -8.5, -15.0]:
			_column(Vector3(float(side) * 6.8, 0, z))
	# The back alcove holds a throne but not a collision at Saul's talk target.
	# stepped base is beyond z=-12.8; the interaction point z=-10 stays at y=0.
	Geometry.box(_architecture, Vector3(0, 0.18, -15.8), Vector3(5.8, 0.36, 4.3), DEEP_STONE)
	_collision(_architecture, "Dais", Vector3(0, 0.18, -15.8), Vector3(5.8, 0.36, 4.3))
	Geometry.box(_architecture, Vector3(0, 0.43, -15.8), Vector3(5.5, 0.14, 4.0), CUT_STONE)
	Geometry.box(_architecture, Vector3(0, 0.72, -16.0), Vector3(2.6, 0.5, 2.0), WOOD)
	Geometry.box(_architecture, Vector3(0, 1.01, -15.9), Vector3(2.15, 0.16, 1.45), RUG)
	Geometry.box(_architecture, Vector3(0, 1.9, -16.84), Vector3(2.6, 2.1, 0.30), WOOD)
	Geometry.box(_architecture, Vector3(0, 2.15, -16.65), Vector3(1.9, 1.25, 0.10), INDIGO)
	Geometry.box(_architecture, Vector3(0, 3.0, -16.84), Vector3(2.84, 0.18, 0.38), BRONZE)
	for side in [-1, 1]:
		Geometry.box(_architecture, Vector3(float(side) * 1.18, 1.17, -15.9), Vector3(0.3, 0.85, 1.7), WOOD)
		Geometry.box(_architecture, Vector3(float(side) * 1.18, 1.65, -15.9), Vector3(0.52, 0.17, 1.8), BRONZE)
		_wall_hanging(float(side) * 5.5, -20.95, RUG if side < 0 else INDIGO)
		_bench(Vector3(float(side) * 12.3, 0, -15))
		_vase(Vector3(float(side) * 3.7, 0, -17.9), BRONZE)
	# Tall wall panels at the rear finish the room without any roof geometry.
	for x in [-9.2, 9.2]:
		Geometry.box(_architecture, Vector3(x, 2.04, -21.2), Vector3(1.4, 4.08, 0.68), CUT_STONE)
		Geometry.box(_architecture, Vector3(x, 4.22, -21.2), Vector3(1.62, 0.25, 0.88), DEEP_STONE)

func _column(pos: Vector3) -> void:
	Geometry.box(_architecture, pos + Vector3(0, 0.17, 0), Vector3(1.55, 0.34, 1.55), DEEP_STONE)
	Geometry.box(_architecture, pos + Vector3(0, 0.42, 0), Vector3(1.28, 0.18, 1.28), CUT_STONE)
	Geometry.cylinder(_architecture, pos + Vector3(0, 2.18, 0), 0.47, 0.62, 3.4, CUT_STONE, 10)
	Geometry.cylinder(_architecture, pos + Vector3(0, 3.91, 0), 0.64, 0.52, 0.22, BRONZE, 10)
	Geometry.box(_architecture, pos + Vector3(0, 4.12, 0), Vector3(1.34, 0.24, 1.34), DEEP_STONE)
	_collision(_architecture, "Column", pos + Vector3(0, 2, 0), Vector3(1.3, 4, 1.3))

func _wall_hanging(x: float, z: float, color: Color) -> void:
	Geometry.box(_architecture, Vector3(x, 2.3, z), Vector3(2.35, 2.8, 0.14), color)
	Geometry.box(_architecture, Vector3(x, 3.78, z), Vector3(2.7, 0.12, 0.23), BRONZE)
	for s in [-1, 1]:
		Geometry.box(_architecture, Vector3(x + s * 1.04, 2.28, z + 0.08), Vector3(0.14, 2.68, 0.05), IVORY)
	Geometry.box(_architecture, Vector3(x, 1.10, z + 0.08), Vector3(2.3, 0.14, 0.05), IVORY)
	var motif := Geometry.box(_architecture, Vector3(x, 2.42, z + 0.11), Vector3(0.8, 0.8, 0.065), BRONZE)
	motif.rotation.z = PI / 4.0

func _courtyard() -> void:
	for side in [-1, 1]:
		_olive_tree(Vector3(float(side) * 14.0, 0, 9.6))
		_olive_tree(Vector3(float(side) * 14.0, 0, 1.0))
		_vase(Vector3(float(side) * 9.9, 0, 13.0), TERRACOTTA)
		_vase(Vector3(float(side) * 9.4, 0, 13.8), INDIGO)
		_bench(Vector3(float(side) * 12.1, 0, 15.0))
	# Fountain sits west of the route, not at a scripted point.
	var fountain := Vector3(-11.0, 0, -2.0)
	Geometry.cylinder(_garden, fountain + Vector3(0, 0.14, 0), 2.05, 2.05, 0.28, DEEP_STONE, 8)
	Geometry.cylinder(_garden, fountain + Vector3(0, 0.48, 0), 1.90, 1.95, 0.56, CUT_STONE, 8)
	Geometry.cylinder(_garden, fountain + Vector3(0, 0.77, 0), 1.57, 1.57, 0.04, Color("#508b96"), 10)
	Geometry.cylinder(_garden, fountain + Vector3(0, 0.95, 0), 0.42, 0.52, 0.50, CUT_STONE, 8)
	Geometry.cylinder(_garden, fountain + Vector3(0, 1.26, 0), 0.6, 0.32, 0.18, DEEP_STONE, 8)
	_collision(_garden, "Fountain", fountain + Vector3(0, 0.5, 0), Vector3(3.8, 1.0, 3.8))
	# Open instrument corner: a low table to the east of the interaction point.
	Geometry.box(_garden, Vector3(9.2, 0.76, 2.0), Vector3(2.1, 0.16, 1.3), WOOD)
	for dx in [-0.8, 0.8]:
		for dz in [-0.48, 0.48]:
			Geometry.box(_garden, Vector3(9.2 + dx, 0.35, 2.0 + dz), Vector3(0.19, 0.7, 0.19), WOOD)
	_collision(_garden, "InstrumentTable", Vector3(9.2, 0.38, 2.0), Vector3(2.1, 0.76, 1.3))
	_rug(Vector3(6, 0.026, 2), Vector2(2.3, 2.3), INDIGO)

func _bench(pos: Vector3) -> void:
	Geometry.box(_garden, pos + Vector3(0, 0.62, 0), Vector3(2.9, 0.18, 0.8), CUT_STONE)
	for side in [-1, 1]:
		Geometry.box(_garden, pos + Vector3(side * 1.02, 0.27, 0), Vector3(0.45, 0.54, 0.7), DEEP_STONE)
	_collision(_garden, "Bench", pos + Vector3(0, 0.38, 0), Vector3(2.9, 0.76, 0.8))

func _olive_tree(pos: Vector3) -> void:
	Geometry.cylinder(_garden, pos + Vector3(0, 0.25, 0), 1.10, 0.92, 0.50, TERRACOTTA, 8)
	Geometry.cylinder(_garden, pos + Vector3(0, 0.49, 0), 0.91, 0.91, 0.04, Color("#765a40"), 8)
	Geometry.cylinder(_garden, pos + Vector3(0, 1.62, 0), 0.21, 0.33, 2.35, WOOD, 6)
	var crown := pos + Vector3(0, 3.2, 0)
	Geometry.sph(_garden, crown, Vector3(2.8, 1.75, 2.6), OLIVE)
	Geometry.sph(_garden, crown + Vector3(-0.88, 0.28, -0.35), Vector3(1.8, 1.4, 1.75), Color("#819583"))
	Geometry.sph(_garden, crown + Vector3(0.80, 0.36, 0.27), Vector3(1.75, 1.55, 1.65), Color("#556f61"))
	_collision(_garden, "OlivePlanter", pos + Vector3(0, 0.5, 0), Vector3(2.0, 1.0, 2.0))

func _vase(pos: Vector3, color: Color) -> void:
	Geometry.cylinder(_garden, pos + Vector3(0, 0.15, 0), 0.33, 0.23, 0.3, color, 8)
	Geometry.sph(_garden, pos + Vector3(0, 0.45, 0), Vector3(0.78, 0.76, 0.78), color)
	Geometry.cylinder(_garden, pos + Vector3(0, 0.83, 0), 0.25, 0.20, 0.2, color, 8)
	Geometry.cylinder(_garden, pos + Vector3(0, 0.95, 0), 0.29, 0.29, 0.08, IVORY, 8)
	Geometry.cylinder(_garden, pos + Vector3(0, 1, 0), 0.21, 0.21, 0.02, Color("#4b342a"), 8)

## All additional embellishments share meshes/materials in MultiMesh instances.
## They sit within the existing wall, column and furniture footprints, or are
## painted-like reliefs above flat surfaces. No gameplay or collision is added.
func _detail_batch(parent: Node3D, batch_name: String, mesh: Mesh, transforms: Array[Transform3D], color: Color) -> MultiMeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	mesh.surface_set_material(0, material)
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = mesh
	instances.instance_count = transforms.size()
	for i in range(transforms.size()):
		instances.set_instance_transform(i, transforms[i])
	var batch := MultiMeshInstance3D.new()
	batch.name = batch_name
	batch.multimesh = instances
	# Fine, surface-attached relief requires no extra shadow map submissions.
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(batch)
	return batch

func _detail_boxes(parent: Node3D, batch_name: String, size: Vector3, transforms: Array[Transform3D], color: Color) -> void:
	var shape := BoxMesh.new()
	shape.size = size
	_detail_batch(parent, batch_name, shape, transforms, color)

## Repeated staggered cut-stone courses on the long sides of the courtyard.
## Each block has a restrained relief depth, making the walls read as masonry.
func _carved_masonry() -> void:
	var stone_light: Array[Transform3D] = []
	var stone_dark: Array[Transform3D] = []
	var coping: Array[Transform3D] = []
	var carved: Array[Transform3D] = []
	for side in [-1, 1]:
		var inward_x := float(side) * 18.56
		var basis := Basis(Vector3.UP, PI * 0.5)
		for row in range(3):
			for i in range(27):
				var z := -20.0 + i * 1.50 + (0.32 if row % 2 == 1 else 0.0)
				var p := Vector3(inward_x, 0.36 + row * 0.54, z)
				var tile := Transform3D(basis, p)
				if (i + row * 2 + side) % 4 == 0:
					stone_dark.append(tile)
				else:
					stone_light.append(tile)
		for z in [-18.0, -9.0, 0.0, 9.0, 18.0]:
			coping.append(Transform3D(basis, Vector3(side * 18.49, 1.04, z)))
			carved.append(Transform3D(Basis(Vector3.RIGHT, PI / 4.0), Vector3(side * 18.42, 1.62, z)))
	# North wall remains particularly prominent in the gameplay camera; add
	# repeated inset-like diamonds near its top, above all wall textiles.
	for i in range(13):
		carved.append(Transform3D(Basis(Vector3.BACK, PI / 4.0) * Basis(Vector3.UP, PI / 2.0), Vector3(-17.4 + i * 2.9, 3.78, -21.46)))
	_detail_boxes(_detail, "MasonryLight", Vector3(1.40, 0.48, 0.075), stone_light, Color("#bfb6a8"))
	_detail_boxes(_detail, "MasonryShade", Vector3(1.40, 0.48, 0.075), stone_dark, Color("#b2a89c"))
	_detail_boxes(_detail, "WallPilasters", Vector3(0.27, 1.95, 0.18), coping, Color("#c8bfb2"))
	_detail_boxes(_detail, "CarvedDiamonds", Vector3(0.045, 0.24, 0.24), carved, Color("#998a7c"))

## Small banded stone collars reinforce the visual rhythm of the existing hall.
func _column_trim() -> void:
	var base: Array[Transform3D] = []
	var capital: Array[Transform3D] = []
	for side in [-1, 1]:
		for z in [-2.5, -8.5, -15.0]:
			base.append(Transform3D(Basis.IDENTITY, Vector3(float(side) * 6.8, 0.62, z)))
			capital.append(Transform3D(Basis.IDENTITY, Vector3(float(side) * 6.8, 3.67, z)))
	for index in range(2):
		var band := CylinderMesh.new()
		band.radial_segments = 10
		band.rings = 1
		band.top_radius = 0.65 if index == 0 else 0.52
		band.bottom_radius = band.top_radius
		band.height = 0.11
		_detail_batch(_detail, "ColumnBaseBands" if index == 0 else "ColumnCapitalBands", band, base if index == 0 else capital, Color("#a49a8d"))

## Stylized geometric weaving, not a reconstruction of any historical textile.
## Shallow motifs keep the existing carpet and y=0 terrain completely playable.
func _woven_patterns() -> void:
	var pale_thread: Array[Transform3D] = []
	var muted_thread: Array[Transform3D] = []
	for spec in [[Vector3(0, 0.046, -7.0), Vector2(4.0, 12.0), 5], [Vector3(-10.7, 0.046, -11.0), Vector2(3.4, 5.2), 3], [Vector3(10.7, 0.046, -11.0), Vector2(3.4, 5.2), 3], [Vector3(6, 0.046, 2.0), Vector2(2.3, 2.3), 1]]:
		var center: Vector3 = spec[0]
		var size: Vector2 = spec[1]
		var count: int = spec[2]
		for i in range(count):
			var z: float = center.z + (float(i) - (count - 1) * 0.5) * size.y / float(count + 1)
			pale_thread.append(Transform3D(Basis(Vector3.UP, PI / 4.0), Vector3(center.x, center.y, z)))
			for side in [-1, 1]:
				muted_thread.append(Transform3D(Basis(Vector3.UP, PI / 4.0), Vector3(center.x + float(side) * 0.64, center.y, z)))
	_detail_boxes(_detail, "IvoryWeave", Vector3(0.27, 0.007, 0.27), pale_thread, Color("#d8cbb1"))
	_detail_boxes(_detail, "SoftOchreWeave", Vector3(0.18, 0.007, 0.18), muted_thread, Color("#b0a090"))

## Refined pottery collars and fountain ripples stay inside existing silhouettes.
## The planter foliage is deliberately only visual and uses the existing colliders.
func _courtyard_craft() -> void:
	var pots: Array[Transform3D] = []
	var foliage_light: Array[Transform3D] = []
	var foliage_dark: Array[Transform3D] = []
	for side in [-1, 1]:
		for p in [Vector3(float(side) * 3.7, 0, -17.9), Vector3(float(side) * 9.9, 0, 13.0), Vector3(float(side) * 9.4, 0, 13.8)]:
			pots.append(Transform3D(Basis.IDENTITY, p + Vector3(0, 0.68, 0)))
		for z in [1.0, 9.6]:
			var tree := Vector3(float(side) * 14, 0, z)
			for i in range(6):
				var a := float(i) * TAU / 6.0 + 0.22 * float(side)
				var p := tree + Vector3(cos(a) * 0.60, 0.60 + 0.05 * float(i % 2), sin(a) * 0.60)
				var transform := Transform3D(Basis(Vector3.UP, -a), p)
				if i % 2 == 0:
					foliage_light.append(transform)
				else:
					foliage_dark.append(transform)
	var collar := CylinderMesh.new()
	collar.radial_segments = 8
	collar.rings = 1
	collar.top_radius = 0.34
	collar.bottom_radius = 0.35
	collar.height = 0.075
	_detail_batch(_detail, "PotteryCollars", collar, pots, Color("#b8aa91"))
	for index in range(2):
		var shrub := SphereMesh.new()
		shrub.radial_segments = 6
		shrub.rings = 3
		shrub.radius = 0.5
		shrub.height = 1.0
		var transforms: Array[Transform3D] = foliage_light if index == 0 else foliage_dark
		for i in range(transforms.size()):
			transforms[i].basis = transforms[i].basis.scaled(Vector3(0.47, 0.37, 0.37))
		_detail_batch(_detail, "PlanterGroundcoverLight" if index == 0 else "PlanterGroundcoverShade", shrub, transforms, Color("#809481") if index == 0 else Color("#5d7566"))
	# Subtle octagonal fountain rim, followed by two thin, flat water rings.
	var edge := TorusMesh.new()
	edge.inner_radius = 1.57
	edge.outer_radius = 1.91
	edge.rings = 8
	edge.ring_segments = 8
	var rim_transforms: Array[Transform3D] = [Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.28, 1.0)), Vector3(-11, 0.79, -2))]
	_detail_batch(_detail, "FountainRim", edge, rim_transforms, Color("#c3b9ab"))
	for index in range(2):
		var ripple := TorusMesh.new()
		ripple.rings = 16
		ripple.ring_segments = 6
		ripple.inner_radius = 0.80 + float(index) * 0.44
		ripple.outer_radius = ripple.inner_radius + 0.025
		var ripple_transform: Array[Transform3D] = [Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.20, 1.0)), Vector3(-11, 0.802, -2))]
		_detail_batch(_detail, "FountainRipple%d" % index, ripple, ripple_transform, Color("#94b7ba"))
