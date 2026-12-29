extends SceneTree
## S19: restrained one-shot variants and distance-based footsteps.
const EnvAudio := preload("res://scripts/audio/environment_audio.gd")
const Sounds := preload("res://scripts/audio/environment_sounds.gd")
var checks := 0
var failures := 0
var actor: CharacterBody3D
var ambience: Node

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, description: String) -> void:
	checks += 1
	print(("PASS: " if ok else "FAIL: ") + description)
	if not ok:
		failures += 1

func box_body(size: Vector3, pos: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collision.shape = box
	body.add_child(collision)
	body.position = pos
	return body

func walk(steps: int, speed: float) -> void:
	for i in steps:
		await physics_frame
		actor.velocity = Vector3(speed, -4.0, 0.0)
		actor.move_and_slide()
		ambience._physics_process(1.0 / 60.0)

func run() -> void:
	var seen: Array[PackedByteArray] = []
	for i in Sounds.STEP_KINDS.size():
		var sound := Sounds.step_stream(i)
		var pcm := sound.data
		var peak := 0.0
		var energy := 0.0
		for j in range(0, pcm.size(), 2):
			var amplitude := float(pcm.decode_s16(j)) / 32767.0
			peak = maxf(peak, absf(amplitude))
			energy += amplitude * amplitude
		var rms := sqrt(energy / float(pcm.size() / 2))
		check(peak > 0.3 and peak <= 0.421 and rms < 0.13, "Variant %d restrained PCM amplitude" % i)
		check(sound.loop_mode == AudioStreamWAV.LOOP_DISABLED and pcm.decode_s16(0) == 0 and pcm.decode_s16(pcm.size() - 2) == 0, "Variant %d faded one-shot" % i)
		check(not seen.has(pcm) and sound == Sounds.step_stream(i), "Variant %d distinct, cached waveform" % i)
		seen.append(pcm)
	check(EnvAudio.STEP_PLAYER_DB <= -16.0 and Sounds.step_stream(4) == Sounds.step_stream(0), "Soft player gain and bounded variant bank")

	var old_muted := EnvAudio.is_muted()
	EnvAudio.set_muted(false)
	var world := Node3D.new()
	root.add_child(world)
	world.add_child(box_body(Vector3(50.0, 1.0, 50.0), Vector3(0, -0.5, 0)))
	world.add_child(box_body(Vector3(0.5, 3.0, 5.0), Vector3(10, 1.5, 0)))
	actor = CharacterBody3D.new()
	var collider := CollisionShape3D.new()
	var actor_shape := BoxShape3D.new()
	actor_shape.size = Vector3(0.5, 0.5, 0.5)
	collider.shape = actor_shape
	actor.add_child(collider)
	actor.position.y = 0.25
	world.add_child(actor)
	ambience = EnvAudio.new()
	ambience.configure(actor, 0.0, false)
	world.add_child(ambience)
	ambience.set_physics_process(false)
	await walk(12, 0.0)
	check(ambience._step_variant == -1, "No footsteps before audio unlock")
	ambience.unlock_audio()
	await walk(10, 0.0)
	check(actor.is_on_floor() and ambience._step_variant == -1, "No footsteps while grounded and stationary")
	await walk(40, 3.0)
	check(ambience._step_variant == 0 and ambience._step_distance < 0.5, "First step after measured stride")
	await walk(35, 3.0)
	var step := ambience.get_node("Footsteps") as AudioStreamPlayer
	check(ambience._step_variant == 1 and step.stream == Sounds.step_stream(1) and step.pitch_scale < 1.0 and step.volume_db < EnvAudio.STEP_PLAYER_DB, "Second stride selects nuanced variant")
	var before := ambience._step_variant as int
	EnvAudio.set_muted(true)
	await walk(40, 3.0)
	check(ambience._step_variant == before and ambience._step_distance == 0.0, "Muted travel does not queue footsteps")
	EnvAudio.set_muted(false)
	await walk(5, 0.0)
	actor.position.x = 9.5
	await walk(2, 0.0)
	check(ambience._step_variant == before and ambience._step_distance == 0.0, "Teleport is not a footfall")
	await walk(80, 3.0)
	check(ambience._step_variant == before and ambience._step_distance == 0.0, "Pushing into wall is silent")
	await walk(15, -3.0)
	check(ambience._step_distance > 0.2, "Resumed movement accumulates distance")
	paused = true
	await process_frame
	check(ambience._step_distance == 0.0 and not step.playing, "Pause stops steps and clears partial stride")
	paused = false
	await process_frame
	world.free()
	EnvAudio.set_muted(old_muted)
	for i in 4:
		OS.delay_msec(30)
		await process_frame
	print("S19 AUDIO RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
