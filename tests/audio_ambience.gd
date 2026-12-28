extends SceneTree
# Original environmental sound synthesis, lifecycle and bus controls.
const EnvAudio := preload("res://scripts/audio/environment_audio.gd")
const Sounds := preload("res://scripts/audio/environment_sounds.gd")
const Player := preload("res://scenes/player/player.tscn")
const Controls := preload("res://scripts/core/controls.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, description: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + description)
	if not ok:
		failures += 1

func peak(stream: AudioStreamWAV) -> float:
	var pcm := stream.data
	var result := 0
	for i in range(0, pcm.size(), 2):
		result = maxi(result, absi(pcm.decode_s16(i)))
	return float(result) / 32767.0

func run() -> void:
	Controls.install()
	var old_master := EnvAudio.master_volume()
	var old_sfx := EnvAudio.sfx_volume()
	var old_music := EnvAudio.music_volume()
	var old_muted := EnvAudio.is_muted()
	var count := AudioServer.bus_count
	EnvAudio.ensure_buses()
	EnvAudio.ensure_buses()
	check(AudioServer.bus_count == count, "Named buses are idempotent")
	check(AudioServer.get_bus_index("Master") == 0 and AudioServer.get_bus_index("SFX") > 0 and AudioServer.get_bus_index("Music") > 0, "Master/SFX/Music buses separate")
	check(AudioServer.get_bus_send(AudioServer.get_bus_index("SFX")) == &"Master" and AudioServer.get_bus_send(AudioServer.get_bus_index("Music")) == &"Master", "SFX and Music route to Master")
	EnvAudio.set_master_volume(0.7)
	EnvAudio.set_sfx_volume(0.8)
	EnvAudio.set_music_volume(0.25)
	check(is_equal_approx(EnvAudio.master_volume(), 0.7) and is_equal_approx(EnvAudio.sfx_volume(), 0.8) and is_equal_approx(EnvAudio.music_volume(), 0.25), "Independent linear volume controls")
	EnvAudio.set_sfx_volume(-0.2)
	check(EnvAudio.sfx_volume() == 0.0, "Clamp below-zero volume")
	EnvAudio.set_sfx_volume(1.5)
	check(is_equal_approx(EnvAudio.sfx_volume(), 1.0), "Clamp over-unity volume")
	EnvAudio.set_sfx_volume(INF)
	check(is_equal_approx(EnvAudio.sfx_volume(), 1.0), "Ignore invalid volume")
	EnvAudio.set_muted(true)
	check(EnvAudio.is_muted() and AudioServer.is_bus_mute(0), "Master mute")
	EnvAudio.set_muted(false)
	check(not EnvAudio.is_muted(), "Master unmute")

	var total_peak := 0.0
	var kinds := [&"wind", &"step", &"interaction", &"bleat"]
	var gains: Array[float] = [EnvAudio.WIND_PLAYER_DB, EnvAudio.STEP_PLAYER_DB, EnvAudio.INTERACTION_PLAYER_DB, EnvAudio.BLEAT_PLAYER_DB]
	var durations: Array[float] = [Sounds.WIND_SECONDS, Sounds.STEP_SECONDS, Sounds.INTERACTION_SECONDS, Sounds.BLEAT_SECONDS]
	for i in kinds.size():
		var sound := Sounds.stream(kinds[i])
		var pcm: PackedByteArray = sound.data
		var p := peak(sound)
		total_peak += p * db_to_linear(gains[i])
		check(sound.format == AudioStreamWAV.FORMAT_16_BITS and sound.mix_rate == Sounds.MIX_RATE and not sound.stereo, "%s PCM format" % kinds[i])
		check(pcm.size() == roundi(durations[i] * Sounds.MIX_RATE) * 2 and p > 0.1 and p < 0.6, "%s duration, signal present, bounded peak" % kinds[i])
		check(Sounds.stream(kinds[i]) == sound, "%s cached stream" % kinds[i])
		if kinds[i] == &"wind":
			check(sound.loop_mode == AudioStreamWAV.LOOP_FORWARD and sound.loop_begin == 0 and sound.loop_end == pcm.size() / 2, "Wind configured as seamless loop")
			check(absf(float(pcm.decode_s16(0) - pcm.decode_s16(pcm.size() - 2))) / 32767.0 < 0.09, "Wind seam has small amplitude jump")
		else:
			check(sound.loop_mode == AudioStreamWAV.LOOP_DISABLED and pcm.decode_s16(0) == 0 and pcm.decode_s16(pcm.size() - 2) == 0, "%s one-shot fades" % kinds[i])
	check(total_peak < 0.5, "Worst-case summed voice peaks below half-scale (no clipping at unity)")
	check(Sounds.stream(&"unknown") == null, "Unknown sound returns null")

	var world := Node3D.new()
	root.add_child(world)
	var actor := Player.instantiate() as CharacterBody3D
	world.add_child(actor)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position.y = -0.5
	world.add_child(floor_body)
	var ambience := EnvAudio.new()
	ambience.name = "EnvironmentAudio"
	ambience.configure(actor, 0.35, true)
	world.add_child(ambience)
	var wind := ambience.get_node("Wind") as AudioStreamPlayer
	check(not ambience.is_unlocked() and not wind.playing and wind.stream == null, "No automatic playback before user gesture")
	var released := InputEventKey.new()
	released.keycode = KEY_E
	released.pressed = false
	ambience._input(released)
	check(not ambience.is_unlocked(), "Release does not unlock audio")
	var pressed := InputEventScreenTouch.new()
	pressed.pressed = true
	ambience._input(pressed)
	await process_frame
	check(ambience.is_unlocked() and wind.stream != null and wind.playing, "Touch press unlocks wind")
	check(wind.bus == &"SFX" and is_equal_approx(wind.volume_db, EnvAudio.WIND_PLAYER_DB + linear_to_db(0.35)), "Indoor ambience gain applied on SFX")
	ambience.unlock_audio()
	check(ambience.get_child_count() == 4, "Repeated unlock does not spawn voices")
	check(actor.is_connected("flock_called", ambience._on_flock_called), "Actor signal connected")
	var flock := ambience.get_node("SheepReply") as AudioStreamPlayer
	actor.emit_signal("flock_called", actor.global_position)
	check(ambience._bleat_cooldown == 0.0, "No bleat without nearby sheep")
	var sheep := Node3D.new()
	world.add_child(sheep)
	sheep.add_to_group(EnvAudio.FLOCK_GROUP)
	sheep.position = Vector3(2, 0, 0)
	EnvAudio.set_muted(true)
	actor.emit_signal("flock_called", actor.global_position)
	check(ambience._bleat_cooldown == 0.0 and not flock.playing, "Mute prevents one-shot reply")
	EnvAudio.set_muted(false)
	actor.emit_signal("flock_called", actor.global_position)
	check(ambience._bleat_cooldown > 0.0, "Nearby sheep triggers bounded reply")
	actor.emit_signal("flock_called", actor.global_position)
	check(ambience._bleat_cooldown <= 1.2, "Reply rate limited")
	var feedback := ambience.get_node("Interaction") as AudioStreamPlayer
	actor.get_node("Interaction").emit_signal("target_interacted", sheep)
	await process_frame
	check(feedback.playing, "Successful unpaused interaction triggers feedback")
	paused = true
	await process_frame
	check(wind.stream_paused and not feedback.playing and not flock.playing, "Pause freezes loop and stops transient cues")
	paused = false
	await process_frame
	check(not wind.stream_paused, "Resume releases wind pause")
	for i in 12:
		await physics_frame
	var before := ambience._step_alternate
	Input.action_press("move_forward")
	for i in 21:
		await physics_frame
	Input.action_release("move_forward")
	check(actor.is_on_floor() and ambience._step_alternate != before, "Actual grounded movement triggers footstep cadence")
	ambience.configure(actor, 0.0, false)
	check(not wind.playing and actor.is_connected("flock_called", ambience._on_flock_called), "Reconfigure stops zero-gain loop and safely reconnects")
	ambience.free()
	check(actor.get_signal_connection_list("flock_called").is_empty(), "Cleanup disconnects scene-owned audio signals")
	check(AudioServer.bus_count == count and is_equal_approx(EnvAudio.master_volume(), 0.7), "Cleanup retains shared bus settings")
	world.free()
	# The headless fixed-FPS runner otherwise quits before the real audio thread
	# drains stopped playbacks. Give it a wall-clock tick before exit.
	for i in 4:
		OS.delay_msec(30)
		await process_frame
	EnvAudio.set_master_volume(old_master)
	EnvAudio.set_sfx_volume(old_sfx)
	EnvAudio.set_music_volume(old_music)
	EnvAudio.set_muted(old_muted)
	print("AUDIO RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
