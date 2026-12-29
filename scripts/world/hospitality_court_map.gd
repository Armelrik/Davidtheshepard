extends Node3D
## Flat, roofless creative adaptation of the royal court; not a reconstruction.
const G := preload("res://scripts/world/geometry.gd")
const SAGE := Color("#829b83")
const STONE := Color("#bbbaba")
const IVORY := Color("#d5d4cb")
const SAND := Color("#bdb9ac")
const WOOD := Color("#796354")
const INDIGO := Color("#657d8a")
const CLAY := Color("#b28172")
var obstruction: Node3D
var obstruction_body: StaticBody3D
var cleared := false
var meal: Node3D

func _ready() -> void:
	_lighting()
	G.box(self,Vector3(0,-0.5,0),Vector3(44,1,44),SAND,true)
	for side in [-1,1]:
		G.box(self,Vector3(side*21.5,0.65,0),Vector3(1,1.3,44),STONE,true)
		G.box(self,Vector3(0,0.65,side*21.5),Vector3(44,1.3,1),STONE,true)
	# Courtyard axes and a stone-paved dining terrace with no step.
	G.box(self,Vector3(0,0.012,7.5),Vector3(4,0.024,23),IVORY)
	G.box(self,Vector3(0,0.012,1),Vector3(28,0.024,3.8),IVORY)
	G.box(self,Vector3(0,0.012,-10),Vector3(14,0.024,11),STONE.lightened(0.11))
	for row in range(8):
		G.box(self,Vector3(0,0.029,-14.5+row*1.35),Vector3(13.9,0.012,0.04),STONE.darkened(0.12))
	# Roofless arch impression, low walls, textile panels and lamps.
	G.box(self,Vector3(0,1.05,-17),Vector3(15,2.1,0.65),STONE,true)
	for x in [-7.5,-2.5,2.5,7.5]:
		G.box(self,Vector3(x,1.5,-16.3),Vector3(0.65,3,0.65),STONE,true)
		G.box(self,Vector3(x,3.05,-16.3),Vector3(0.93,0.20,0.93),IVORY)
	for x in [-5.0,0.0,5.0]:
		G.box(self,Vector3(x,1.5,-16.60),Vector3(2.0,1.75,0.12),INDIGO)
		G.box(self,Vector3(x,1.5,-16.52),Vector3(0.12,1.54,0.04),IVORY)
	# Two planted gardens bracket the accessible open central route.
	for side in [-1,1]:
		for z in [-9.0,7.5,15.5]:
			_garden(Vector3(side*15.3,0,z))
		_storeroom(Vector3(side*10.0,0,-1.7),side)
	# Banquet furniture; table is static and has a collision.
	G.box(self,Vector3(0,0.84,-10.0),Vector3(4.0,0.16,1.6),WOOD,true)
	for x in [-1.6,1.6]:
		G.box(self,Vector3(x,0.40,-10.0),Vector3(0.26,0.8,1.22),WOOD)
	G.box(self,Vector3(0,0.939,-10.0),Vector3(3.75,0.04,1.38),INDIGO)
	for x in [-1.05,1.05]:
		G.cylinder(self,Vector3(x,1.0,-10.15),0.31,0.24,0.07,IVORY,12)
	# Approach corridor: crates visibly block the direct route initially.
	obstruction = Node3D.new()
	obstruction.name = "DeliveryCrates"
	obstruction.position = Vector3(0,0,-2)
	add_child(obstruction)
	for x in [-1.15,0.0,1.15]:
		G.box(obstruction,Vector3(x,0.36,0),Vector3(1.0,0.72,0.90),WOOD)
		for y in [0.18,0.58]:
			G.box(obstruction,Vector3(x,y,0.47),Vector3(1.0,0.08,0.045),IVORY)
	obstruction_body = StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.5,0.78,1.05)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	obstruction_body.add_child(collision)
	obstruction_body.position = Vector3(0,0.39,-2)
	add_child(obstruction_body)
	meal = Node3D.new()
	meal.position = Vector3(0,0.98,-10)
	add_child(meal)
	for x in [-1.1,-0.62,0.1]:
		G.sph(meal,Vector3(x,0.16,0),Vector3(0.5,0.28,0.44),Color("#d0ad76"))
	G.cylinder(meal,Vector3(0.95,0.25,0),0.23,0.31,0.48,CLAY,12)
	G.cylinder(meal,Vector3(0.95,0.52,0),0.12,0.16,0.16,CLAY,12)
	meal.hide()
	preload("res://scripts/world/court_craft_detail.gd").install(self, "hospitality")

func clear_path() -> void:
	if cleared:
		return
	cleared = true
	# Relocate both visible geometry and collider beside the storage alcove.
	obstruction.position = Vector3(6,0,-3.5)
	obstruction_body.set_deferred("position",Vector3(6,0.39,-3.5))

func set_meal() -> void:
	meal.show()

func _lighting() -> void:
	var sky := Sky.new()
	var atmosphere := ProceduralSkyMaterial.new()
	atmosphere.sky_top_color = Color("#99b9c9")
	atmosphere.sky_horizon_color = Color("#e0e5df")
	atmosphere.ground_bottom_color = Color("#818c85")
	atmosphere.ground_horizon_color = Color("#c0c6b8")
	sky.sky_material = atmosphere
	var env := Environment.new()
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#edf0ed")
	env.ambient_light_energy = 0.62
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50,-32,0)
	sun.light_energy = 0.55
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 42
	add_child(sun)

func _garden(pos: Vector3) -> void:
	G.box(self,pos+Vector3(0,0.13,0),Vector3(5,0.26,4),SAGE.darkened(0.16),true)
	G.cylinder(self,pos+Vector3(0,1.17,0),0.19,0.26,2,WOOD)
	G.sph(self,pos+Vector3(0,2.5,0),Vector3(3.7,2.2,3.0),SAGE)
	G.sph(self,pos+Vector3(1.1,2.15,0.3),Vector3(2.2,1.5,2.2),SAGE.darkened(0.09))
	for x in [-1.5,1.5]:
		G.sph(self,pos+Vector3(x,0.46,0.95),Vector3(0.9,0.6,0.85),SAGE.lightened(0.16))

func _storeroom(pos: Vector3,side: int) -> void:
	G.box(self,pos+Vector3(0,0.45,0),Vector3(4.3,0.9,1.1),STONE,true)
	G.box(self,pos+Vector3(0,0.97,0),Vector3(4.5,0.14,1.2),WOOD)
	for x in [-1.6,0.0,1.6]:
		G.cylinder(self,pos+Vector3(x,1.27,0.12),0.31,0.27,0.5,CLAY if side>0 else WOOD,10)
