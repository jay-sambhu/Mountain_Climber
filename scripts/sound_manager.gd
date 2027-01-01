extends Node

# 100% original mathematically synthesized DSP sounds via AudioSynth (zero copyright/AI audio risk!)
const SAMPLE_RATE: int = 22050

var muted: bool = false
var music_volume: float = 0.75
var sfx_volume: float = 1.0

var _sfx_jump: AudioStreamWAV
var _sfx_step_dirt: AudioStreamWAV
var _sfx_step_stone: AudioStreamWAV
var _sfx_step_snow: AudioStreamWAV
var _sfx_checkpoint: AudioStreamWAV
var _sfx_respawn: AudioStreamWAV
var _sfx_click: AudioStreamWAV
var _sfx_victory: AudioStreamWAV
var _sfx_confetti: AudioStreamWAV
var _amb_wind: AudioStreamWAV

var _player_pool: Array[AudioStreamPlayer] = []
var _pool_index: int = 0
var _wind_player: AudioStreamPlayer
var current_surface: String = "dirt"


func _ready() -> void:
	for _i in range(6):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_player_pool.append(p)

	var synth = load("res://scripts/assets/audio_synth.gd")
	_sfx_jump = _gen_jump()
	_sfx_step_dirt = synth.make_footstep_variant("dirt")
	_sfx_step_stone = synth.make_footstep_variant("stone")
	_sfx_step_snow = synth.make_footstep_variant("snow")
	_sfx_checkpoint = synth.make_temple_bell()
	_sfx_respawn = _gen_respawn()
	_sfx_click = _gen_click()
	_sfx_victory = _gen_victory()
	_sfx_confetti = synth.make_confetti_pop()
	_amb_wind = synth.make_mountain_wind(3.0)

	_wind_player = AudioStreamPlayer.new()
	_wind_player.stream = _amb_wind
	_wind_player.volume_db = _music_db()
	add_child(_wind_player)


func _music_db() -> float:
	if music_volume <= 0.001:
		return -80.0
	return -24.0 + linear_to_db(music_volume)


func _sfx_offset_db() -> float:
	if sfx_volume <= 0.001:
		return -80.0
	return linear_to_db(sfx_volume)


func set_music_volume(val: float) -> void:
	music_volume = clampf(val, 0.0, 1.0)
	if _wind_player != null:
		_wind_player.volume_db = _music_db()
		if music_volume <= 0.001 and _wind_player.playing:
			_wind_player.stop()
		elif music_volume > 0.001 and not muted:
			_ensure_wind_playing()


func set_sfx_volume(val: float) -> void:
	sfx_volume = clampf(val, 0.0, 1.0)


func _ensure_wind_playing() -> void:
	if not muted and music_volume > 0.001 and _wind_player != null and not _wind_player.playing:
		_wind_player.volume_db = _music_db()
		_wind_player.play()


func set_surface(surface: String) -> void:
	current_surface = surface


func play_jump() -> void:
	_ensure_wind_playing()
	_play(_sfx_jump, -8.0)


func play_step() -> void:
	var stream: AudioStreamWAV = _sfx_step_dirt
	if current_surface == "stone":
		stream = _sfx_step_stone
	elif current_surface == "snow":
		stream = _sfx_step_snow
	_play(stream, -14.0, randf_range(0.90, 1.12))


func play_checkpoint() -> void:
	_play(_sfx_checkpoint, -4.0)


func play_respawn() -> void:
	_play(_sfx_respawn, -6.0)


func play_click() -> void:
	_ensure_wind_playing()
	_play(_sfx_click, -10.0)


func play_victory() -> void:
	_play(_sfx_victory, -3.0)


func play_confetti_bang() -> void:
	_play(_sfx_confetti, -1.0, randf_range(0.94, 1.06))


func toggle_mute() -> bool:
	muted = not muted
	if _wind_player:
		if muted:
			_wind_player.stop()
		else:
			_ensure_wind_playing()
	return muted


func _play(stream: AudioStreamWAV, volume_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	if muted or sfx_volume <= 0.001 or stream == null or _player_pool.is_empty():
		return
	var p: AudioStreamPlayer = _player_pool[_pool_index]
	_pool_index = (_pool_index + 1) % _player_pool.size()
	p.stream = stream
	p.volume_db = volume_db + _sfx_offset_db()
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
		data.encode_s16(i * 2, int(v * 32767.0))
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
		buf[i] = sin(phase) * exp(-t * 5.0) * 0.75
	return _make_wav(buf)


func _gen_click() -> AudioStreamWAV:
	var dur: float = 0.045
	var n: int = int(SAMPLE_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(n)
		buf[i] = sin(TAU * 780.0 * float(i) / float(SAMPLE_RATE)) * exp(-t * 22.0) * 0.5
	return _make_wav(buf)


func _gen_victory() -> AudioStreamWAV:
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
