extends Node3D
## Original imagined preparation yard. No completed temple or historical plan is depicted.
const G := preload("res://scripts/world/geometry.gd")
const STONE := Color("#b0b8b2")
const PLASTER := Color("#d0cfc0")
const FLOOR := Color("#acb0a1")
const PATH := Color("#d1cfc1")
const GREEN := Color("#8ba48b")
const BLUE := Color("#7697a0")
const WOOD := Color("#827361")

func _ready() -> void:
	var sky := Sky.new()
	var atmosphere := ProceduralSkyMaterial.new()
	atmosphere.sky_top_color = Color("#a1c2d0")
	atmosphere.sky_horizon_color = Color("#e8ebe3")
	atmosphere.ground_bottom_color = Color("#91a097")
	atmosphere.ground_horizon_color = Color("#cbd0c2")
	sky.sky_material = atmosphere
	var env := Environment.new()
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e6eeed")
	env.ambient_light_energy = 0.65
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46,-35,0)
	sun.light_energy = 0.66
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55.0
	add_child(sun)
	G.box(self,Vector3(0,-0.5,0),Vector3(48,1,44),FLOOR,true)
	for x in [-24.0,24.0]:
		G.box(self,Vector3(x,0.65,0),Vector3(1,1.3,44),STONE,true)
	for z in [-22.0,22.0]:
		G.box(self,Vector3(0,0.65,z),Vector3(48,1.3,1),STONE,true)
	# Courtyard paths remain wide and unobstructed.
	G.box(self,Vector3(0,0.018,0),Vector3(5,0.035,41),PATH)
	G.box(self,Vector3(0,0.020,3),Vector3(34,0.035,4),PATH)
	G.box(self,Vector3(0,0.021,-3),Vector3(14,0.038,5.6),Color("#c5cabb"))
	G.box(self,Vector3(0,0.020,-12),Vector3(14,0.035,4),PATH)
	G.cylinder(self,Vector3(0,0.026,9),2.65,2.65,0.04,BLUE.lightened(0.10),18)
	# The table holds a deliberately symbolic diagram, not a reconstruction.
	G.box(self,Vector3(0,0.76,-4.05),Vector3(3.2,0.20,1.65),WOOD,true)
	for x in [-1.25,1.25]:
		G.box(self,Vector3(x,0.34,-4.05),Vector3(0.24,0.68,1.4),WOOD)
	G.box(self,Vector3(0,0.88,-4.25),Vector3(2.25,0.04,1.08),Color("#dfd5b9"))
	for x in [-0.7,0.7]:
		G.box(self,Vector3(x,0.906,-4.25),Vector3(0.035,0.012,0.82),BLUE)
	for z in [-4.62,-3.88]:
		G.box(self,Vector3(0,0.906,z),Vector3(1.43,0.012,0.035),BLUE)
	G.box(self,Vector3(0,0.907,-4.25),Vector3(0.032,0.014,0.74),BLUE)
	# Low open depot bench with three places for samples, directly visible.
	G.box(self,Vector3(0,0.2,-1.7),Vector3(4.5,0.4,1.2),STONE)
	for x in [-1.45,0.0,1.45]:
		G.box(self,Vector3(x,0.41,-1.7),Vector3(1.19,0.045,1.06),WOOD)
	# Workshop shelters at each side; open façades and timber lintels.
	for side in [-1,1]:
		var x: float = side*17.0
		for z in [-9.0,8.5]:
			_shelter(Vector3(x,0,z),side)
		for z in [-17.2,-1.5,16.0]:
			_olive(Vector3(side*20,0,z))
		for z in [-14.0,12.5]:
			G.cylinder(self,Vector3(side*13.9,0.45,z),0.47,0.57,0.9,Color("#b2947e"))
	# Shaded arcades in the north frame the material preparation yard.
	for x in [-9.0,-6.0,-3.0,0.0,3.0,6.0,9.0]:
		G.box(self,Vector3(x,0.19,-18.3),Vector3(0.75,0.38,0.75),STONE,true)
		G.cylinder(self,Vector3(x,1.43,-18.3),0.25,0.34,2.45,PLASTER,10)
		G.box(self,Vector3(x,2.77,-18.3),Vector3(0.75,0.24,0.75),STONE)
	G.box(self,Vector3(0,3.0,-18.3),Vector3(19.2,0.35,1.1),PLASTER)
	for i in range(8):
		var x: float = -36.0 + i*10.0
		G.sph(self,Vector3(x,-1.9,-28),Vector3(16,6+float(i%3),13),GREEN.darkened(0.12))
	preload("res://scripts/world/court_craft_detail.gd").install(self, "solomon")

func _shelter(pos: Vector3, side: int) -> void:
	G.box(self,pos+Vector3(2.7*side,1.4,0),Vector3(0.6,2.8,5.8),PLASTER,true)
	for z in [-2.4,2.4]:
		G.box(self,pos+Vector3(-2.2*side,1.4,z),Vector3(0.38,2.8,0.38),WOOD,true)
	G.box(self,pos+Vector3(0,2.94,0),Vector3(5.8,0.28,6.0),STONE)
	for z in [-2.0,0,2.0]:
		G.box(self,pos+Vector3(1.5*side,0.42,z),Vector3(1.7,0.84,1.55),WOOD,true)

func _olive(pos: Vector3) -> void:
	G.cylinder(self,pos+Vector3(0,0.83,0),0.15,0.25,1.66,WOOD)
	G.sph(self,pos+Vector3(0,2.1,0),Vector3(2.8,1.8,2.35),GREEN)
	G.sph(self,pos+Vector3(0.62,1.75,0.4),Vector3(1.5,1.2,1.7),GREEN.darkened(0.12))
