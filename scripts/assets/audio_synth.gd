class_name AudioSynth
extends RefCounted

## Pure mathematical DSP synthesizer producing 16-bit mono PCM AudioStreamWAV
## assets at 22050 Hz. 100% original procedural audio with zero external assets.

const SAMPLE_RATE: int = 22050


static func make_temple_bell() -> AudioStreamWAV:
	## Warm resonant Himalayan bronze bell / singing-bowl chime for checkpoints and temples.
	var duration_sec: float = 2.6
	var n: int = int(SAMPLE_RATE * duration_sec)
	var buf := PackedFloat32Array()
	buf.resize(n)

	var rng := RandomNumberGenerator.new()
	rng.randomize()

	# Inharmonic bronze partials: [frequency_hz, amplitude, decay_rate]
	var partials: Array = [
		[220.0, 0.50, 1.35],   # Warm fundamental hum
		[221.3, 0.36, 1.45],   # Beating pair for singing-bowl shimmer
		[440.0, 0.24, 2.05],   # Octave prime
		[441.4, 0.16, 2.25],   # Gentle upper shimmer
		[608.0, 0.19, 3.10],   # Characteristic bronze minor-third-ish partial
		[892.0, 0.11, 4.40],   # Bright mid-upper ring
		[1215.0, 0.065, 6.20], # Metallic brilliance
		[1590.0, 0.035, 8.80], # Airy rim overtone
	]

	var strike_lp: float = 0.0
	var attack_samples: float = SAMPLE_RATE * 0.006
	var fade_out_samples: int = int(SAMPLE_RATE * 0.09)

	for i in range(n):
		var sec: float = float(i) / float(SAMPLE_RATE)
		var sample: float = 0.0

		for p in partials:
			var freq: float = p[0]
			var amp: float = p[1]
			var decay: float = p[2]
			var env: float = exp(-sec * decay)
			sample += sin(TAU * freq * sec) * amp * env

		# Soft mallet strike transient (first ~20 ms)
		if sec < 0.035:
			var white: float = rng.randf() * 2.0 - 1.0
			strike_lp = lerpf(strike_lp, white, 0.22)
			var mallet_env: float = exp(-sec * 135.0)
			sample += strike_lp * mallet_env * 0.32

		# Gentle attack envelope to prevent initial click
		if float(i) < attack_samples:
			sample *= float(i) / attack_samples

		# Clean fade-out to zero at tail
		if i >= n - fade_out_samples:
			var rem: float = float(n - 1 - i) / float(maxf(1.0, float(fade_out_samples)))
			sample *= rem * rem

		buf[i] = sample

	_normalize(buf, 0.88)
	return _make_wav(buf, false)


static func make_mountain_wind(duration_sec: float = 3.0) -> AudioStreamWAV:
	## Gentle filtered loopable Himalayan alpine breeze ambience.
	var dur: float = maxf(0.5, duration_sec)
	var n: int = int(SAMPLE_RATE * dur)
	var fade: int = mini(int(SAMPLE_RATE * 0.45), n / 2)
	var total: int = n + fade

	var raw := PackedFloat32Array()
	raw.resize(total)

	var rng := RandomNumberGenerator.new()
	rng.randomize()

	# Pink noise filter state (Paul Kellet 3-pole approximation)
	var b0: float = 0.0
	var b1: float = 0.0
	var b2: float = 0.0

	# Sweeping bandpass states (two cascaded low-pass filters minus slow baseline)
	var lp1: float = 0.0
	var lp2: float = 0.0
	var dc_lp: float = 0.0

	# Subtle high-altitude ridge whistle resonator state
	var whistle_phase: float = 0.0
	var whistle_env_lp: float = 0.0

	for i in range(total):
		var sec: float = float(i) / float(SAMPLE_RATE)
		# Periodic LFO phase aligned to exact loop duration
		var lfo_t: float = sec / dur

		var white: float = rng.randf() * 2.0 - 1.0
		b0 = 0.99765 * b0 + white * 0.0990460
		b1 = 0.96300 * b1 + white * 0.2965164
		b2 = 0.57000 * b2 + white * 1.0526913
		var pink: float = (b0 + b1 + b2 + white * 0.1848) * 0.18

		# Multi-frequency slow alpine gust modulation
		var gust: float = (
			0.58
			+ 0.24 * sin(TAU * 1.0 * lfo_t + 0.4)
			+ 0.12 * sin(TAU * 2.0 * lfo_t + 1.9)
			+ 0.06 * sin(TAU * 3.0 * lfo_t + 4.1)
		)

		# Sweep low-pass cutoff gently between ~190 Hz and ~520 Hz
		var cutoff_hz: float = 210.0 + 300.0 * clampf(gust, 0.0, 1.0)
		var alpha: float = clampf(TAU * cutoff_hz / float(SAMPLE_RATE), 0.01, 0.45)
		lp1 = lerpf(lp1, pink, alpha)
		lp2 = lerpf(lp2, lp1, alpha)

		# Remove very low sub-rumble drift
		dc_lp = lerpf(dc_lp, lp2, 0.008)
		var breeze: float = (lp2 - dc_lp) * gust * 2.1

		# Distant soft ridge whistle (very gentle, airy)
		var whistle_freq: float = 315.0 + 75.0 * sin(TAU * 1.0 * lfo_t + 1.2)
		whistle_phase += TAU * whistle_freq / float(SAMPLE_RATE)
		whistle_env_lp = lerpf(whistle_env_lp, absf(pink), 0.002)
		var whistle_swell: float = maxf(0.0, sin(TAU * 2.0 * lfo_t - 0.5))
		var whistle: float = sin(whistle_phase) * whistle_env_lp * whistle_swell * 0.16

		raw[i] = breeze + whistle

	var looped := _crossfade_loop(raw, n, fade)
	_normalize(looped, 0.42)
	return _make_wav(looped, true)


static func make_river_ambience(duration_sec: float = 2.5) -> AudioStreamWAV:
	## Soft babbling Himalayan khola water stream ambience (seamless loop).
	var dur: float = maxf(0.5, duration_sec)
	var n: int = int(SAMPLE_RATE * dur)
	var fade: int = mini(int(SAMPLE_RATE * 0.35), n / 2)
	var total: int = n + fade

	var raw := PackedFloat32Array()
	raw.resize(total)

	var rng := RandomNumberGenerator.new()
	rng.randomize()

	# Laminar rush bed filter states
	var bed_lp: float = 0.0
	var bed_hp_lp: float = 0.0

	# Sparkling splash layer filter states
	var splash_lp: float = 0.0
	var splash_hp_lp: float = 0.0

	for i in range(total):
		var sec: float = float(i) / float(SAMPLE_RATE)
		var lfo_t: float = sec / dur
		var white: float = rng.randf() * 2.0 - 1.0

		# Soft low-mid water rush bed (~260 Hz - 1500 Hz)
		bed_lp = lerpf(bed_lp, white, 0.32)
		bed_hp_lp = lerpf(bed_hp_lp, bed_lp, 0.06)
		var rush_mod: float = (
			0.78
			+ 0.13 * sin(TAU * 2.0 * lfo_t + 0.3)
			+ 0.09 * sin(TAU * 3.0 * lfo_t + 2.2)
		)
		var bed: float = (bed_lp - bed_hp_lp) * rush_mod * 0.65

		# Airy trickling shimmer (~1600 Hz - 4600 Hz)
		var white2: float = rng.randf() * 2.0 - 1.0
		splash_lp = lerpf(splash_lp, white2, 0.72)
		splash_hp_lp = lerpf(splash_hp_lp, splash_lp, 0.34)
		var splash_mod: float = (
			0.55
			+ 0.25 * sin(TAU * 3.0 * lfo_t + 1.1)
			+ 0.20 * sin(TAU * 5.0 * lfo_t + 3.7)
		)
		var splash: float = (splash_lp - splash_hp_lp) * splash_mod * 0.48

		raw[i] = bed + splash

	# Overlay stochastic rising-pitch water bubbles / pebble droplets
	var bubble_count: int = maxi(14, int(dur * 22.0))
	for _b in range(bubble_count):
		var start_idx: int = rng.randi_range(0, total - 1)
		var b_dur: float = rng.randf_range(0.018, 0.052)
		var b_len: int = int(SAMPLE_RATE * b_dur)
		var f0: float = rng.randf_range(640.0, 2100.0)
		var f1: float = f0 * rng.randf_range(1.22, 1.55)
		var amp: float = rng.randf_range(0.04, 0.11)
		var phase: float = 0.0

		for j in range(b_len):
			var idx: int = (start_idx + j) % total
			var bt: float = float(j) / float(maxi(1, b_len))
			var freq: float = lerpf(f0, f1, bt * bt)
			phase += TAU * freq / float(SAMPLE_RATE)
			var env: float = sin(PI * bt) * exp(-bt * 2.4)
			raw[idx] += sin(phase) * env * amp

	var looped := _crossfade_loop(raw, n, fade)
	_normalize(looped, 0.50)
	return _make_wav(looped, true)


static func make_footstep_variant(surface: String = "dirt") -> AudioStreamWAV:
	## Distinct crisp footsteps for "dirt", "stone", "wood", and "snow".
	var key: String = surface.to_lower().strip_edges()
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	var buf: PackedFloat32Array
	match key:
		"stone":
			buf = _synth_step_stone(rng)
		"wood":
			buf = _synth_step_wood(rng)
		"snow":
			buf = _synth_step_snow(rng)
		_:
			buf = _synth_step_dirt(rng)

	_apply_edge_fades(buf, int(SAMPLE_RATE * 0.002), int(SAMPLE_RATE * 0.008))
	_normalize(buf, 0.82)
	return _make_wav(buf, false)


static func make_confetti_pop() -> AudioStreamWAV:
	## Punchy crisp loud party-popper BANG + rustling paper confetti scatter!
	var duration_sec: float = 0.95
	var n: int = int(SAMPLE_RATE * duration_sec)
	var buf := PackedFloat32Array()
	buf.resize(n)

	var rng := RandomNumberGenerator.new()
	rng.randomize()

	var lp: float = 0.0
	var pop_phase: float = 0.0
	var fade_out_samples: int = int(SAMPLE_RATE * 0.06)

	for i in range(n):
		var sec: float = float(i) / float(SAMPLE_RATE)
		var white: float = rng.randf() * 2.0 - 1.0

		# 1. Sharp loud low-mid pressurized POP (0 -> 0.06s)
		var pop_freq: float = lerpf(295.0, 52.0, minf(1.0, sec * 22.0))
		pop_phase += TAU * pop_freq / float(SAMPLE_RATE)
		var pop_env: float = exp(-sec * 38.0) * minf(1.0, sec * 650.0)
		var pop_body: float = sin(pop_phase) * pop_env * 1.15

		# 2. Crisp acoustic snap/crack transient
		var crack: float = white * exp(-sec * 34.0) * 1.05

		# 3. Continuous airy paper flutter tail (0.03s -> 0.92s)
		var tail_t: float = maxf(0.0, sec - 0.025)
		var tail_env: float = exp(-tail_t * 3.8) * (1.0 - exp(-sec * 60.0))
		lp = lerpf(lp, white, 0.36)
		var rustle: float = (white - lp) * tail_env * 0.56

		var combined: float = pop_body + crack + rustle
		buf[i] = _soft_clip(combined * 1.15)

	# 4. Crisp scattered individual confetti paper flicks
	var flick_count: int = 38
	for _k in range(flick_count):
		var delay_sec: float = rng.randf_range(0.035, 0.78)
		var start_idx: int = int(delay_sec * float(SAMPLE_RATE))
		var f_len: int = rng.randi_range(int(SAMPLE_RATE * 0.008), int(SAMPLE_RATE * 0.024))
		var decay_global: float = exp(-(delay_sec - 0.035) * 2.5)
		var amp: float = rng.randf_range(0.10, 0.28) * decay_global
		var flick_lp: float = 0.0

		for j in range(f_len):
			var idx: int = start_idx + j
			if idx >= n:
				break
			var ft: float = float(j) / float(maxi(1, f_len))
			var env: float = sin(PI * ft)
			var w: float = rng.randf() * 2.0 - 1.0
			flick_lp = lerpf(flick_lp, w, 0.45)
			buf[idx] += (w - flick_lp) * env * amp

	_apply_edge_fades(buf, int(SAMPLE_RATE * 0.001), fade_out_samples)
	_normalize(buf, 0.96)
	return _make_wav(buf, false)


# --- Footstep Surface Synthesizers ---

static func _synth_step_dirt(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n: int = int(SAMPLE_RATE * 0.105)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	var hp_lp: float = 0.0
	var phase: float = 0.0

	for i in range(n):
		var sec: float = float(i) / float(SAMPLE_RATE)
		var white: float = rng.randf() * 2.0 - 1.0

		# Soft earthy heel thump
		var freq: float = lerpf(108.0, 52.0, minf(1.0, sec * 18.0))
		phase += TAU * freq / float(SAMPLE_RATE)
		var thump: float = sin(phase) * exp(-sec * 34.0) * 0.62

		# Granular soil/grit crunch (mid-band noise)
		lp = lerpf(lp, white, 0.42)
		hp_lp = lerpf(hp_lp, lp, 0.08)
		var granule: float = 0.65 + 0.35 * sin(TAU * 95.0 * sec + 0.5)
		var crunch: float = (lp - hp_lp) * exp(-sec * 24.0) * granule * 0.78

		buf[i] = thump + crunch

	return buf


static func _synth_step_stone(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n: int = int(SAMPLE_RATE * 0.085)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	var thud_phase: float = 0.0

	for i in range(n):
		var sec: float = float(i) / float(SAMPLE_RATE)
		var white: float = rng.randf() * 2.0 - 1.0

		# Tight low rock impact
		var thud_freq: float = lerpf(145.0, 65.0, minf(1.0, sec * 28.0))
		thud_phase += TAU * thud_freq / float(SAMPLE_RATE)
		var thud: float = sin(thud_phase) * exp(-sec * 52.0) * 0.52

		# Hard crisp mineral tap resonances
		var tap1: float = sin(TAU * 1460.0 * sec) * exp(-sec * 160.0) * 0.38
		var tap2: float = sin(TAU * 2880.0 * sec) * exp(-sec * 220.0) * 0.24

		# Sharp pebble click + brief grit tail
		lp = lerpf(lp, white, 0.28)
		var click: float = (white - lp) * exp(-sec * 95.0) * 0.90
		var grit: float = white * exp(-sec * 36.0) * 0.22

		buf[i] = thud + tap1 + tap2 + click + grit

	return buf


static func _synth_step_wood(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n: int = int(SAMPLE_RATE * 0.115)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	var body_phase: float = 0.0

	for i in range(n):
		var sec: float = float(i) / float(SAMPLE_RATE)
		var white: float = rng.randf() * 2.0 - 1.0

		# Hollow wooden plank resonance
		var body_freq: float = lerpf(192.0, 156.0, minf(1.0, sec * 14.0))
		body_phase += TAU * body_freq / float(SAMPLE_RATE)
		var body: float = sin(body_phase) * exp(-sec * 28.0) * 0.72
		var overtone: float = sin(TAU * 338.0 * sec) * exp(-sec * 42.0) * 0.38
		var knock: float = sin(TAU * 920.0 * sec) * exp(-sec * 95.0) * 0.26

		# Short crisp boot-sole contact tap
		lp = lerpf(lp, white, 0.35)
		var tap: float = lp * exp(-sec * 82.0) * 0.38

		buf[i] = body + overtone + knock + tap

	return buf


static func _synth_step_snow(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n: int = int(SAMPLE_RATE * 0.155)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	var hp_lp: float = 0.0
	var thud_phase: float = 0.0

	for i in range(n):
		var sec: float = float(i) / float(SAMPLE_RATE)
		var t: float = float(i) / float(n)
		var white: float = rng.randf() * 2.0 - 1.0

		# Muffled soft deep boot compression
		var freq: float = lerpf(84.0, 42.0, t)
		thud_phase += TAU * freq / float(SAMPLE_RATE)
		var thud: float = sin(thud_phase) * exp(-sec * 22.0) * 0.34

		# Powdery crunch envelope (builds slightly as snow compacts, then releases)
		var crunch_env: float = sin(PI * pow(t, 0.72)) * (0.7 + 0.3 * sin(TAU * 42.0 * sec))
		lp = lerpf(lp, white, 0.68)
		hp_lp = lerpf(hp_lp, lp, 0.26)
		var crunch: float = (lp - hp_lp) * crunch_env * 0.92

		# Subtle icy high-frequency squeak whisper
		var squeak_freq: float = lerpf(2150.0, 2650.0, t)
		var squeak: float = sin(TAU * squeak_freq * sec) * sin(PI * t) * 0.045

		buf[i] = thud + crunch + squeak

	# Add tiny icy crystal crackle bursts
	for _c in range(12):
		var idx0: int = rng.randi_range(int(n * 0.08), int(n * 0.78))
		var c_len: int = rng.randi_range(16, 48)
		var c_amp: float = rng.randf_range(0.08, 0.22)
		for j in range(c_len):
			var idx: int = idx0 + j
			if idx >= n:
				break
			var env: float = 1.0 - float(j) / float(c_len)
			buf[idx] += (rng.randf() * 2.0 - 1.0) * env * c_amp

	return buf


# --- Shared DSP Utilities ---

static func _make_wav(samples: PackedFloat32Array, looping: bool = false) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false

	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: float = clampf(samples[i], -1.0, 1.0)
		var s: int = int(roundf(v * 32767.0))
		data.encode_s16(i * 2, s)
	wav.data = data

	if looping:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	else:
		wav.loop_mode = AudioStreamWAV.LOOP_DISABLED

	return wav


static func _crossfade_loop(raw: PackedFloat32Array, loop_len: int, fade_len: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(loop_len)
	for i in range(loop_len):
		if i < fade_len:
			var t: float = float(i) / float(maxi(1, fade_len))
			var fade_in: float = sin(t * PI * 0.5)
			var fade_out: float = cos(t * PI * 0.5)
			out[i] = raw[i] * fade_in + raw[loop_len + i] * fade_out
		else:
			out[i] = raw[i]
	return out


static func _apply_edge_fades(buf: PackedFloat32Array, fade_in: int, fade_out: int) -> void:
	var n: int = buf.size()
	var fi: int = mini(fade_in, n / 2)
	var fo: int = mini(fade_out, n / 2)
	for i in range(fi):
		buf[i] *= float(i) / float(maxi(1, fi))
	for i in range(fo):
		var idx: int = n - 1 - i
		buf[idx] *= float(i) / float(maxi(1, fo))


static func _normalize(buf: PackedFloat32Array, target_peak: float) -> void:
	var peak: float = 0.0
	for i in range(buf.size()):
		var a: float = absf(buf[i])
		if a > peak:
			peak = a
	if peak > 0.0001:
		var scale: float = target_peak / peak
		for i in range(buf.size()):
			buf[i] *= scale


static func _soft_clip(x: float) -> float:
	# Smooth saturating soft-clipper for punch without harsh digital clipping
	var ax: float = absf(x)
	return x / (1.0 + ax * 0.45)
