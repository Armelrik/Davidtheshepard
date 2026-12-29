extends Node3D
## An open-roof, stylised refuge observed from above. No reconstruction of En-Gedi.
const G := preload("res://scripts/world/geometry.gd")
const SAND := Color("#a7a395")
const STONE := Color("#8d9189")
const SHADE := Color("#606f6b")
const SAGE := Color("#84977d")
const TRAIL := Color("#c6baa5")

func _ready() -> void:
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
	env.ambient_light_color = Color("#e7ece9")
	env.ambient_light_energy = 0.60
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -30, 0)
	sun.light_energy = 0.65
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 43
	add_child(sun)
	G.box(self, Vector3(0,-0.5,0), Vector3(48,1,48), SAND, true)
	for x in [-24.0,24.0]:
		G.box(self, Vector3(x,0.5,0), Vector3(1,1,48), STONE, true)
	for z in [-24.0,24.0]:
		G.box(self, Vector3(0,0.5,z), Vector3(48,1,1), STONE, true)
	# A broad path, from the shelter entrance to the open clearing.
	G.box(self, Vector3(0,0.015,7), Vector3(4.5,0.03,20), TRAIL)
	G.box(self, Vector3(8,0.015,3), Vector3(16,0.03,3.8), TRAIL)
	G.box(self, Vector3(12,0.015,-3), Vector3(3.8,0.03,11), TRAIL)
	G.box(self, Vector3(0,0.012,-8), Vector3(12,0.025,15), SHADE.lightened(0.39))
	# Cave sides are collision-backed; roof is deliberately cut away for third-person view.
	for side in [-1,1]:
		var x := float(side)*6.8
		for i in range(5):
			var z := 0.8 - float(i)*3.4
			var height := 3.2 + float((i+side+2)%3)*0.55
			_rock(Vector3(x, height*0.42, z), Vector3(3.2,height,4.0), i)
			G.box(self, Vector3(x,1.3,z), Vector3(2.5,2.6,3.4), SHADE, true).hide()
	for i in range(5):
		var x := -6.5 + float(i)*3.25
		_rock(Vector3(x,2,-15),Vector3(3.8,4.4,4.0),i+2)
		G.box(self,Vector3(x,1.4,-15),Vector3(3.25,2.8,3),SHADE,true).hide()
	# Beyond the playable path, large formations establish a distinct rocky setting.
	for side in [-1,1]:
		for i in range(6):
			var x := float(side)*(20.0 + float(i%2)*2)
			var z := -19.0 + float(i)*7.0
			_rock(Vector3(x,2.5,z),Vector3(7,6.8,8),i+4)
	for at in [Vector3(-12,0,13),Vector3(13,0,15),Vector3(17,0,-10),Vector3(-14,0,-6),Vector3(9,0,20)]:
		_olive(at)
	for i in range(20):
		var x := -18.0 + float(i%5)*8.5
		var z := 11.0 + float(floori(float(i)/5.0))*2.1
		if absf(x) < 3.0 or absf(x-12) < 2.5: continue
		_rock(Vector3(x,0.2,z),Vector3(1.0,0.6,0.9),i)
	# Retreat and place of conversation are represented by simple fabric mats.
	G.box(self,Vector3(0,0.035,-6),Vector3(2.9,0.05,2),SAGE)
	G.box(self,Vector3(12,0.035,-6),Vector3(4.5,0.05,3),Color("#c1c4ad"))
	_label("Refuge",Vector3(0,2.0,-2.5))
	_label("Clairière",Vector3(12,2.0,-9))

func _rock(pos: Vector3, extent: Vector3, index: int) -> void:
	var rock := G.sph(self,pos,extent,STONE.lerp(SHADE,float(index%4)*0.13))
	rock.rotation.y = float(index)*0.81

func _olive(pos: Vector3) -> void:
	G.cylinder(self,pos+Vector3(0,0.8,0),0.15,0.26,1.6,Color("#756b57"))
	G.sph(self,pos+Vector3(0,2.1,0),Vector3(3.2,2.0,2.5),SAGE)
	G.sph(self,pos+Vector3(0.8,1.8,0.3),Vector3(1.7,1.4,1.9),SAGE.darkened(0.12))

func _label(caption: String, at: Vector3) -> void:
	var label := Label3D.new()
	label.position = at
	label.text = caption
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 34
	label.outline_size = 8
	label.modulate = Color("#e8f1e4")
	add_child(label)
