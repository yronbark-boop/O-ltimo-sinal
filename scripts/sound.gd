extends Node
## Sons sintetizados em tempo de execução (sem arquivos externos): ambiente,
## passos, chaves e porta. Vozes continuam pendentes de gravação.

const RATE := 22050

var _ambient: AudioStreamPlayer
var _steps: Array[AudioStreamWAV] = []
var _step_player: AudioStreamPlayer
var _fx: AudioStreamPlayer
var _keys: AudioStreamWAV
var _door: AudioStreamWAV
var _locked: AudioStreamWAV

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 4:
		_steps.append(_step(rng))
	_keys = _jingle(rng)
	_door = _creak(rng)
	_locked = _knock()
	_ambient = _player(-14.0)
	_ambient.stream = _wind(rng)
	_step_player = _player(-9.0)
	_fx = _player(-6.0)
	_ambient.play()

func _player(volume: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.volume_db = volume
	add_child(p)
	return p

static func _wav(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = bytes
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = samples.size()
	return s

## Vento grave e um zumbido distante, em laço sem emenda.
func _wind(rng: RandomNumberGenerator) -> AudioStreamWAV:
	var n := RATE * 8
	var fade := RATE
	var raw := PackedFloat32Array()
	raw.resize(n + fade)
	var low := 0.0
	var lower := 0.0
	for i in n + fade:
		low += (rng.randf_range(-1, 1) - low) * 0.03
		lower += (low - lower) * 0.03
		var t := float(i) / RATE
		raw[i] = lower * (2.6 + 1.2 * sin(t * TAU / 8.0)) + sin(t * TAU * 55.0) * 0.035
	var out := raw.slice(0, n)
	for i in fade:
		var k := float(i) / fade
		out[i] = raw[i] * k + raw[n + i] * (1.0 - k)
	return _wav(out, true)

func _step(rng: RandomNumberGenerator) -> AudioStreamWAV:
	var n := int(RATE * 0.16)
	var s := PackedFloat32Array()
	s.resize(n)
	var low := 0.0
	var cut := rng.randf_range(0.10, 0.18)
	for i in n:
		var t := float(i) / RATE
		low += (rng.randf_range(-1, 1) - low) * cut
		s[i] = low * exp(-t * 34.0) * 1.6 + sin(t * TAU * 85.0) * exp(-t * 45.0) * 0.5
	return _wav(s)

func _jingle(rng: RandomNumberGenerator) -> AudioStreamWAV:
	var n := int(RATE * 0.7)
	var s := PackedFloat32Array()
	s.resize(n)
	for hit in 6:
		var start := int(RATE * (hit * 0.06 + rng.randf() * 0.03))
		var f := rng.randf_range(2300.0, 4200.0)
		for i in range(start, n):
			var t := float(i - start) / RATE
			s[i] += (sin(t * TAU * f) + 0.5 * sin(t * TAU * f * 1.47)) * exp(-t * 22.0) * 0.16
	return _wav(s)

func _creak(rng: RandomNumberGenerator) -> AudioStreamWAV:
	var n := int(RATE * 1.1)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += (95.0 + 55.0 * sin(t * 4.0) + rng.randf_range(-20, 20)) / RATE
		var env := sin(PI * float(i) / n)
		s[i] = (fmod(phase, 1.0) * 2.0 - 1.0) * env * env * 0.22
	return _wav(s)

func _knock() -> AudioStreamWAV:
	var n := int(RATE * 0.45)
	var s := PackedFloat32Array()
	s.resize(n)
	for start in [0, int(RATE * 0.17)]:
		for i in range(start, n):
			var t := float(i - start) / RATE
			s[i] += sin(t * TAU * 140.0) * exp(-t * 30.0) * 0.55
	return _wav(s)

func footstep(strength: float) -> void:
	_step_player.stream = _steps[randi() % _steps.size()]
	_step_player.pitch_scale = randf_range(0.92, 1.08)
	_step_player.volume_db = lerpf(-16.0, -7.0, strength)
	_step_player.play()

func play(what: String) -> void:
	_fx.stream = {"keys": _keys, "door": _door, "locked": _locked}[what]
	_fx.play()
