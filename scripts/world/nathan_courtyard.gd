extends Node3D
## An imagined royal courtyard for listening; not a reconstruction.
const G := preload("res://scripts/world/geometry.gd")
const SAGE := Color("#829889")
const STONE := Color("#bac1b8")
const SAND := Color("#b4b1a3")
const PATH := Color("#d7d4cb")
const WOOD := Color("#776b61")
const FABRIC := Color("#8ba8af")

func _ready() -> void:
	var sky := Sky.new()
	var atmosphere := ProceduralSkyMaterial.new()
	atmosphere.sky_top_color = Color("#99bac8")
	atmosphere.sky_horizon_color = Color("#e0e6e2")
	atmosphere.ground_bottom_color = Color("#818c85")
	atmosphere.ground_horizon_color = Color("#c0c6b8")
	sky.sky_material = atmosphere
	var env := Environment.new()
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e9ecea")
	env.ambient_light_energy = 0.62
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-47,-39,0)
	sun.light_energy = 0.65
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 43
	add_child(sun)
	G.box(self,Vector3(0,-0.5,0),Vector3(40,1,44),SAND,true)
	for x in [-20.0,20.0]:
		G.box(self,Vector3(x,0.65,0),Vector3(1,1.3,44),STONE,true)
	for z in [-22.0,22.0]:
		G.box(self,Vector3(0,0.65,z),Vector3(40,1.3,1),STONE,true)
	# Courtyard path leads through three open, freestanding story panels.
	G.box(self,Vector3(0,0.012,0),Vector3(5,0.024,39),PATH)
	G.box(self,Vector3(0,0.015,0),Vector3(27,0.03,4.0),PATH)
	G.box(self,Vector3(0,0.015,-12),Vector3(16,0.03,5),PATH)
	G.box(self,Vector3(0,0.018,9),Vector3(4.0,0.036,3.8),FABRIC)
	# Columns line the sides without enclosing the camera or blocking travel.
	for side in [-1,1]:
		var x := 15.5*float(side)
		for z in [-15.0,-5.0,5.0,15.0]:
			G.box(self,Vector3(x,0.13,z),Vector3(1.7,0.26,1.7),STONE,true)
			G.cylinder(self,Vector3(x,1.7,z),0.44,0.50,3.0,PATH,10)
			G.box(self,Vector3(x,3.28,z),Vector3(1.25,0.25,1.25),STONE)
			G.box(self,Vector3(x,3.63,z),Vector3(1.5,0.42,1.5),WOOD)
		for z in [-10.0,10.0]:
			_tree(Vector3(float(side)*12.7,0,z))
		# Broad seating ledges along the perimeter.
		G.box(self,Vector3(float(side)*17.3,0.48,0),Vector3(1.5,0.96,9),STONE,true)
	for x in [-11.0,11.0]:
		G.box(self,Vector3(x,1.65,-19.5),Vector3(12,3.3,1.2),STONE,true)
	G.box(self,Vector3(0,3.5,-19.5),Vector3(12,0.6,1.2),STONE)
	for x in [-5.5,5.5]:
		G.box(self,Vector3(x,2,-19.5),Vector3(1,4,1.4),PATH,true)
	# Raised garden strips frame the reading stations.
	for x in [-8.0,8.0]:
		G.box(self,Vector3(x,0.20,-7.2),Vector3(4.2,0.4,2.1),SAGE,true)
		for i in range(5):
			G.sph(self,Vector3(x-1.6+i*0.8,0.63,-7.2),Vector3(0.75,0.65,0.75),SAGE.lightened(0.12))
		for z in [-16.0,16.0]:
			G.cylinder(self,Vector3(x,0.40,z),0.33,0.44,0.8,Color("#9a8072"),9)
			G.sph(self,Vector3(x,1.00,z),Vector3(0.88,0.8,0.88),SAGE)
	preload("res://scripts/world/court_craft_detail.gd").install(self, "nathan")

func _tree(at: Vector3) -> void:
	G.cylinder(self,at+Vector3(0,0.87,0),0.18,0.29,1.74,WOOD,8)
	G.sph(self,at+Vector3(0,2.0,0),Vector3(2.8,1.8,2.4),SAGE)
	G.sph(self,at+Vector3(-0.74,1.7,0.3),Vector3(1.7,1.5,1.4),SAGE.darkened(0.1))
