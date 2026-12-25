extends Node




const FILE: = "res://assets/original/sounds/hub_wind.ogg"
const GAIN: = 1.23
const FADE_SPEED: = 0.35

var main: Node3D
var _audio: AudioStreamPlayer
var _gain: = 0.0


func setup(owner_main: Node3D) -> void :
	main = owner_main
	var path: = preload("res://asset_path.gd").of(FILE)
	if not FileAccess.file_exists(path):
		return
	var s: = AudioStreamOggVorbis.load_from_file(path)
	if s == null:
		return
	s.loop = true
	_audio = AudioStreamPlayer.new()
	_audio.stream = s
	add_child(_audio)


func _process(delta: float) -> void :
	if _audio == null:
		return
	var p: Node3D = main.player
	var here: bool = p != null and main.hub != null and main.hub.contains(p.pos.x, - p.pos.y) and not (main.menu != null and main.menu.visible)
	_gain = move_toward(_gain, GAIN if here else 0.0, FADE_SPEED * delta)
	var g: float = _gain * float(main.sfx.volume) * float(main.sfx.ambience)
	if g < 0.002:
		if _audio.playing:
			_audio.stop()
		return
	if not _audio.playing:
		_audio.play(randf() * _audio.stream.get_length())
	_audio.volume_db = linear_to_db(g)
