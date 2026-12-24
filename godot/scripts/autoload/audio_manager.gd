extends Node

# Pentatonic scale (宫商角徵羽: C5, D5, E5, G5, A5, C6, D6)
const PENTATONIC: Array[float] = [523.25, 587.33, 659.25, 783.99, 880.0, 1046.5, 1174.66]
const SAMPLE_RATE: int = 22050

var muted: bool = false
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0

func _ready() -> void:
	for _i in range(6):
		var p := AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		_players.append(p)
	_build_sfx_cache()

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
				# Soft guzheng-like fundamental + gentle 2nd harmonic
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

func toggle_mute() -> bool:
	muted = not muted
	return muted

func play(sfx_name: String) -> void:
	if muted or not _streams.has(sfx_name) or _players.is_empty():
		return
	var p: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = _streams[sfx_name]
	p.play()
