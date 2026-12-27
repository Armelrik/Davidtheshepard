extends SceneTree

const MAP := preload("res://scenes/world/world_map.tscn")
const CHAPTER := preload("res://scenes/world/chapter_one.tscn")
const Cycle := preload("res://scripts/world/day_cycle.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		push_error("FAIL: " + description)

func color_delta(a: Color, b: Color) -> float:
	return maxf(maxf(absf(a.r - b.r), absf(a.g - b.g)), absf(a.b - b.b))

func run() -> void:
	var world := MAP.instantiate() as Node3D
	root.add_child(world)
	var cycle := world.get_node("Lighting") as Cycle
	check(cycle != null and is_equal_approx(cycle.get_phase(), cycle.start_phase), "Authored map starts at deterministic morning")
	var light := world.get_node("Lighting/Sun") as DirectionalLight3D
	var world_env := world.get_node("Lighting/WorldEnvironment") as WorldEnvironment
	var env := world_env.environment
	var sky := env.sky.sky_material as ProceduralSkyMaterial

	cycle.set_phase(0.5)
	var noon_energy := light.light_energy
	var noon_sky := sky.sky_top_color
	var noon_ambient := env.ambient_light_energy
	cycle.set_phase(0.0)
	check(light.light_energy < noon_energy and env.ambient_light_energy < noon_ambient, "Night reduces key and ambient energy")
	check(light.light_energy + 0.00001 >= Cycle.MIN_KEY_ENERGY and env.ambient_light_energy + 0.00001 >= Cycle.MIN_AMBIENT_ENERGY, "Night maintains configured visibility floors")
	check(noon_sky.get_luminance() > sky.sky_top_color.get_luminance(), "Sky darkens without becoming black")
	check(env.ambient_light_color.b > 0.5 and light.light_color.b > 0.5, "Night illumination stays cool and nonzero")

	# Sample the complete day including midnight wrap; lighting must be continuous.
	cycle.set_phase(0.0)
	var previous_energy := light.light_energy
	var previous_color := sky.sky_horizon_color
	var previous_sun := light.transform.basis
	var max_energy_jump := 0.0
	var max_color_jump := 0.0
	var max_sun_jump := 0.0
	var positive_light := true
	for i in range(1, 1441):
		# Two full cycles of minute-sized phase samples exercise repeated wrap.
		cycle.set_phase(float(i) / 720.0)
		max_energy_jump = maxf(max_energy_jump, absf(light.light_energy - previous_energy))
		max_color_jump = maxf(max_color_jump, color_delta(sky.sky_horizon_color, previous_color))
		max_sun_jump = maxf(max_sun_jump, previous_sun.get_rotation_quaternion().angle_to(light.transform.basis.get_rotation_quaternion()))
		positive_light = positive_light and light.light_energy + 0.00001 >= Cycle.MIN_KEY_ENERGY and env.ambient_light_energy + 0.00001 >= Cycle.MIN_AMBIENT_ENERGY
		previous_energy = light.light_energy
		previous_color = sky.sky_horizon_color
		previous_sun = light.transform.basis
	check(max_energy_jump < 0.03 and max_color_jump < 0.03, "All sampled transitions continuous, including midnight")
	check(max_sun_jump < 0.07, "Key light rotation continuous")
	check(positive_light, "Visibility floors maintained across two full cycles")

	cycle.reset_cycle()
	cycle.day_duration_seconds = 120.0
	var initial := cycle.get_phase()
	cycle.advance_time(30.0)
	check(is_equal_approx(cycle.get_phase(), initial + 0.25), "Configurable day length")
	cycle.advance_time(90.0)
	check(is_equal_approx(cycle.get_phase(), initial), "One full day returns to initial phase")
	cycle.auto_advance = false
	cycle.advance_time(30.0)
	check(is_equal_approx(cycle.get_phase(), initial), "Disabling auto advance freezes phase")
	cycle.auto_advance = true
	paused = true
	cycle.advance_time(30.0)
	check(is_equal_approx(cycle.get_phase(), initial), "Paused scene tree rejects advancement")
	paused = false
	cycle.advance_time(12.0)
	check(is_equal_approx(cycle.get_phase(), initial + 0.1), "Resume continues at correct speed")
	cycle.advance_time(-12.0)
	cycle.advance_time(NAN)
	check(is_equal_approx(cycle.get_phase(), initial + 0.1), "Invalid and negative elapsed time ignored")

	var before_tick := cycle.get_phase()
	for i in range(5):
		await process_frame
	check(cycle.get_phase() > before_tick, "Automatic frame updates advance phase")
	paused = true
	var paused_phase := cycle.get_phase()
	for i in range(5):
		await process_frame
	check(is_equal_approx(cycle.get_phase(), paused_phase), "Actual process frames freeze while tree paused")
	paused = false

	cycle.set_phase(-0.25)
	check(is_equal_approx(cycle.get_phase(), 0.75), "Negative explicit phase wraps to dusk")
	cycle.set_phase(INF)
	check(is_equal_approx(cycle.get_phase(), 0.75), "Invalid explicit phase ignored")
	cycle.reset_cycle()
	check(is_equal_approx(cycle.get_phase(), cycle.start_phase), "Reset returns to authored morning")

	# A fresh scene should not inherit mutated sky/resources from another.
	cycle.set_phase(0.0)
	var map2 := MAP.instantiate() as Node3D
	var light_rig := map2.get_node("Lighting") as Cycle
	# Keep the new scene outside the main World3D until its own World3D exists.
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	root.add_child(viewport)
	viewport.add_child(map2)
	check(is_equal_approx(light_rig.get_phase(), cycle.start_phase), "New map resets to morning")
	var sky2 := (map2.get_node("Lighting/WorldEnvironment") as WorldEnvironment).environment.sky.sky_material as ProceduralSkyMaterial
	check(sky != sky2 and sky.sky_top_color != sky2.sky_top_color, "Sky resources isolated across map instances")
	viewport.queue_free()
	world.queue_free()
	await process_frame

	# Verify runtime integration and ensure advancing the day is not a quest event.
	var chapter := CHAPTER.instantiate() as Node3D
	root.add_child(chapter)
	var chapter_cycle := chapter.get_node("WorldMap/Lighting") as Cycle
	check(chapter_cycle != null, "Chapter instantiates day cycle")
	var stage: int = chapter.state.stage
	chapter_cycle.set_phase(0.0)
	chapter_cycle.advance_time(600.0)
	check(chapter.state.stage == stage, "Day and night never alter quest state")
	chapter.queue_free()
	await process_frame
	print("DAY CYCLE RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
