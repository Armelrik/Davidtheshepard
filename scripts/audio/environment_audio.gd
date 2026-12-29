extends Node
## Optional environmental audio. Never consumes input, saves progress, moves
## actors or changes quest state. Configure with the chapter's player.

const Sounds := preload("res://scripts/audio/environment_sounds.gd")
const SFX_BUS := &"SFX"
const MUSIC_BUS := &"Music"
const MASTER_BUS := &"Master"
const WIND_PLAYER_DB := -17.0
const STEP_PLAYER_DB := -17.0
const INTERACTION_PLAYER_DB := -17.0
const BLEAT_PLAYER_DB := -19.0
const STEP_DISTANCE := 1.65
const MIN_STEP_SPEED := 0.28
const MAX_STEP_FRAME_DISTANCE := 0.65
const STEP_DISPLACEMENT_TOLERANCE := 0.08
const STEP_PITCHES := [1.0, 0.985, 1.015, 0.995]
const STEP_GAINS := [0.0, -0.8, -0.4, -1.0]
const FLOCK_CUE_DISTANCE := 12.0
const FLOCK_GROUP := &"shepherd_flock"
const SILENT_DB := -80.0

var _actor: CharacterBody3D
var _interaction: Node
var _ambience_gain := 1.0
var _flock_enabled := false
var _unlocked := false
var _step_distance := 0.0
var _step_alternate := false
var _step_variant := -1
var _step_previous_position := Vector3.ZERO
var _step_has_previous_position := false
var _wind: AudioStreamPlayer
var _step: AudioStreamPlayer
var _feedback: AudioStreamPlayer
var _flock: AudioStreamPlayer
var _bleat_cooldown := 0.0

func configure(actor: CharacterBody3D, ambience_gain: float = 1.0, flock_enabled: bool = false) -> void:
	_disconnect_actor()
	_actor = actor
	_ambience_gain = clampf(ambience_gain, 0.0, 1.0) if is_finite(ambience_gain) else 0.0
	_flock_enabled = flock_enabled
	_reset_steps()
	if is_node_ready():
		_bind_actor()
		_apply_wind_gain()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	ensure_buses()
	_wind = _new_player("Wind", WIND_PLAYER_DB)
	_step = _new_player("Footsteps", STEP_PLAYER_DB)
	_feedback = _new_player("Interaction", INTERACTION_PLAYER_DB)
	_flock = _new_player("SheepReply", BLEAT_PLAYER_DB)
	_bind_actor()
	_apply_wind_gain()

func _new_player(player_name: String, volume: float) -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	voice.name = player_name
	voice.bus = SFX_BUS
	voice.volume_db = volume
	voice.max_polyphony = 1
	add_child(voice)
	return voice

static func ensure_buses() -> void:
	# Buses are global, not one-per-chapter. Never change existing bus state.
	for bus_name in [SFX_BUS, MUSIC_BUS]:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			var index := AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus_name)
			AudioServer.set_bus_send(index, MASTER_BUS)

static func _set_volume(bus: StringName, value: float) -> void:
	if not is_finite(value):
		return
	ensure_buses()
	var index := AudioServer.get_bus_index(bus)
	if index >= 0:
		var linear := clampf(value, 0.0, 1.0)
		AudioServer.set_bus_volume_db(index, SILENT_DB if is_zero_approx(linear) else linear_to_db(linear))

static func _get_volume(bus: StringName) -> float:
	ensure_buses()
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return 0.0
	var db := AudioServer.get_bus_volume_db(index)
	return 0.0 if db <= SILENT_DB else db_to_linear(db)

static func set_master_volume(value: float) -> void:
	_set_volume(MASTER_BUS, value)

static func master_volume() -> float:
	return _get_volume(MASTER_BUS)

static func set_sfx_volume(value: float) -> void:
	_set_volume(SFX_BUS, value)

static func sfx_volume() -> float:
	return _get_volume(SFX_BUS)

static func set_music_volume(value: float) -> void:
	_set_volume(MUSIC_BUS, value)

static func music_volume() -> float:
	return _get_volume(MUSIC_BUS)

static func set_muted(muted: bool) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(MASTER_BUS), muted)

static func is_muted() -> bool:
	return AudioServer.is_bus_mute(AudioServer.get_bus_index(MASTER_BUS))

func _apply_wind_gain() -> void:
	_wind.volume_db = SILENT_DB if _ambience_gain <= 0.0 else maxf(SILENT_DB, WIND_PLAYER_DB + linear_to_db(_ambience_gain))
	if _ambience_gain <= 0.0:
		_wind.stop()
	elif _unlocked and not _wind.playing:
		_wind.play()

func _bind_actor() -> void:
	if not is_instance_valid(_actor):
		return
	if _actor.has_signal("flock_called"):
		_actor.connect("flock_called", _on_flock_called)
	_interaction = _actor.get_node_or_null("Interaction")
	if is_instance_valid(_interaction) and _interaction.has_signal("target_interacted"):
		_interaction.connect("target_interacted", _on_target_interacted)

func _disconnect_actor() -> void:
	if is_instance_valid(_actor) and _actor.has_signal("flock_called") and _actor.is_connected("flock_called", _on_flock_called):
		_actor.disconnect("flock_called", _on_flock_called)
	if is_instance_valid(_interaction) and _interaction.has_signal("target_interacted") and _interaction.is_connected("target_interacted", _on_target_interacted):
		_interaction.disconnect("target_interacted", _on_target_interacted)
	_interaction = null

func _input(event: InputEvent) -> void:
	if _unlocked or get_tree().paused:
		return
	# User gesture, not a timer or script-driven gameplay signal, starts audio.
	# Keep the event unhandled so gameplay and UI receive it unchanged.
	if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventScreenTouch and event.pressed and not event.canceled) or (event is InputEventMouseButton and event.pressed) or (event is InputEventJoypadButton and event.pressed):
		unlock_audio()

func unlock_audio() -> void:
	if _unlocked or not is_node_ready() or get_tree().paused:
		return
	_unlocked = true
	_wind.stream = Sounds.stream(&"wind")
	# Precompute the small set once on user unlock, not on the first step.
	for i in Sounds.STEP_KINDS.size():
		Sounds.step_stream(i)
	_step.stream = Sounds.step_stream(0)
	_reset_steps()
	_feedback.stream = Sounds.stream(&"interaction")
	_flock.stream = Sounds.stream(&"bleat")
	_apply_wind_gain()

func is_unlocked() -> bool:
	return _unlocked

func _audible() -> bool:
	return _unlocked and is_inside_tree() and not get_tree().paused and not is_muted()

func _reset_steps() -> void:
	_step_distance = 0.0
	_step_has_previous_position = false

func _physics_process(delta: float) -> void:
	_bleat_cooldown = maxf(0.0, _bleat_cooldown - delta)
	if not _audible() or not is_instance_valid(_actor) or not _actor.is_on_floor():
		_reset_steps()
		return
	# Measure horizontal distance actually travelled. Input/desired velocity
	# alone can fire at a wall, and a scripted teleport is not a footfall.
	var position := _actor.global_position
	if not _step_has_previous_position:
		_step_previous_position = position
		_step_has_previous_position = true
		return
	var motion := position - _step_previous_position
	_step_previous_position = position
	var travelled := Vector2(motion.x, motion.z).length()
	var slide := _actor.get_position_delta()
	var slide_distance := Vector2(slide.x, slide.z).length()
	if not is_finite(travelled) or not is_finite(slide_distance) or travelled < MIN_STEP_SPEED * delta or travelled > MAX_STEP_FRAME_DISTANCE or absf(travelled - slide_distance) > STEP_DISPLACEMENT_TOLERANCE:
		_step_distance = 0.0
		return
	_step_distance += travelled
	if _step_distance >= STEP_DISTANCE:
		_step_distance = fmod(_step_distance, STEP_DISTANCE)
		_step_alternate = not _step_alternate
		_step_variant = posmod(_step_variant + 1, Sounds.STEP_KINDS.size())
		_step.stream = Sounds.step_stream(_step_variant)
		_step.pitch_scale = STEP_PITCHES[_step_variant]
		_step.volume_db = STEP_PLAYER_DB + STEP_GAINS[_step_variant]
		_step.play()

func _on_target_interacted(_target: Node3D) -> void:
	# Dialogue may have paused the game synchronously before this signal.
	if _audible():
		_feedback.play()

func _on_flock_called(origin: Vector3) -> void:
	if not _audible() or not _flock_enabled or _bleat_cooldown > 0.0 or not is_instance_valid(_actor):
		return
	# No reply when no sheep are actually near the caller.
	for sheep in get_tree().get_nodes_in_group(FLOCK_GROUP):
		if sheep is Node3D and sheep.get_parent() == _actor.get_parent() and sheep.global_position.distance_squared_to(origin) <= FLOCK_CUE_DISTANCE * FLOCK_CUE_DISTANCE:
			_flock.play()
			_bleat_cooldown = 1.2
			return

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED and is_node_ready():
		_reset_steps()
		_wind.stream_paused = true
		_step.stop()
		_feedback.stop()
		_flock.stop()
	elif what == NOTIFICATION_UNPAUSED and is_node_ready():
		_wind.stream_paused = false

func _exit_tree() -> void:
	_disconnect_actor()
	for voice in [_wind, _step, _feedback, _flock]:
		if is_instance_valid(voice):
			voice.stop()
	# Named buses stay available and retain user settings across chapters.
