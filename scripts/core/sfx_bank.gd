class_name SfxBank
extends Node

## Zero-asset procedural PCM AudioStreamWAV sound bank (single-threaded WebGL2 safe).

const SAMPLE_RATE: int = 22050

var muted: bool = false
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0


func _ready() -> void:
	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		_players.append(p)
	_build_bank()


func _build_bank() -> void:
	_streams["sword"] = _synth_tone(240.0, 90.0, 0.14, true, 0.45)
	_streams["bow"] = _synth_tone(560.0, 260.0, 0.11, false, 0.35)
	_streams["magic"] = _synth_tone(420.0, 840.0, 0.22, false, 0.38)
	_streams["heal"] = _synth_arpeggio([523.25, 659.25, 783.99], 0.24, 0.34)
	_streams["shield"] = _synth_tone(293.66, 440.0, 0.18, false, 0.36)
	_streams["hit"] = _synth_tone(140.0, 55.0, 0.12, true, 0.42)
	_streams["interrupt"] = _synth_arpeggio([620.0, 930.0], 0.18, 0.45)
	_streams["gambit_click"] = _synth_tone(640.0, 780.0, 0.06, false, 0.25)
	_streams["card_equip"] = _synth_arpeggio([440.0, 587.33], 0.14, 0.30)
	_streams["coin"] = _synth_arpeggio([880.0, 1174.66], 0.16, 0.30)
	_streams["victory"] = _synth_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.42, 0.40)
	_streams["defeat"] = _synth_arpeggio([392.0, 329.63, 261.63], 0.45, 0.38)


func play(sfx_name: String) -> void:
	if muted or _players.is_empty():
		return
	var stream: AudioStreamWAV = _streams.get(sfx_name, null)
	if stream == null:
		return
	var player: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = stream
	player.play()


func set_muted(val: bool) -> void:
	muted = val


func _synth_tone(freq_start: float, freq_end: float, dur: float, noise_mix: bool, amp: float) -> AudioStreamWAV:
	var n: int = maxi(64, int(SAMPLE_RATE * dur))
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase: float = 0.0
	var seed_state: int = 1337
	for i in range(n):
		var t: float = float(i) / float(n)
		var env: float = (1.0 - t) * (1.0 - t)
		var freq: float = lerpf(freq_start, freq_end, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var s: float = sin(phase)
		if noise_mix:
			seed_state = (seed_state * 1664525 + 1013904223) & 0x7FFFFFFF
			var rnd: float = (float(seed_state & 0xFFFF) / 32768.0) - 1.0
			s = s * 0.55 + rnd * 0.45
		var sample_i: int = clampi(int(round(s * env * amp * 32767.0)), -32767, 32767)
		data.encode_s16(i * 2, sample_i)
	return _wrap_wav(data)


func _synth_arpeggio(freqs: Array, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(64, int(SAMPLE_RATE * dur))
	var data := PackedByteArray()
	data.resize(n * 2)
	var seg_len: float = 1.0 / float(maxi(1, freqs.size()))
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var idx: int = mini(freqs.size() - 1, int(t / seg_len))
		var local_t: float = fmod(t, seg_len) / seg_len
		var env: float = (1.0 - local_t) * (1.0 - t * 0.4)
		var freq: float = float(freqs[idx])
		phase += TAU * freq / float(SAMPLE_RATE)
		var s: float = sin(phase) * 0.75 + sin(phase * 2.0) * 0.25
		var sample_i: int = clampi(int(round(s * env * amp * 32767.0)), -32767, 32767)
		data.encode_s16(i * 2, sample_i)
	return _wrap_wav(data)


func _wrap_wav(pcm_bytes: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm_bytes
	return wav
