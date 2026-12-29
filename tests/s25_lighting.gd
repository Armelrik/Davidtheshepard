extends SceneTree
## Verify the scene-integrated late-story light pass under Godot headless.
## The actual RGB render is checked separately via the CI viewport captures.
const CHAPTERS := [
	["eight", "KingCourtMap", Vector3(-52,-36,0), 55.0],
	["nine", "HospitalityCourt", Vector3(-50,-32,0),42.0],
	["ten", "NathanCourtyard", Vector3(-47,-39,0),43.0],
	["eleven", "PsalmGarden", Vector3(-50,-32,0),42.0],
	["twelve", "Workshop", Vector3(-46,-35,0),55.0]
]
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	checks += 1
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		failures += 1

func run() -> void:
	var previous: Environment
	var previous_color := Color.BLACK
	var previous_energy := 0.0
	for i in CHAPTERS.size():
		var fixture: Array = CHAPTERS[i]
		var chapter := load("res://scenes/world/chapter_%s.tscn" % fixture[0]).instantiate() as Node3D
		root.add_child(chapter)
		# Integration applies before Chapter _ready completes; no deferred
		# frame is needed to prevent the original overexposed light flashing.
		var profile := chapter.get_node_or_null("RoyalLighting")
		var map := chapter.get_node(fixture[1])
		check(profile != null and profile.chapter == i+8 and profile.get_child_count() == 0, "Stage %d cosmetic profile is installed, creates no nodes" % (i+8))
		var suns: Array[DirectionalLight3D] = []
		var worlds: Array[WorldEnvironment] = []
		for child in map.get_children():
			if child is DirectionalLight3D:
				suns.append(child)
			if child is WorldEnvironment:
				worlds.append(child)
		check(suns.size() == 1 and worlds.size() == 1, "Stage %d retains original single light and environment" % (i+8))
		if suns.size() != 1 or worlds.size() != 1:
			chapter.free()
			continue
		var sun := suns[0]
		var env := worlds[0].environment
		check(sun.light_energy >= 0.30 and sun.light_energy <= 0.44 and env.ambient_light_energy >= 0.35 and env.ambient_light_energy <= 0.48, "Balanced light stays within earlier-world brightness envelope")
		check(env.ambient_light_source == Environment.AMBIENT_SOURCE_COLOR and is_zero_approx(env.ambient_light_sky_contribution), "Diffuse fill is explicit and independent of sky energy")
		check(env.ambient_light_color.b >= env.ambient_light_color.r and absf(sun.light_color.r-sun.light_color.b) < 0.04, "Fill and sunlight neutral, not yellow")
		check(sun.light_energy + env.ambient_light_energy <= 0.90 and sun.light_specular <= 0.4 and env.reflected_light_source == Environment.REFLECTION_SOURCE_DISABLED, "Direct/ambient/specular highlight budget reduced")
		check(sun.rotation_degrees.is_equal_approx(fixture[2]) and is_equal_approx(sun.directional_shadow_max_distance,fixture[3]), "Sun orientation and shadow range preserved")
		check(sun.shadow_enabled and sun.shadow_opacity >= 0.8 and sun.shadow_opacity <= 0.9, "Contact depth retained with softer shadow contrast")
		check(env.background_mode == Environment.BG_SKY and env.sky != null and env.sky.radiance_size == Sky.RADIANCE_SIZE_64, "Background sky retained with small radiance resource")
		var atmosphere := env.sky.sky_material as ProceduralSkyMaterial
		check(atmosphere != null and atmosphere.sky_top_color.b >= atmosphere.sky_top_color.r and atmosphere.sky_horizon_color.b >= atmosphere.sky_horizon_color.r, "Natural sky palette remains blue/neutral")
		if i == 3:
			check(sun.light_energy <= 0.35 and env.ambient_light_energy > sun.light_energy, "Psalm garden intentionally contemplative, no dramatic light gimmick")
		if previous != null:
			check(previous != env and previous.ambient_light_color.is_equal_approx(previous_color) and is_equal_approx(previous.ambient_light_energy,previous_energy), "Scene-local environment copies keep earlier stage unchanged")
		previous = env
		previous_color = env.ambient_light_color
		previous_energy = env.ambient_light_energy
		var light_before := sun.light_energy
		await process_frame
		await physics_frame
		check(is_equal_approx(sun.light_energy,light_before) and chapter.player.get_node("Collision").shape is CapsuleShape3D and chapter.player.speed == 6.5, "Profile is stable and has no gameplay authority")
		chapter.free()
		paused = false
		await process_frame
	print("SPRINT25 LIGHTING RESULT: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
