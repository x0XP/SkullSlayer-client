extends Node



const REACH: = 14
const FULL: = 2.0
const MAX_GAIN: = 0.42
const SCAN_EVERY: = 0.25
const FADE_SPEED: = 0.5

var main: Node3D
var _audio: AudioStreamPlayer
var _scan: = 0.0
var _want: = 0.0
var _gain: = 0.0


func setup(owner_main: Node3D) -> void :
	main = owner_main
	var one: AudioStreamWAV = main.sfx.stream("c_water_1")
	if one == null:
		return
	var s: AudioStreamWAV = one.duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = s.data.size() / (4 if s.stereo else 2) - 1
	_audio = AudioStreamPlayer.new()
	_audio.stream = s
	add_child(_audio)



static func level_at(distance: float) -> float:
	var t: = clampf((REACH - distance) / (REACH - FULL), 0.0, 1.0)
	return t * t


func _process(delta: float) -> void :
	if _audio == null:
		return
	_scan -= delta
	if _scan <= 0.0:
		_scan = SCAN_EVERY
		_want = 0.0
		if main.player != null and main.world_pack != null and not (main.menu != null and main.menu.visible):
			var d: float = main.world_pack.water_distance(int(main.player.pos.x), int( - main.player.pos.y), main.player.level, REACH)
			_want = level_at(d) * MAX_GAIN
	_gain = move_toward(_gain, _want, FADE_SPEED * delta)
	var g: float = _gain * float(main.sfx.volume) * float(main.sfx.ambience)
	if g < 0.002:
		if _audio.playing:
			_audio.stop()
		return
	if not _audio.playing:
		_audio.play(randf() * (_audio.stream as AudioStreamWAV).get_length())
	_audio.volume_db = linear_to_db(g)
