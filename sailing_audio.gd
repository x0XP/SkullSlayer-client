extends Node






const MAX_GAIN: = 0.42
const FADE_SPEED: = 1.4
const WIND: = [2186, 2187]
const WIND_EVERY: = 2.0
const WIND_GAIN: = 0.5
const FULL_SPEED: = 4.0
const STILL_WATER: = 0.6

var main: Node3D
var _audio: AudioStreamPlayer
var _aboard: = false
var _gain: = 0.0
var _speed: = 0.0
var _target_speed: = 0.0
var _wind: Array[AudioStreamPlayer] = []
var _wind_streams: Array = []
var _wind_clock: = 0.0
var _wind_next: = 0


func _ready() -> void :
	var one: AudioStreamWAV = main.sfx.stream("c_boat_water")
	if one != null:
		var loop: AudioStreamWAV = one.duplicate()
		loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		loop.loop_begin = 0
		loop.loop_end = loop.data.size() / (4 if loop.stereo else 2) - 1
		_audio = AudioStreamPlayer.new()
		_audio.stream = loop
		add_child(_audio)
	for id in WIND:
		var stream: AudioStream = main.sfx.stream(id)
		if stream != null:
			_wind_streams.append(stream)
	for i in 2:
		var player: = AudioStreamPlayer.new()
		add_child(player)
		_wind.append(player)


func on_sailing(message: Dictionary) -> void :
	_aboard = int(message.get("on", 0)) == 1
	_target_speed = absf(float(message.get("speed", 0.0))) if int(message.get("driving", 0)) == 1 else 0.0
	if not _aboard:
		_gain = 0.0
		_speed = 0.0
		_target_speed = 0.0
		if _audio != null:
			_audio.stop()
		for player in _wind:
			player.stop()


func _process(delta: float) -> void :
	if not _aboard:
		return
	_gain = move_toward(_gain, MAX_GAIN, FADE_SPEED * delta)
	_speed = lerpf(_speed, _target_speed, 1.0 - exp(-2.0 * delta))
	var pace: = clampf(_speed / FULL_SPEED, 0.0, 1.0)
	var level: = float(main.sfx.volume) * float(main.sfx.ambience)
	if _audio != null:
		var gain: float = _gain * (STILL_WATER + (1.0 - STILL_WATER) * pace) * level
		_audio.volume_db = linear_to_db(gain) if gain > 0.0001 else -80.0
		if not _audio.playing:
			_audio.play()
	if _wind_streams.is_empty():
		return
	var wind: float = WIND_GAIN * pace * level
	for player in _wind:
		player.volume_db = linear_to_db(wind) if wind > 0.0001 else -80.0
	_wind_clock -= delta
	if _wind_clock <= 0.0 and wind > 0.0001:
		_wind_clock = WIND_EVERY
		var player: AudioStreamPlayer = _wind[_wind_next % 2]
		player.stream = _wind_streams[_wind_next % _wind_streams.size()]
		player.play()
		_wind_next += 1
