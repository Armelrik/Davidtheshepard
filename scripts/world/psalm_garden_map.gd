extends Node3D
## An imagined garden for quiet reflection. No claim of historical location.
const G := preload("res://scripts/world/geometry.gd")
const SAGE := Color("#829b83")
const STONE := Color("#c4c6bf")
const IVORY := Color("#dedbcf")
const EARTH := Color("#a49c87")
const WOOD := Color("#806e59")
const TEAL := Color("#7d9fa1")
const LEAF := Color("#8da88b")
const SOIL := Color("#907b65")

var watered := false
var basin_surface: MeshInstance3D
var moist_soil: MeshInstance3D

func _ready() -> void:
	_lighting()
	G.box(self,Vector3(0,-0.5,0),Vector3(38,1,40),SAGE,true)
	for side in [-1,1]:
		G.box(self,Vector3(side*18.6,0.65,0),Vector3(0.8,1.3,40),STONE,true)
		G.box(self,Vector3(0,0.65,side*19.6),Vector3(38,1.3,0.8),STONE,true)
	# Connected level paths; stations and care activity remain step-free.
	G.box(self,Vector3(0,0.019,2),Vector3(4.0,0.038,32),IVORY)
	G.box(self,Vector3(0,0.016,6),Vector3(24,0.032,4.0),IVORY)
	G.box(self,Vector3(0,0.016,-9),Vector3(22,0.032,4.0),IVORY)
	# Northern pool and low, shaded resting pavilion.
	G.box(self,Vector3(0,0.22,-14),Vector3(8,0.44,4.5),STONE,true)
	for side in [-1,1]:
		G.box(self,Vector3(side*4,0.56,-14),Vector3(0.24,0.25,4.7),IVORY)
		G.box(self,Vector3(0,0.56,-14+side*2.35),Vector3(8.15,0.25,0.24),IVORY)
	G.box(self,Vector3(0,0.50,-14),Vector3(7.7,0.025,4.3),TEAL)
	for x in [-2.7,0.0,2.7]:
		G.box(self,Vector3(x,0.54,-14),Vector3(1.0,0.025,0.055),TEAL.lightened(0.26))
	for x in [-5.0,5.0]:
		G.box(self,Vector3(x,1.25,-17.5),Vector3(0.48,2.5,0.48),STONE,true)
	G.box(self,Vector3(0,2.55,-17.5),Vector3(10.8,0.36,0.65),STONE)
	# Each halt offers an open approach and a neutral stand/bench behind the marker.
	_halt(Vector3(-8,0,6))
	_halt(Vector3(0,0,-2))
	_halt(Vector3(8,0,6))
	# Paths wind through olive trees; use collision at planted beds and trunks.
	for x in [-14.0,14.0]:
		for z in [-13.0,-5.0,3.0,12.0]:
			_tree(Vector3(x,0,z),1.0)
	for x in [-7.0,7.0]:
		for z in [13.5,0.0]:
			_flowerbed(Vector3(x,0,z))
	# Care station: a young olive and its dry watering basin, no magical growth.
	var planter := Vector3(7,0,-10.25)
	G.box(self,planter+Vector3(0,0.14,0),Vector3(2.4,0.28,1.7),EARTH,true)
	moist_soil = G.box(self,planter+Vector3(0,0.287,0),Vector3(2.2,0.024,1.48),SOIL)
	G.cylinder(self,planter+Vector3(0,0.8,0),0.065,0.11,1.04,WOOD)
	G.sph(self,planter+Vector3(0,1.58,0),Vector3(1.25,1.05,1.1),LEAF)
	G.sph(self,planter+Vector3(0.26,1.42,0.16),Vector3(0.95,0.78,0.85),LEAF.darkened(0.10))
	basin_surface = G.box(self,planter+Vector3(0,0.31,0.44),Vector3(1.75,0.02,0.42),TEAL.darkened(0.12))
	basin_surface.hide()
	# Water jar stands on a low stone apron.
	G.box(self,Vector3(-7,0.14,-10.25),Vector3(2.25,0.28,1.1),STONE,true)
	preload("res://scripts/world/court_craft_detail.gd").install(self, "psalm")

func water_tree() -> void:
	if watered: return
	watered = true
	(moist_soil.material_override as StandardMaterial3D).albedo_color = SOIL.darkened(0.2)
	basin_surface.show()

func _halt(pos: Vector3) -> void:
	G.box(self,pos+Vector3(0,0.026,0),Vector3(3.0,0.05,2.6),STONE)
	G.box(self,pos+Vector3(0,0.5,-1.15),Vector3(2.7,0.34,0.6),WOOD,true)
	for x in [-0.95,0.95]:
		G.box(self,pos+Vector3(x,0.17,-1.15),Vector3(0.26,0.34,0.5),STONE)
	G.box(self,pos+Vector3(0,0.56,-0.6),Vector3(0.42,1.12,0.42),STONE,true)
	G.box(self,pos+Vector3(0,1.15,-0.6),Vector3(0.85,0.14,0.58),IVORY)

func _tree(pos: Vector3, size: float) -> void:
	G.box(self,pos+Vector3(0,0.10,0),Vector3(3.1,0.2,3.1)*size,EARTH,true)
	G.cylinder(self,pos+Vector3(0,1.05,0)*size,0.21*size,0.28*size,1.9*size,WOOD)
	G.sph(self,pos+Vector3(0,2.45,0)*size,Vector3(3.65,2.08,3.3)*size,LEAF)
	G.sph(self,pos+Vector3(0.8,2.05,0.45)*size,Vector3(2.15,1.45,1.9)*size,LEAF.darkened(0.1))
	G.sph(self,pos+Vector3(-0.9,1.92,-0.3)*size,Vector3(2.0,1.2,1.7)*size,LEAF.lightened(0.07))

func _flowerbed(pos: Vector3) -> void:
	G.box(self,pos+Vector3(0,0.11,0),Vector3(3.1,0.22,2.4),EARTH,true)
	for x in [-1.0,0.0,1.0]:
		for z in [-0.65,0.65]:
			G.sph(self,pos+Vector3(x,0.36,z),Vector3(0.55,0.5,0.58),LEAF)
			G.sph(self,pos+Vector3(x,0.62,z),Vector3(0.21,0.16,0.22),Color("#ded0b3") if x == 0 else Color("#c9bdc6"))

func _lighting() -> void:
	var sky := Sky.new()
	var atmosphere := ProceduralSkyMaterial.new()
	atmosphere.sky_top_color = Color("#99bbc9")
	atmosphere.sky_horizon_color = Color("#e1e9e4")
	atmosphere.ground_bottom_color = Color("#778d7b")
	atmosphere.ground_horizon_color = Color("#b4c6b4")
	sky.sky_material = atmosphere
	var env := Environment.new()
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e7eeed")
	env.ambient_light_energy = 0.65
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50,-32,0)
	sun.light_energy = 0.62
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 42
	add_child(sun)
