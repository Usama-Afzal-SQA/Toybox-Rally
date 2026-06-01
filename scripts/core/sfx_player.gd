extends Node

const SAMPLE_RATE := 22050

var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _streams: Dictionary = {}

func _ready() -> void:
	for i: int in range(8):
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		_players.append(player)
	_streams.pickup = _make_tone(880.0, 0.11, 0.48, 0.25)
	_streams.boost = _make_sweep(380.0, 940.0, 0.22, 0.44)
	_streams.shield = _make_tone(620.0, 0.18, 0.38, 0.32)
	_streams.hit = _make_sweep(260.0, 80.0, 0.2, 0.5)
	_streams.countdown = _make_tone(540.0, 0.08, 0.35, 0.24)

func play_pickup() -> void:
	_play(_streams.pickup)

func play_boost() -> void:
	_play(_streams.boost)

func play_shield() -> void:
	_play(_streams.shield)

func play_hit() -> void:
	_play(_streams.hit)

func play_countdown() -> void:
	_play(_streams.countdown)

func _play(stream: AudioStreamWAV) -> void:
	if _players.is_empty():
		return
	var player := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = stream
	player.pitch_scale = randf_range(0.96, 1.04)
	player.play()

func _make_tone(freq: float, duration: float, volume: float, decay: float) -> AudioStreamWAV:
	var sample_count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	for i: int in sample_count:
		var t := float(i) / float(SAMPLE_RATE)
		var env := maxf(1.0 - t / maxf(decay, 0.001), 0.0)
		var sample := int(sin(TAU * freq * t) * volume * env * 32767.0)
		_write_i16(data, i * 2, sample)
	return _wav(data)

func _make_sweep(start_freq: float, end_freq: float, duration: float, volume: float) -> AudioStreamWAV:
	var sample_count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var phase := 0.0
	for i: int in sample_count:
		var alpha := float(i) / float(maxi(sample_count - 1, 1))
		var freq := lerpf(start_freq, end_freq, alpha)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := sin(alpha * PI)
		var sample := int(sin(phase) * volume * env * 32767.0)
		_write_i16(data, i * 2, sample)
	return _wav(data)

func _write_i16(data: PackedByteArray, offset: int, sample: int) -> void:
	var clamped := clampi(sample, -32768, 32767)
	if clamped < 0:
		clamped = 65536 + clamped
	data[offset] = clamped & 0xff
	data[offset + 1] = (clamped >> 8) & 0xff

func _wav(data: PackedByteArray) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = data
	return stream
