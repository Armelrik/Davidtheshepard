extends Node3D
## A cosmetic day/night cycle. It never advances quests or imposes a time limit.
## Phase 0 = midnight, 0.25 = dawn, 0.5 = noon, 0.75 = dusk.

@export_range(30.0, 3600.0, 1.0, "or_greater") var day_duration_seconds := 360.0
@export_range(0.0, 1.0, 0.001) var start_phase := 0.37
@export var auto_advance := true

const MIN_AMBIENT_ENERGY := 0.55
const MIN_KEY_ENERGY := 0.42
const SKY_UPDATE_STEP := 1.0 / 2400.0

const NIGHT_TOP := Color("#304b70")
const DAY_TOP := Color("#729fba")
const TWILIGHT_TOP := Color("#9c7596")
const NIGHT_HORIZON := Color("#7185a3")
const DAY_HORIZON := Color("#d6d9bb")
const TWILIGHT_HORIZON := Color("#f1bd86")
const NIGHT_GROUND := Color("#4c6176")
const DAY_GROUND := Color("#8a9678")
const NIGHT_AMBIENT := Color("#b5c9f1")
const DAY_AMBIENT := Color("#e1e6e2")
const NIGHT_KEY := Color("#a7c3ff")
const DAY_KEY := Color("#fff7e8")
const TWILIGHT_KEY := Color("#f6c59b")

@onready var sun: DirectionalLight3D = $Sun
@onready var world_environment: WorldEnvironment = $WorldEnvironment
var _phase := 0.0
var _last_sky_phase := -1.0
var _environment: Environment
var _sky_material: ProceduralSkyMaterial

func _ready() -> void:
	# Duplicate mutable resources explicitly: other scene instances and the
	# authored world asset should not be affected by runtime tint changes.
	_environment = world_environment.environment.duplicate() as Environment
	var sky := _environment.sky.duplicate() as Sky
	_sky_material = sky.sky_material.duplicate() as ProceduralSkyMaterial
	sky.sky_material = _sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	_environment.sky = sky
	world_environment.environment = _environment
	reset_cycle()

func _process(delta: float) -> void:
	advance_time(delta)

func get_phase() -> float:
	return _phase

func reset_cycle() -> void:
	set_phase(start_phase)

func set_phase(phase: float) -> void:
	if not is_finite(phase):
		return
	_phase = fposmod(phase, 1.0)
	_apply_lighting(true)

func advance_time(delta_seconds: float) -> void:
	if not auto_advance or not is_finite(delta_seconds) or delta_seconds <= 0.0:
		return
	if is_inside_tree() and get_tree().paused:
		return
	if not is_finite(day_duration_seconds):
		return
	_phase = fposmod(_phase + delta_seconds / maxf(day_duration_seconds, 1.0), 1.0)
	_apply_lighting(false)

func _apply_lighting(force_sky_update: bool) -> void:
	if not is_instance_valid(_environment):
		return
	# Periodic, eased curves: sunrise/sunset and the midnight wrap are continuous.
	var altitude := sin((_phase - 0.25) * TAU)
	var daylight := smoothstep(-0.15, 0.55, altitude)
	var twilight := (1.0 - smoothstep(0.05, 0.60, absf(altitude))) * 0.8
	# A deliberately stylized key light doubles as soft moonlight. It stays above
	# the ground even at night so sheep and golden objectives remain readable.
	sun.rotation = Vector3(deg_to_rad(-24.0 - 44.0 * daylight), deg_to_rad(-40.0) + TAU * (_phase - 0.37), 0.0)
	sun.light_energy = lerpf(MIN_KEY_ENERGY, 0.62, daylight)
	sun.light_color = NIGHT_KEY.lerp(DAY_KEY, daylight).lerp(TWILIGHT_KEY, twilight)
	_environment.ambient_light_sky_contribution = 0.0
	_environment.ambient_light_energy = lerpf(MIN_AMBIENT_ENERGY, 0.72, daylight)
	_environment.ambient_light_color = NIGHT_AMBIENT.lerp(DAY_AMBIENT, daylight)
	# Limit sky map recalculations on the compatibility/mobile renderer. During
	# a normal 6-minute cycle, the color delta per update is visually tiny.
	var distance := absf(_phase - _last_sky_phase)
	distance = minf(distance, absf(1.0 - distance))
	if force_sky_update or _last_sky_phase < 0.0 or distance >= SKY_UPDATE_STEP:
		_sky_material.sky_top_color = NIGHT_TOP.lerp(DAY_TOP, daylight).lerp(TWILIGHT_TOP, twilight)
		_sky_material.sky_horizon_color = NIGHT_HORIZON.lerp(DAY_HORIZON, daylight).lerp(TWILIGHT_HORIZON, twilight)
		_sky_material.ground_bottom_color = NIGHT_GROUND.lerp(DAY_GROUND, daylight)
		_sky_material.ground_horizon_color = _sky_material.sky_horizon_color
		_last_sky_phase = _phase
