class_name Sfx
extends Node
## Small sounds computed at start, so no audio files or licences are needed.

const RATE := 22050
var enabled := true
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0

func _ready() -> void:
	_streams = {
		"chop": _make([180.0], 0.09, 0.6, 30.0),
		"mine": _make([920.0, 1370.0], 0.12, 0.05, 28.0),
		"pick": _make([520.0], 0.07, 0.15, 35.0),
		"hammer": _make([260.0], 0.08, 0.35, 40.0),
		"place": _make([130.0, 196.0], 0.22, 0.25, 14.0),
		"built": _chime([523.25, 659.25, 783.99], 0.11),
		"arrive": _chime([659.25, 987.77], 0.14),
		"night": _chime([392.0, 311.13, 261.63], 0.28),
		"dawn": _chime([392.0, 523.25, 659.25], 0.2),
		"won": _chime([523.25, 659.25, 783.99, 1046.5, 783.99, 1046.5], 0.18),
		"no": _make([150.0], 0.14, 0.0, 12.0),
		"tap": _make([700.0], 0.05, 0.0, 45.0),
	}
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		_players.append(p)

func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 30000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav

func _make(freqs: Array, length: float, noise: float, decay: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var out := PackedFloat32Array()
	out.resize(int(length * RATE))
	for i in out.size():
		var t := float(i) / RATE
		var v := 0.0
		for f in freqs:
			v += sin(TAU * f * t) / freqs.size()
		out[i] = (v * (1.0 - noise) + rng.randf_range(-1, 1) * noise) * exp(-decay * t) * 0.8
	return _wav(out)

func _chime(notes: Array, gap: float) -> AudioStreamWAV:
	var out := PackedFloat32Array()
	out.resize(int((notes.size() * gap + 0.4) * RATE))
	for n in notes.size():
		var start := int(n * gap * RATE)
		for i in range(start, out.size()):
			var t := float(i - start) / RATE
			out[i] += sin(TAU * notes[n] * t) * exp(-7.0 * t) * minf(1.0, t * 200.0) * 0.35
	return _wav(out)

func play(key: String, pitch := 1.0) -> void:
	if not enabled or _players.is_empty() or DisplayServer.get_name() == "headless":
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[key]
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.play()
