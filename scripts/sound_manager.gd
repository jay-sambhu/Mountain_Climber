extends Node

# 100% original procedurally generated AudioStreamWAV effects (zero copyright risk, web-friendly!)
const SAMPLE_RATE: int = 22050

var muted: bool = false

var _sfx_jump: AudioStreamWAV
var _sfx_step: AudioStreamWAV
var _sfx_checkpoint: AudioStreamWAV
var _sfx_respawn: AudioStreamWAV
var _sfx_click: AudioStreamWAV
var _sfx_victory: AudioStreamWAV
var _sfx_confetti: AudioStreamWAV

var _player_pool: Array[AudioStreamPlayer] = []
var _pool_index: int = 0


func _ready() -> void:
	# Small pool of AudioStreamPlayers so overlapping sounds never cut each other off
	for _i in range(6):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_player_pool.append(p)

	_sfx_jump = _gen_jump()
	_sfx_step = _gen_step()
	_sfx_checkpoint = _gen_checkpoint()
	_sfx_respawn = _gen_respawn()
	_sfx_click = _gen_click()
	_sfx_victory = _gen_victory()
	_sfx_confetti = _gen_confetti_bang()


func play_jump() -> void:
	_play(_sfx_jump, -8.0)


func play_step() -> void:
	_play(_sfx_step, -16.0, randf_range(0.88, 1.12))


func play_checkpoint() -> void:
	_play(_sfx_checkpoint, -5.0)


func play_respawn() -> void:
	_play(_sfx_respawn, -6.0)


func play_click() -> void:
	_play(_sfx_click, -10.0)


func play_victory() -> void:
	_play(_sfx_victory, -3.0)


func play_confetti_bang() -> void:
	# Extra punchy loud party-popper BANG!
	_play(_sfx_confetti, 2.0, randf_range(0.92, 1.08))


func toggle_mute() -> bool:
	muted = not muted
	return muted


func _play(stream: AudioStreamWAV, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	if muted or stream == null or _player_pool.is_empty():
		return
	var p: AudioStreamPlayer = _player_pool[_pool_index]
	_pool_index = (_pool_index + 1) % _player_pool.size()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch_scale
	p.play()


func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: float = clamp(samples[i], -1.0, 1.0)
		var s: int = int(v * 32767.0)
		data.encode_s16(i * 2, s)
	wav.data = data
	return wav


func _gen_jump() -> AudioStreamWAV:
	var dur: float = 0.16
	var n: int = int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerp(220.0, 560.0, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = (1.0 - t) * sin(min(1.0, t * 8.0) * PI * 0.5)
		buf[i] = sin(phase) * env * 0.65
	return _make_wav(buf)


func _gen_step() -> AudioStreamWAV:
	var dur: float = 0.065
	var n: int = int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(n)
		var env: float = exp(-t * 14.0)
		var noise: float = (randf() * 2.0 - 1.0) * 0.45
		var thump: float = sin(TAU * 95.0 * float(i) / float(SAMPLE_RATE)) * 0.55
		buf[i] = (noise + thump) * env * 0.7
	return _make_wav(buf)


func _gen_checkpoint() -> AudioStreamWAV:
	var dur: float = 0.42
	var n: int = int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var sec: float = float(i) / float(SAMPLE_RATE)
		var freq: float = 523.25 if sec < 0.14 else 659.25 # C5 -> E5
		var local_t: float = sec if sec < 0.14 else (sec - 0.14)
		var env: float = exp(-local_t * 7.5)
		buf[i] = (sin(TAU * freq * sec) * 0.65 + sin(TAU * freq * 2.0 * sec) * 0.2) * env
	return _make_wav(buf)


func _gen_respawn() -> AudioStreamWAV:
	var dur: float = 0.28
	var n: int = int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerp(240.0, 90.0, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = exp(-t * 5.0)
		buf[i] = sin(phase) * env * 0.75
	return _make_wav(buf)


func _gen_click() -> AudioStreamWAV:
	var dur: float = 0.045
	var n: int = int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(n)
		var env: float = exp(-t * 22.0)
		buf[i] = sin(TAU * 780.0 * float(i) / float(SAMPLE_RATE)) * env * 0.5
	return _make_wav(buf)


func _gen_victory() -> AudioStreamWAV:
	# Joyful C5 - E5 - G5 - C6 fanfare
	var notes: Array[float] = [523.25, 659.25, 783.99, 1046.5]
	var note_len: float = 0.13
	var total_dur: float = 0.85
	var n: int = int(SAMPLE_RATE * total_dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var sec: float = float(i) / float(SAMPLE_RATE)
		var idx: int = min(notes.size() - 1, int(sec / note_len))
		var freq: float = notes[idx]
		var local_t: float = sec - float(idx) * note_len
		var decay: float = 4.2 if idx == notes.size() - 1 else 6.5
		var env: float = exp(-local_t * decay)
		buf[i] = (sin(TAU * freq * sec) * 0.55 + sin(TAU * freq * 1.5 * sec) * 0.18) * env
	return _make_wav(buf)


func _gen_confetti_bang() -> AudioStreamWAV:
	# Punchy party-popper BANG + crisp fluttering paper/plastic confetti burst!
	var dur: float = 0.62
	var n: int = int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var sec: float = float(i) / float(SAMPLE_RATE)
		var white: float = randf() * 2.0 - 1.0
		# Sharp loud low-mid punch for the initial POP (0 -> 0.06s)
		var pop_env: float = exp(-sec * 42.0)
		var pop_tone: float = sin(TAU * lerp(260.0, 58.0, min(1.0, sec * 18.0)) * sec) * pop_env
		var crack: float = white * exp(-sec * 28.0) * 0.95
		# Airy paper/confetti flutter tail (0.04s -> 0.62s)
		var tail_env: float = exp(-max(0.0, sec - 0.03) * 5.2) * (1.0 - exp(-sec * 65.0))
		lp = lerp(lp, white, 0.35)
		var rustle: float = (white - lp) * tail_env * 0.68
		buf[i] = clamp(pop_tone * 0.95 + crack + rustle, -1.0, 1.0)
	return _make_wav(buf)
