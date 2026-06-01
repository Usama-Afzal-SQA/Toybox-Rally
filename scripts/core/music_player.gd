extends Node

const SAMPLE_RATE := 22050

var _player: AudioStreamPlayer
var _current_id: String = ""
var _streams: Dictionary = {}

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = "Master"
	_player.volume_db = -11.0
	add_child(_player)
	_streams.menu = _make_loop([392.0, 523.25, 659.25, 523.25, 440.0, 587.33, 698.46, 587.33], 92.0, 0.18)
	_streams.race = _make_loop([261.63, 392.0, 523.25, 659.25, 783.99, 659.25, 523.25, 392.0], 146.0, 0.22)
	_streams.neon = _make_loop([329.63, 493.88, 659.25, 987.77, 739.99, 659.25, 493.88, 392.0], 158.0, 0.2)

func play_menu() -> void:
	_play("menu")

func play_race(track_id: String = "toybox_loop") -> void:
	_play("neon" if track_id == "neon_desk" else "race")

func stop() -> void:
	_current_id = ""
	_player.stop()

func _play(id: String) -> void:
	if _current_id == id:
		return
	_current_id = id
	_player.stream = _streams[id]
	_player.play()

func _make_loop(notes: Array[float], bpm: float, volume: float) -> AudioStreamWAV:
	var beat_seconds := 60.0 / bpm
	var total_seconds := beat_seconds * float(notes.size())
	var sample_count := int(SAMPLE_RATE * total_seconds)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	for i: int in sample_count:
		var t := float(i) / float(SAMPLE_RATE)
		var step := int(t / beat_seconds) % notes.size()
		var local := fmod(t, beat_seconds) / beat_seconds
		var env := minf(local * 8.0, 1.0) * maxf(1.0 - local * 0.72, 0.15)
		var lead := sin(TAU * notes[step] * t)
		var bass := sin(TAU * (notes[step] * 0.5) * t) * 0.55
		var pulse := 0.26 if fmod(t, beat_seconds * 0.5) < 0.035 else 0.0
		var sample := int((lead * 0.62 + bass * 0.38 + pulse) * volume * env * 32767.0)
		_write_i16(data, i * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = sample_count
	return stream

func _write_i16(data: PackedByteArray, offset: int, sample: int) -> void:
	var clamped := clampi(sample, -32768, 32767)
	if clamped < 0:
		clamped = 65536 + clamped
	data[offset] = clamped & 0xff
	data[offset + 1] = (clamped >> 8) & 0xff
