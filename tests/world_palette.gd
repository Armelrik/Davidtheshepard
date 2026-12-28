extends SceneTree
## Guard against the strong yellow cast and excessive key energy returning.
const WORLD := preload("res://scenes/world/world_map.tscn")
const PALACE := preload("res://scenes/world/palace_map.tscn")
const ELAH := preload("res://scenes/world/elah_map.tscn")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("FAIL: " + description)

func assert_daylight(light: DirectionalLight3D, world: WorldEnvironment, name: String) -> void:
	var env := world.environment
	var sky := env.sky.sky_material as ProceduralSkyMaterial
	check(light.light_energy <= 0.50 and light.light_energy >= 0.30, name + " soft daytime key energy")
	check(absf(light.light_color.r - light.light_color.b) <= 0.04, name + " near-neutral sunlight")
	check(env.ambient_light_color.b >= env.ambient_light_color.r, name + " cool/neutral ambient")
	check(env.ambient_light_energy >= 0.35 and env.ambient_light_energy <= 0.52, name + " useful ambient brightness")
	check(sky.sky_top_color.b > sky.sky_top_color.r, name + " natural blue sky")
	check(sky.sky_horizon_color.b >= sky.sky_horizon_color.r, name + " neutral horizon")
	check(light.shadow_enabled, name + " keeps depth cues")

func run() -> void:
	var map := WORLD.instantiate()
	root.add_child(map)
	map.get_node("Lighting").set_phase(0.5)
	assert_daylight(map.get_node("Lighting/Sun"), map.get_node("Lighting/WorldEnvironment"), "Bethléem")
	map.free()
	var palace := PALACE.instantiate()
	root.add_child(palace)
	assert_daylight(palace.get_node("LateAfternoon"), palace.get_node("CourtEnvironment"), "Palais")
	palace.free()
	var elah := ELAH.instantiate()
	root.add_child(elah)
	assert_daylight(elah.get_node("ValleySun"), elah.get_node("ValleyEnvironment"), "Éla")
	elah.free()
	print("WORLD PALETTE RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
