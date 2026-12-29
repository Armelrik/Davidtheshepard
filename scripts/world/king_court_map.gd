extends Node3D
## An imagined civic courtyard, not a reconstruction of ancient Hebron.
const G := preload("res://scripts/world/geometry.gd")
const STONE := Color("#acaea2")
const PLASTER := Color("#d1cfbf")
const FLOOR := Color("#b2b4a1")
const PATH := Color("#cbd0bd")
const GREEN := Color("#8caa86")
const BLUE := Color("#789ba3")
const WOOD := Color("#746959")

func _ready() -> void:
	var sky := Sky.new()
	var atmosphere := ProceduralSkyMaterial.new()
	atmosphere.sky_top_color = Color("#96bed0")
	atmosphere.sky_horizon_color = Color("#e0e9e3")
	atmosphere.ground_bottom_color = Color("#909c91")
	atmosphere.ground_horizon_color = Color("#c0c6b7")
	sky.sky_material = atmosphere
	var env := Environment.new()
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e5eeeb")
	env.ambient_light_energy = 0.60
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52,-36,0)
	sun.light_energy = 0.68
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55.0
	add_child(sun)
	G.box(self,Vector3(0,-0.5,0),Vector3(48,1,48),FLOOR,true)
	for x in [-24.0,24.0]:
		G.box(self,Vector3(x,0.65,0),Vector3(1,1.3,48),STONE,true)
	for z in [-24.0,24.0]:
		G.box(self,Vector3(0,0.65,z),Vector3(48,1.3,1),STONE,true)
	# Civic square and clear crossroads; no obstacle between the four stations.
	G.box(self,Vector3(0,0.015,0),Vector3(6,0.03,42),PATH)
	G.box(self,Vector3(0,0.016,0),Vector3(30,0.03,5),PATH)
	G.box(self,Vector3(0,0.021,-6),Vector3(26,0.035,5.4),PATH)
	for x in [-10.0,10.0]:
		G.box(self,Vector3(x,0.04,-6),Vector3(6.6,0.04,5.2),GREEN if x < 0 else BLUE)
		G.box(self,Vector3(x,0.04,3),Vector3(3.2,0.04,3.2),PATH)
	G.box(self,Vector3(0,0.026,-10),Vector3(7.5,0.04,3.5),Color("#c1c5b5"))
	# Colonnade and understated open-sided canopy frame the north depot.
	for x in [-8.0,-4.0,0.0,4.0,8.0]:
		_column(Vector3(x,0,-15.0))
	G.box(self,Vector3(0,3.12,-15),Vector3(17.2,0.4,1.2),PLASTER)
	for i in range(13):
		G.box(self,Vector3(-8.1+i*1.35,3.42,-15),Vector3(1.05,0.25,1.2),STONE)
	# Low buildings around the square leave the centre visible to the camera.
	for side in [-1,1]:
		var x: float = 19.0*side
		for z in [-14.0,5.5,15.0]:
			_house(Vector3(x,0,z),side)
		for z in [-19.0,0.0,10.4,20.0]:
			_olive(Vector3(15.6*side,0,z))
		for z in [-8.8,-3.2,8.0]:
			G.cylinder(self,Vector3(side*13.0,0.39,z),0.38,0.52,0.78,Color("#a07c69"))
			G.cylinder(self,Vector3(side*13.0,0.80,z),0.42,0.42,0.10,STONE)
	# Meeting circle, not a throne: the task is to listen and serve.
	G.cylinder(self,Vector3(0,0.022,12),2.6,2.6,0.045,GREEN,16)
	for x in [-3.6,3.6]:
		G.box(self,Vector3(x,0.49,12),Vector3(1.5,0.22,0.7),WOOD,true)
		G.box(self,Vector3(x,0.22,12),Vector3(1.2,0.44,0.5),STONE)
	# Landscape rises outside the bounded playable courtyard.
	for i in range(8):
		var x := -34.0+i*10.0
		G.sph(self,Vector3(x,-1.7,-29.0),Vector3(15.0,5.8+float(i%3),11.0),GREEN.darkened(0.13))
	for side in [-1,1]:
		for i in range(4):
			G.sph(self,Vector3(29.0*side,-1.5,-18.0+i*12),Vector3(10,6,14),GREEN)
	preload("res://scripts/world/court_craft_detail.gd").install(self, "king")

func _column(pos: Vector3) -> void:
	G.box(self,pos+Vector3(0,0.18,0),Vector3(0.88,0.36,0.88),STONE,true)
	G.cylinder(self,pos+Vector3(0,1.45,0),0.27,0.34,2.5,PLASTER,10)
	G.box(self,pos+Vector3(0,2.78,0),Vector3(0.78,0.25,0.78),STONE)

func _house(pos: Vector3, side: int) -> void:
	G.box(self,pos+Vector3(0,1.45,0),Vector3(5.5,2.9,6.1),PLASTER,true)
	G.box(self,pos+Vector3(0,3.0,0),Vector3(5.85,0.22,6.45),STONE)
	G.box(self,pos+Vector3(-2.78*side,0.95,0),Vector3(0.06,1.9,1.03),WOOD)
	for z in [-1.9,1.9]:
		G.box(self,pos+Vector3(-2.79*side,1.88,z),Vector3(0.08,0.7,0.66),_window_color())
	G.box(self,pos+Vector3(-3.3*side,2.23,0),Vector3(1.1,0.13,3.0),BLUE)

func _window_color() -> Color:
	return Color("#556c70")

func _olive(pos: Vector3) -> void:
	G.cylinder(self,pos+Vector3(0,0.83,0),0.15,0.24,1.66,WOOD)
	G.sph(self,pos+Vector3(0,2.1,0),Vector3(2.7,1.8,2.3),GREEN)
	G.sph(self,pos+Vector3(0.8,1.8,0.3),Vector3(1.5,1.25,1.7),GREEN.darkened(0.12))
