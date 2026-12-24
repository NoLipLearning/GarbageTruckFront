# NET: local-only
class_name SliceSound
extends Node3D
## Every sound in the game. All samples are original, made by tools/assets/make_sounds.py.

const LOOPS: Array[String] = ["engine", "hydraulic", "beeper", "city", "scrape"]

var truck: FrontLoader
var _loops: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _streams: Dictionary = {}


func _ready() -> void:
	for sound: String in LOOPS:
		var player := AudioStreamPlayer.new()
		player.stream = _stream(sound)
		player.volume_db = -80.0
		add_child(player)
		player.play()
		_loops[sound] = player
	for i in 14:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_pool.append(player)


func _stream(sound: String) -> AudioStreamWAV:
	if not _streams.has(sound):
		var wav: AudioStreamWAV = load("res://assets/slice/audio/%s.wav" % sound)
		if sound in LOOPS:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(wav.get_length() * wav.mix_rate)
		_streams[sound] = wav
	return _streams[sound]


func play(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	var player := _pool[_next]
	_next = (_next + 1) % _pool.size()
	player.stream = _stream(sound)
	player.volume_db = volume_db
	player.pitch_scale = pitch * randf_range(0.95, 1.05)
	player.play()


func _process(delta: float) -> void:
	if truck == null:
		return
	var smooth := 1.0 - exp(-10.0 * delta)
	_set_loop("engine", -9.0 + truck.engine_load * 5.0, 0.7 + truck.engine_load * 0.95, smooth)
	var moving := clampf(absf(truck.arm.speed), 0.0, 1.6)
	var strain := truck.load_on_forks() / 900.0
	_set_loop("hydraulic", linear_to_db(clampf(moving * 0.55, 0.0001, 1.0)) - 2.0, 0.75 + moving * 0.5 - strain * 0.18, smooth)
	_set_loop("beeper", -15.0 if truck.input_throttle < 0.0 and truck.forward_speed < -0.2 else -80.0, 1.0, 1.0)
	_set_loop("scrape", linear_to_db(maxf(0.0001, truck.scrape)) - 5.0, 0.75 + truck.scrape * 0.5, smooth)
	_set_loop("city", -24.0, 1.0, 1.0)


func _set_loop(sound: String, volume_db: float, pitch: float, smooth: float) -> void:
	var player: AudioStreamPlayer = _loops[sound]
	player.volume_db = lerpf(player.volume_db, volume_db, smooth)
	player.pitch_scale = lerpf(player.pitch_scale, pitch, smooth)
