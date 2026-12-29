extends Node
## A cosmetic, Compatibility-safe light balance for the five late-story scenes.
## The stage map still owns its WorldEnvironment and key light: apply one
## profile after the preceding map sibling has generated those nodes. No extra
## light, post-processing pass, timer, or gameplay dependency is introduced.

@export_range(8, 12) var chapter: int = 8
@export var map_path: NodePath

# Modest variations of the established Chapter 1–7 daylight palette. These
# are art direction for the imagined settings, not reconstructed historical skies.
const PROFILES := {
	8: [0.43, 0.40, Color("#e0e8ec"), Color("#f8f7f4"), Color("#84a8b9"), Color("#cdd9da")],
	9: [0.42, 0.38, Color("#e4e9ec"), Color("#f8f6f1"), Color("#8baeba"), Color("#d3dcdb")],
	10: [0.41, 0.40, Color("#dfe7ed"), Color("#f6f7f5"), Color("#85a9bc"), Color("#d0dadd")],
	11: [0.43, 0.34, Color("#dce8e7"), Color("#f4f6f4"), Color("#86aaaf"), Color("#cbdadb")],
	12: [0.42, 0.40, Color("#e1e9ed"), Color("#f8f7f3"), Color("#8aafbf"), Color("#d2dedf")]
}

func _ready() -> void:
	var map := get_node_or_null(map_path)
	if map == null:
		return
	var world: WorldEnvironment
	var sun: DirectionalLight3D
	for child in map.get_children():
		if child is WorldEnvironment:
			world = child
		elif child is DirectionalLight3D:
			sun = child
	if world == null or sun == null or world.environment == null:
		return
	var profile: Array = PROFILES.get(chapter, PROFILES[8])
	_apply(world, sun, profile)

func _apply(world: WorldEnvironment, sun: DirectionalLight3D, profile: Array) -> void:
	# Resource copies make replay/scene instances independent. No external
	# asset or material albedo is changed by this light pass.
	var environment := world.environment.duplicate() as Environment
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = profile[2]
	environment.ambient_light_energy = profile[0]
	environment.ambient_light_sky_contribution = 0.0
	# Matte artwork needs no bright HDR sky reflection; still keep the sky
	# visible as background with the original map's horizon and ground shapes.
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	if environment.sky != null:
		var sky := environment.sky.duplicate() as Sky
		if sky.sky_material is ProceduralSkyMaterial:
			var atmosphere := sky.sky_material.duplicate() as ProceduralSkyMaterial
			atmosphere.sky_top_color = profile[4]
			atmosphere.sky_horizon_color = profile[5]
			atmosphere.ground_horizon_color = profile[5]
			sky.sky_material = atmosphere
		sky.radiance_size = Sky.RADIANCE_SIZE_64
		environment.sky = sky
	world.environment = environment
	# Preserve orientation, extent and splits of the original map's one
	# shadow-casting key. A lower key/ambient ratio softens harsh contrast
	# without expensive local lights or effects.
	sun.light_energy = profile[1]
	sun.light_color = profile[3]
	sun.light_specular = 0.35
	sun.shadow_opacity = 0.86
