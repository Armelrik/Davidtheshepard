extends Node3D
## Bounded, deterministic, visual-only low-poly craft details for the six maps.
## Shared primitive and material per family; all dimensions in map-local metres.
## Designs evoke a setting, not archaeologically verified architecture.

const PAVING := Color("#9e9688")
const STONE := Color("#b2a292")
const TIMBER := Color("#776554")
const LINEN := Color("#c1ab8b")
const CLAY := Color("#a77460")
const HILL := Color("#758875")
const REED := Color("#a89b77")

var _batches: Dictionary = {}

static func install(parent: Node3D, profile: String) -> void:
	var detail := Node3D.new()
	detail.set_script(load("res://scripts/world/court_craft_detail.gd"))
	detail.name = "CourtCraftDetails"
	parent.add_child(detail)
	detail._build(profile)

func _build(profile: String) -> void:
	match profile:
		"bethlehem": _bethlehem()
		"king": _king()
		"hospitality": _hospitality()
		"nathan": _nathan()
		"psalm": _psalm()
		"solomon": _solomon()
	for family: String in _batches:
		_finish(family)

func _piece(family: String, pos: Vector3, size: Vector3, yaw := 0.0) -> void:
	if not _batches.has(family):
		_batches[family] = []
	_batches[family].append(Transform3D(Basis(Vector3.UP, yaw).scaled_local(size), pos))

func _finish(family: String) -> void:
	var mesh: PrimitiveMesh
	var color: Color
	match family:
		"Paving":
			mesh = BoxMesh.new()
			color = PAVING
		"Masonry":
			mesh = BoxMesh.new()
			color = STONE
		"Timber":
			mesh = BoxMesh.new()
			color = TIMBER
		"Linen":
			mesh = BoxMesh.new()
			color = LINEN
		"Reed":
			mesh = BoxMesh.new()
			color = REED
		"Clay":
			var jar := CylinderMesh.new()
			jar.top_radius = 0.4
			jar.bottom_radius = 0.5
			jar.height = 1.0
			jar.radial_segments = 8
			mesh = jar
			color = CLAY
		"Hills":
			var hill := SphereMesh.new()
			hill.radial_segments = 8
			hill.rings = 4
			hill.radius = 0.5
			hill.height = 1.0
			mesh = hill
			color = HILL
		_: return
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	mesh.material = material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	var pieces: Array = _batches[family]
	multimesh.instance_count = pieces.size()
	for i in range(pieces.size()):
		multimesh.set_instance_transform(i, pieces[i])
	var batch := MultiMeshInstance3D.new()
	batch.name = family
	batch.multimesh = multimesh
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)

## Short hand-laid joints on an existing flat path; never intersect objectives.
func _path(center: Vector3, width: float, length: float, count: int, yaw := 0.0) -> void:
	var rotation := Basis(Vector3.UP, yaw)
	for i in range(count):
		var z := -length * 0.5 + length * (float(i) + 0.5) / count
		var seam := width * (0.77 if i % 3 == 0 else 0.91)
		_piece("Paving", center + rotation * Vector3(0,0,z), Vector3(seam,0.008,0.034), yaw)
	for i in [-1,1]:
		_piece("Paving", center + rotation * Vector3(i*width*0.46,0,0), Vector3(0.06,0.008,length), yaw)

## Shallow cut-stone accents in a wall plane, not a second wall.
func _wall(center: Vector3, span: float, yaw: float, count: int) -> void:
	var rotation := Basis(Vector3.UP, yaw)
	var unit := span / count
	for row in range(2):
		for i in range(count):
			var x := -span*0.5 + unit*(float(i)+0.5) + (0.12 if row == 1 else -0.12)
			var pos := center + rotation * Vector3(x,float(row)*0.45,0)
			_piece("Masonry",pos,Vector3(unit*0.81,0.31,0.075),yaw)
	_piece("Linen",center + Vector3.UP*0.73,Vector3(span,0.065,0.07),yaw)

func _border(span: float, depth: float, thickness := 1.0) -> void:
	for side in [-1,1]:
		_wall(Vector3(side*(span-thickness*0.5-0.025),0.29,0),depth*1.6,PI*0.5,12)
		_wall(Vector3(0,0.29,side*(depth-thickness*0.5-0.025)),span*1.6,0.0,12)

func _hills(span: float, depth: float) -> void:
	# Several overlapping distant silhouettes outside the playable boundary.
	for i in range(7):
		_piece("Hills",Vector3(-span-8+i*(span+8)/3.0,-0.65,-depth-12.0),
			Vector3(14.5,6.0+float((i*3)%4),15.0))
	for side in [-1,1]:
		for i in range(3):
			_piece("Hills",Vector3(side*(span+11.5),-0.9,-depth+5.0+i*16.0),
				Vector3(15.7,5.5+float(i),19.0))

func _woven(center: Vector3, width: float, depth: float) -> void:
	for side in [-1,1]:
		_piece("Linen",center+Vector3(side*width*0.44,0,0),Vector3(0.055,0.012,depth*0.93))
		_piece("Linen",center+Vector3(0,0,side*depth*0.44),Vector3(width*0.88,0.012,0.055))
		for i in range(5):
			var z := -depth*0.32 + i*depth*0.16
			_piece("Linen",center+Vector3(side*width*0.31,0,z),Vector3(0.12,0.012,0.12),PI/4)

func _bethlehem() -> void:
	# Roof craft remains wholly over the original house footprints; unlike street
	# props, these drying racks and clay jars never enter the walkable lanes.
	for specification in [Vector3(6,3.275,-7),Vector3(10,3.575,3.5),Vector3(3.8,3.175,11.6)]:
		var at: Vector3 = specification
		_piece("Reed",at+Vector3(-0.55,0.012,0.65),Vector3(1.7,0.05,1.05))
		for i in range(6):
			_piece("Linen",at+Vector3(-1.22+i*0.26,0.04,0.65),Vector3(0.035,0.012,1.02))
		for i in range(3):
			_piece("Clay",at+Vector3(1.0+i*0.37,0.24,0.25),Vector3(0.27,0.5,0.27))
		# Low stacked bundles on the same roof.
		for i in range(4):
			_piece("Timber",at+Vector3(-0.56+i*0.24,0.13,-0.6),Vector3(0.16,0.16,1.02))

func _king() -> void:
	_border(24,24)
	_path(Vector3(0,0.033,16.3),6.0,8.0,6)
	_path(Vector3(0,0.037,-1.5),6.0,7.0,5)
	_path(Vector3(0,0.047,-6.0),5.35,12.0,9,PI*0.5)
	for side in [-1,1]:
		for z in [-14.0,5.5,15.0]:
			# Brick accents, timber strips and shutter rails on existing façades.
			var x: float = side*16.22
			for offset in [-1.9,1.9]:
				_wall(Vector3(x-0.04*side,0.36,z+offset),1.9,PI*0.5,2)
				_piece("Timber",Vector3(x-0.08*side,1.87,z+offset),Vector3(0.04,0.08,0.68))
		_woven(Vector3(side*10,0.067,-6),6.5,5.05)

func _hospitality() -> void:
	_border(21.5,21.5)
	_path(Vector3(0,0.032,12.0),4.0,11.0,8)
	_path(Vector3(0,0.032,3.4),4.0,4.2,3)
	# Detail the north side wall without filling the open route or guest access.
	_wall(Vector3(0,0.22,-16.63),14.7,0,10)
	for side in [-1,1]:
		for z in [-9.0,7.5,15.5]:
			_piece("Masonry",Vector3(side*15.3,0.233,z+1.91),Vector3(4.8,0.07,0.13))
			_piece("Masonry",Vector3(side*15.3,0.233,z-1.91),Vector3(4.8,0.07,0.13))
	# Fine woven borders, not additional meal items; the quest owns the food.
	_woven(Vector3(0,0.966,-10),3.7,1.35)
	_hills(22,22)

func _nathan() -> void:
	_border(20.0,22.0)
	_path(Vector3(0,0.032,15.2),5.0,7.5,6)
	_path(Vector3(0,0.032,3.0),5.0,5.0,4)
	_woven(Vector3(0,0.044,9),3.98,3.78)
	for side in [-1,1]:
		_wall(Vector3(side*11,0.45,-18.87),11.5,0,8)
		_piece("Timber",Vector3(side*15.5,3.96,0),Vector3(0.24,0.27,31.0))
		for z in [-15.0,-5.0,5.0,15.0]:
			_piece("Masonry",Vector3(side*15.5,0.28,z),Vector3(1.72,0.07,1.72))
	_hills(20,22)

func _psalm() -> void:
	_border(18.6,19.6,0.8)
	_path(Vector3(0,0.046,11.4),3.95,6.2,5)
	_path(Vector3(0,0.046,-5.5),3.95,5.3,4)
	# Rectangular stone joints in the basin's existing rim and framing pavilion.
	for x in [-3.6,-2.4,-1.2,0.0,1.2,2.4,3.6]:
		for side in [-1,1]:
			_piece("Paving",Vector3(x,0.694,-14+side*2.35),Vector3(0.045,0.008,0.23))
	for side in [-1,1]:
		_piece("Timber",Vector3(0,2.8,-17.5+side*0.25),Vector3(10.6,0.09,0.10))
		for i in range(8):
			_piece("Reed",Vector3(-3.85+i*1.1,2.85,-17.5+side*0.23),Vector3(0.13,0.11,0.65))
	_hills(19,20)

func _solomon() -> void:
	_border(24.0,22.0)
	_path(Vector3(0,0.037,15.2),5.0,7.5,6)
	_path(Vector3(0,0.043,3.2),4.0,8.0,6,PI*0.5)
	for side in [-1,1]:
		for z in [-9.0,8.5]:
			# Cedar-colored rafters above roofs and slats atop the established crate
			# piles. No new props or symbols are placed on the material quest route.
			for i in range(7):
				_piece("Timber",Vector3(side*17,3.105,z-2.7+i*0.9),Vector3(5.55,0.16,0.14))
			for offset in [-2.0,0.0,2.0]:
				for i in range(3):
					_piece("Linen",Vector3(side*18.5,0.858,z+offset-0.5+i*0.5),Vector3(1.58,0.036,0.075))
