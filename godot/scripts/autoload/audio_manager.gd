extends Node

# Traditional Chinese Pentatonic scale (宫商角徵羽)
const SAMPLE_RATE: int = 22050

var sfx_muted: bool = false
var bgm_muted: bool = false
var haptics_enabled: bool = true

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _bgm_player: AudioStreamPlayer

func _ready() -> void:
	for _i in range(6):
		var p := AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		_players.append(p)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.volume_db = -17.0
	add_child(_bgm_player)

	_build_sfx_cache()
	_build_ambient_bgm()

func _build_sfx_cache() -> void:
	_streams["plant"] = _make_chord_wav([392.0, 523.25], 0.16, 0.04)
	_streams["water"] = _make_chord_wav([659.25, 783.99, 1046.5], 0.18, 0.045)
	_streams["harvest"] = _make_chord_wav([587.33, 880.0], 0.22, 0.05)
	_streams["coin"] = _make_chord_wav([880.0, 1174.66], 0.24, 0.06)
	_streams["cook"] = _make_chord_wav([523.25, 659.25, 783.99], 0.26, 0.05)
	_streams["radish"] = _make_chord_wav([783.99, 1046.5], 0.18, 0.05)
	_streams["level_up"] = _make_chord_wav([523.25, 659.25, 783.99, 880.0, 1046.5], 0.48, 0.07)
	_streams["click"] = _make_chord_wav([587.33], 0.08, 0.0)

func _make_chord_wav(freqs: Array[float], total_sec: float, stagger: float) -> AudioStreamWAV:
	var n_samples: int = int(total_sec * float(SAMPLE_RATE))
	var data := PackedByteArray()
	data.resize(n_samples * 2)
	for i in range(n_samples):
		var t: float = float(i) / float(SAMPLE_RATE)
		var mix: float = 0.0
		for idx in range(freqs.size()):
			var local_t: float = t - float(idx) * stagger
			if local_t >= 0.0:
				var env: float = exp(-local_t * 11.0) * minf(1.0, local_t * 120.0)
				var f: float = freqs[idx]
				mix += (sin(TAU * f * local_t) * 0.72 + sin(TAU * f * 2.0 * local_t) * 0.22) * env
		var sample_i16: int = clampi(int(mix * 9000.0), -32767, 32767)
		data[i * 2] = sample_i16 & 0xFF
		data[i * 2 + 1] = (sample_i16 >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav

func _build_ambient_bgm() -> void:
	# Gentle 12-second seamless pentatonic guzheng melody loop (D major pentatonic)
	const LOOP_SEC: float = 12.0
	const BGM_RATE: int = 11025
	var n_samples: int = int(LOOP_SEC * float(BGM_RATE))
	var data := PackedByteArray()
	data.resize(n_samples * 2)

	# Pastoral notes: [start_sec, freq_hz, amp]
	var notes: Array = [
		[0.0, 293.66, 0.55], [0.75, 440.00, 0.45], [1.5, 587.33, 0.50], [2.25, 659.25, 0.42],
		[3.0, 587.33, 0.48], [3.75, 440.00, 0.40], [4.5, 369.99, 0.48], [5.25, 440.00, 0.38],
		[6.0, 329.63, 0.52], [6.75, 440.00, 0.42], [7.5, 587.33, 0.48], [8.25, 739.99, 0.45],
		[9.0, 659.25, 0.48], [9.75, 587.33, 0.42], [10.5, 440.00, 0.46], [11.25, 369.99, 0.36]
	]

	for i in range(n_samples):
		var t: float = float(i) / float(BGM_RATE)
		# Soft warm pentatonic drone pad
		var pad: float = (sin(TAU * 146.83 * t) * 0.14 + sin(TAU * 220.0 * t) * 0.09) * (0.7 + 0.3 * sin(TAU * t / LOOP_SEC))
		var pluck: float = 0.0
		for n in notes:
			var dt: float = t - float(n[0])
			if dt < 0.0:
				dt += LOOP_SEC # wrap tail smoothly across loop seam
			if dt >= 0.0 and dt < 2.2:
				var env: float = exp(-dt * 2.8) * minf(1.0, dt * 75.0)
				var f: float = float(n[1])
				pluck += (sin(TAU * f * dt) * 0.72 + sin(TAU * f * 2.0 * dt) * 0.20 + sin(TAU * f * 3.0 * dt) * 0.06) * env * float(n[2])
		var sample_i16: int = clampi(int((pad + pluck) * 6500.0), -32767, 32767)
		data[i * 2] = sample_i16 & 0xFF
		data[i * 2 + 1] = (sample_i16 >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = BGM_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n_samples
	wav.data = data
	_bgm_player.stream = wav
	if not bgm_muted:
		_bgm_player.play()

func toggle_sfx() -> bool:
	sfx_muted = not sfx_muted
	return sfx_muted

func toggle_bgm() -> bool:
	bgm_muted = not bgm_muted
	if bgm_muted:
		_bgm_player.stop()
	elif _bgm_player.stream != null:
		_bgm_player.play()
	return bgm_muted

func play(sfx_name: String) -> void:
	if sfx_muted or not _streams.has(sfx_name) or _players.is_empty():
		return
	var p: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = _streams[sfx_name]
	p.play()

func haptic(duration_ms: int = 16) -> void:
	if haptics_enabled:
		Input.vibrate_handheld(duration_ms)
