extends RefCounted
## Original non-musical environmental SFX. No recordings, melodies or third-party
## resources are used. PCM is generated locally and cached in memory.

const MIX_RATE := 22050
const WIND_SECONDS := 5.0
const STEP_SECONDS := 0.18
const STEP_KINDS := [&"step", &"step_2", &"step_3", &"step_4"]
const INTERACTION_SECONDS := 0.16
const BLEAT_SECONDS := 0.48
const WIND_CROSSFADE_SECONDS := 0.20
static var _cache: Dictionary = {}

static func stream(kind: StringName) -> AudioStreamWAV:
	if _cache.has(kind):
		return _cache[kind]
	var samples: PackedFloat32Array
	var peak := 0.0
	match kind:
		&"wind":
			samples = _wind()
			peak = 0.32
		&"step", &"step_2", &"step_3", &"step_4":
			samples = _sandal_step(STEP_KINDS.find(kind))
			peak = 0.42
		&"interaction":
			samples = _transient(INTERACTION_SECONDS, 7026, true)
			peak = 0.45
		&"bleat":
			samples = _bleat()
			peak = 0.48
		_:
			return null
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = MIX_RATE
	sound.stereo = false
	sound.loop_mode = AudioStreamWAV.LOOP_FORWARD if kind == &"wind" else AudioStreamWAV.LOOP_DISABLED
	sound.loop_begin = 0
	sound.loop_end = samples.size()
	sound.data = _encode(samples, peak)
	_cache[kind] = sound
	return sound

static func step_stream(variant: int) -> AudioStreamWAV:
	return stream(STEP_KINDS[posmod(variant, STEP_KINDS.size())])

static func _sandal_step(variant: int) -> PackedFloat32Array:
	# A soft sandal sole compressing dry earth, followed by a short dusty
	# scuff. Broad filtered noise rather than a resonant/pitched impact.
	# Distinct seeds and contact offsets avoid the same repetitive click.
	var rng := RandomNumberGenerator.new()
	rng.seed = 39267 + variant * 9817
	var samples := PackedFloat32Array()
	samples.resize(roundi(STEP_SECONDS * MIX_RATE))
	var low := 0.0
	var mid := 0.0
	var dust := 0.0
	var toe_delay := 0.042 + float(variant) * 0.004
	for i in samples.size():
		var t := float(i) / float(MIX_RATE)
		var noise := rng.randf_range(-1.0, 1.0)
		low += 0.045 * (noise - low)
		mid += 0.17 * (noise - mid)
		dust += 0.24 * (rng.randf_range(-1.0, 1.0) - dust)
		var sole := smoothstep(0.0, 0.015, t) * exp(-t * 29.0)
		var scuff := smoothstep(toe_delay, toe_delay + 0.015, t) * exp(-maxf(t - toe_delay, 0.0) * 29.0)
		var release := 1.0 - smoothstep(STEP_SECONDS - 0.045, STEP_SECONDS, t)
		samples[i] = release * (sole * (0.82 * low + 0.18 * mid) + scuff * (0.18 * (mid - low) + 0.09 * dust))
	samples[samples.size() - 1] = 0.0
	return samples

static func _encode(samples: PackedFloat32Array, peak: float) -> PackedByteArray:
	var measured := 0.0
	for sample in samples:
		measured = maxf(measured, absf(sample))
	var gain := peak / maxf(measured, 0.0001)
	var result := PackedByteArray()
	result.resize(samples.size() * 2)
	for i in samples.size():
		var amplitude := clampf(samples[i] * gain, -1.0, 1.0)
		result.encode_s16(i * 2, roundi(amplitude * 32767.0))
	return result

static func _wind() -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 72516
	var count := roundi(MIX_RATE * WIND_SECONDS)
	var crossfade := roundi(MIX_RATE * WIND_CROSSFADE_SECONDS)
	var low := 0.0
	var middle := 0.0
	# Warm up noise filters to avoid startup transient.
	for i in 2000:
		var noise := rng.randf_range(-1.0, 1.0)
		low += 0.022 * (noise - low)
		middle += 0.14 * (noise - middle)
	var raw := PackedFloat32Array()
	raw.resize(count + crossfade)
	for i in raw.size():
		var noise := rng.randf_range(-1.0, 1.0)
		low += 0.022 * (noise - low)
		middle += 0.14 * (noise - middle)
		var phase := TAU * float(i) / float(count)
		var gust := 0.65 + 0.17 * sin(phase) + 0.12 * cos(phase * 2.0 + 0.2)
		raw[i] = (low * 0.76 + middle * 0.24) * gust
	# Crossfade the continuation from the end back onto the start.
	for i in crossfade:
		var fade := smoothstep(0.0, 1.0, float(i) / maxf(1.0, float(crossfade - 1)))
		raw[i] = lerpf(raw[count + i], raw[i], fade)
	raw.resize(count)
	var mean := 0.0
	for sample in raw:
		mean += sample
	mean /= float(count)
	for i in raw.size():
		raw[i] -= mean
	return raw

static func _transient(duration: float, seed_value: int, is_interaction: bool) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var samples := PackedFloat32Array()
	samples.resize(roundi(duration * MIX_RATE))
	var low := 0.0
	var middle := 0.0
	for i in samples.size():
		var t := float(i) / float(MIX_RATE)
		var white := rng.randf_range(-1.0, 1.0)
		low += 0.08 * (white - low)
		middle += 0.29 * (white - middle)
		var rough := middle - low
		var second_contact := 0.0
		if not is_interaction and t > 0.035:
			second_contact = 0.35 * smoothstep(0.035, 0.046, t) * exp(-(t - 0.046) * 55.0)
		var onset := smoothstep(0.0, 0.008 if is_interaction else 0.012, t)
		var finish := 1.0 - smoothstep(duration - 0.035, duration, t)
		var envelope := onset * finish * (exp(-t * (32.0 if is_interaction else 23.0)) + second_contact)
		samples[i] = envelope * (0.28 * low + 0.44 * middle + 0.28 * rough)
	samples[samples.size() - 1] = 0.0
	return samples

static func _bleat() -> PackedFloat32Array:
	# A short synthetic bleat-like animal cue, not speech or a tuned melody.
	# Deliberately restrained; subject to listening and creative approval.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4178
	var samples := PackedFloat32Array()
	samples.resize(roundi(BLEAT_SECONDS * MIX_RATE))
	var phase := 0.0
	var breath := 0.0
	for i in samples.size():
		var t := float(i) / float(MIX_RATE)
		var progress := t / BLEAT_SECONDS
		var fundamental := 138.0 + 35.0 * sin(PI * progress) - 25.0 * progress
		fundamental += 7.0 * sin(TAU * 9.0 * t) + 1.0 * rng.randf_range(-1.0, 1.0)
		phase = fmod(phase + TAU * fundamental / float(MIX_RATE), TAU)
		breath += 0.18 * (rng.randf_range(-1.0, 1.0) - breath)
		var throat := sin(phase) * 0.12 + sin(phase * 2.0) * 0.29 + sin(phase * 3.0) * 0.25
		throat += sin(phase * 4.0) * 0.14 + sin(phase * 5.0) * 0.09 + sin(phase * 7.0) * 0.05
		var flutter := 0.62 + 0.38 * sin(TAU * 10.0 * t + 0.8)
		var attack := smoothstep(0.0, 0.068, t)
		var release := 1.0 - smoothstep(0.24, BLEAT_SECONDS, t)
		samples[i] = attack * release * flutter * (throat + breath * 0.16)
	samples[samples.size() - 1] = 0.0
	return samples
