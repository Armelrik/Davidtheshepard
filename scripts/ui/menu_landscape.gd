extends TextureRect
## Isolated, static 3D vignette for the menu. No gameplay scenes, physics,
## save access or input; only one low-resolution render per menu instance.
const Geometry := preload("res://scripts/world/geometry.gd")
const SheepArt := preload("res://scripts/animals/sheep_visual.gd")
const RENDER_SIZE := Vector2i(768, 432)
var stage: SubViewport
var camera: Camera3D
var scenery: Node3D

func _ready() -> void:
	name = "MenuLandscape"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	stage = SubViewport.new()
	stage.name = "ScenicViewport"
	stage.size = RENDER_SIZE
	stage.own_world_3d = true
	stage.gui_disable_input = true
	stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(stage)
	scenery = Node3D.new()
	stage.add_child(scenery)
	_build_landscape()
	texture = stage.get_texture()
	# Render a single frame, not a second animated world during menu interaction.
	stage.render_target_update_mode = SubViewport.UPDATE_ONCE

func _build_landscape() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#c8dce2")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#e8eff4")
	environment.ambient_light_energy = 0.52
	var world_env := WorldEnvironment.new()
	world_env.environment = environment
	scenery.add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -44, 0)
	sun.light_color = Color("#f9f8ef")
	sun.light_energy = 0.65
	sun.shadow_enabled = true
	scenery.add_child(sun)
	Geometry.box(scenery, Vector3(0,-0.25,0), Vector3(85,0.5,85), Color("#789082"))
	# Layered, deliberately stylized contours with cool atmospheric distance.
	for spec in [[Vector3(-19,-1,-25),Vector3(32,11,15),Color("#a4b7ae")], [Vector3(16,-1,-29),Vector3(31,13,16),Color("#95aca5")], [Vector3(-11,-1,-14),Vector3(22,5.5,13),Color("#91a78c")], [Vector3(14,-1,-16),Vector3(25,6.7,12),Color("#76917c")]]:
		Geometry.sph(scenery, spec[0], spec[1], spec[2])
	for spec in [[Vector3(-8,0,-0.5), 1.0], [Vector3(-12,0,-6), 0.8], [Vector3(4,0,-10), 0.7]]:
		_tree(spec[0], spec[1])
	for i in range(3):
		var sheep := SheepArt.new()
		scenery.add_child(sheep)
		sheep.build(i)
		sheep.position = [Vector3(-4.2,0,1.2), Vector3(-6.0,0,-2.0), Vector3(-1.6,0,-2.4)][i]
		sheep.rotation.y = [0.4,-0.5,1.1][i]
		sheep.update_pose(0.5, 0.0, false)
	for i in range(8):
		var x := -10.0 + float(i) * 1.5
		Geometry.sph(scenery,Vector3(x,0.12,3.8+sin(float(i))*0.6),Vector3(0.64,0.4,0.5),Color("#b5b6a8"))
	camera = Camera3D.new()
	scenery.add_child(camera)
	camera.position = Vector3(1.0,4.6,16.0)
	camera.look_at(Vector3(-0.2,1.4,-3.0))
	camera.fov = 58.0
	camera.current = true

func _tree(at: Vector3, factor: float) -> void:
	Geometry.cylinder(scenery,at+Vector3(0,1.25*factor,0),0.18*factor,0.30*factor,2.5*factor,Color("#82776b"),7)
	for spec in [[Vector3(0,2.5,0),Vector3(3.0,2.0,2.8),Color("#647e67")],[Vector3(-0.9,2.7,0.2),Vector3(2.5,1.7,2.3),Color("#839b7d")],[Vector3(0.9,2.9,-0.3),Vector3(2.6,1.8,2.3),Color("#769178")]]:
		Geometry.sph(scenery,at+spec[0]*factor,spec[1]*factor,spec[2])
