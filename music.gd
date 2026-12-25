extends Node












signal track_changed(name: String)

const TABLE_PATH: = "res://music_areas.json"
const MAP_PATH: = "res://music_map.json"
const INDEX_PATH: = "res://assets/music/tracks.json"
const FADE_OUT: = 1.6
const FADE_IN: = 1.2
const GAIN_DB: = -4.0

var volume: = 0.5
var muted: = OS.has_feature("web")
var silent: = false
var auto: = true
var shuffle: = false
var _bag: Array = []
var table: = {}
var music_map: = {}
var _grids: = {}
var files: = {}
var now: = ""
var area: = ""
var _scene: = ""
var _scene_once: = false
var _list: Array = []
var _players: Array = []
var _gain: = [0.0, 0.0]
var _fade: = [0.0, 0.0]
var _cur: = 0
var _rng: = RandomNumberGenerator.new()
var _web_fetch: HTTPRequest
var _web_names: = {}
var _web_want: = ""


func _ready() -> void :
	_rng.randomize()
	var f: = FileAccess.open(TABLE_PATH, FileAccess.READ)
	if f != null:
		var t = JSON.parse_string(f.get_as_text())
		if typeof(t) == TYPE_DICTIONARY:
			table = t
	var mf: = FileAccess.open(MAP_PATH, FileAccess.READ)
	if mf != null:
		var m = JSON.parse_string(mf.get_as_text())
		if typeof(m) == TYPE_DICTIONARY:
			music_map = m
	var path: = preload("res://asset_path.gd").of(INDEX_PATH)
	if FileAccess.file_exists(path):
		var t = JSON.parse_string(FileAccess.get_file_as_string(path))
		if typeof(t) == TYPE_DICTIONARY:
			files = t
	for i in 2:
		var p: = AudioStreamPlayer.new()
		p.volume_db = -80.0
		if OS.has_feature("web"):


			p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		p.finished.connect(_on_finished.bind(i))
		add_child(p)
		_players.append(p)



func track_names() -> Array:
	var names: = files.keys()
	names.sort()
	return names




func update(ctx: Dictionary) -> void :
	if not auto:
		return
	var key: = ""
	var list: Array = []
	var bosses: Dictionary = table.get("bosses", {})
	if bool(ctx.get("menu", false)):
		_scene = ""
		key = "menu"
		list = _area("menu")
	if list.is_empty() and _scene != "":
		key = _scene
		list = [_scene]
	if list.is_empty() and str(ctx.get("boss", "")) != "":
		key = "boss: " + str(ctx["boss"])
		list = _rendered(bosses.get(str(ctx["boss"]).to_lower(), []))
	for flag in ["cave:fight_caves", "ring:arena", "skull:skull_arena", "hub:hub"]:
		if not list.is_empty():
			break
		var parts: = (flag as String).split(":")
		if bool(ctx.get(parts[0], false)):
			key = parts[1]
			list = _area(parts[1])
	if list.is_empty() and ctx.has("east"):
		var e: = float(ctx["east"])
		var n: = float(ctx["north"])
		for group in ["places", "map", "towns", "floors"]:
			if group == "map" or group == "floors":
				var mapped: = _map_area(int(floor(e)), int(floor(n)), int(ctx.get("level", 0)), group == "floors")
				if mapped >= 0:
					var ml: = _rendered(music_map["areas"][mapped])
					if not ml.is_empty():
						key = _map_name(ml)
						list = ml
						break
				continue
			for p in table.get(group, []):
				var box: Array = p.get("box", [])
				if box.size() == 4 and e >= float(box[0]) and n >= float(box[1]) and e <= float(box[2]) + 1.0 and n <= float(box[3]) + 1.0:
					var l: Array = _area(str(p["area"])) if p.has("area") else _rendered(p.get("tracks", []))
					if not l.is_empty():
						key = str(p.get("name", ""))
						list = l
						break
			if not list.is_empty():
				break
	if list.is_empty() and str(ctx.get("boss", "")) != "":
		key = "boss: " + str(ctx["boss"])
		list = _rendered(bosses.get("_default", []))
	if list.is_empty() and bool(ctx.get("dungeon", false)):
		key = "dungeon"
		list = _area("dungeon")
	if list.is_empty():
		key = "default"
		list = _area("default")
	if key == area and list == _list:
		return
	area = key
	_list = list
	if list.is_empty():
		_stop()
	elif not list.has(now):
		_play(list[_rng.randi() % list.size()])
	else:
		track_changed.emit(now)




func scene(msg: Dictionary) -> void :
	var midi: = int(msg.get("midi", 0))
	_scene = ""
	_scene_once = int(msg.get("once", 0)) == 1
	if midi <= 0 or (_scene_once and not auto):
		return
	for n in files:
		if int((files[n] as Dictionary).get("midi", -1)) == midi:
			_scene = str(n)



func play_manual(name: String) -> void :
	auto = false
	area = "shuffle" if shuffle else "manual"
	_list = [name]
	_play(name)


func set_auto(on: bool) -> void :
	auto = on
	if on:
		area = ""
		_list = []


func set_shuffle(on: bool) -> void :
	if on == shuffle:
		return
	shuffle = on
	_bag = []
	if on:
		auto = false
		area = "shuffle"
		_play(_next_shuffled())
	elif not auto:
		area = "manual"
		_list = [now]



func skip() -> void :
	if shuffle:
		_play(_next_shuffled())
	elif auto:
		var choices: = _list.duplicate()
		choices.erase(now)
		if choices.is_empty():
			choices = files.keys()
			choices.erase(now)
		if not choices.is_empty():
			_play(choices[_rng.randi() % choices.size()])
	else:
		var names: = track_names()
		if not names.is_empty():
			var next: = str(names[(names.find(now) + 1) % names.size()])
			_list = [next]
			_play(next)


func _next_shuffled() -> String:
	if _bag.is_empty():
		_bag = files.keys()
		if _bag.size() > 1:
			_bag.erase(now)
		_bag.shuffle()
	return "" if _bag.is_empty() else str(_bag.pop_back())


func set_volume(v: float) -> void :
	volume = clampf(v, 0.0, 1.0)
	_apply_gain()


func set_muted(on: bool) -> void :
	muted = on
	_apply_gain()



func _map_name(list: Array) -> String:
	var hint: = str((files.get(list[0], {}) as Dictionary).get("hint", ""))
	if hint.begins_with("in ") and hint.ends_with("."):
		return hint.substr(3, hint.length() - 4)
	return str(list[0])




func _map_area(x: int, y: int, plane: int, any_floor: = false) -> int:
	if music_map.is_empty():
		return -1
	var region: = ((x >> 6) << 8) | (y >> 6)
	var tile: = ((y & 63) << 6) | (x & 63)
	var a: = _grid_at(plane, region, tile)
	for p in ([0, 1, 2, 3] if any_floor else [0]):
		if a < 0 and plane != p:
			a = _grid_at(p, region, tile)
	return a if a < (music_map["areas"] as Array).size() else -1


func _grid_at(plane: int, region: int, tile: int) -> int:
	var k: = (plane << 16) | region
	if not _grids.has(k):
		var runs = (music_map.get("tiles", {}) as Dictionary).get(str(plane), {}).get(str(region))
		var grid = null
		if runs != null:
			var g: = PackedInt32Array()
			g.resize(4096)
			g.fill(-1)
			var at: = 0
			for run in String(runs).split(","):
				var parts: = run.split("*")
				var length: = 1 if parts.size() < 2 else int(parts[1])
				if parts[0] != "-":
					for i in range(at, mini(at + length, 4096)):
						g[i] = int(parts[0])
				at += length
			grid = g
		_grids[k] = grid
	var gr = _grids[k]
	return -1 if gr == null else int(gr[tile])


func _area(name: String) -> Array:
	return _rendered(table.get("areas", {}).get(name, []))


func _rendered(names: Array) -> Array:
	var out: Array = []
	for n in names:
		if files.has(str(n)) and not out.has(str(n)):
			out.append(str(n))
	return out


func _play(name: String) -> void :
	var info: Dictionary = files.get(name, {})
	var path: = preload("res://asset_path.gd").of("res://assets/music/%s" % str(info.get("file", "")))
	if OS.has_feature("web") and not info.is_empty() and not FileAccess.file_exists(path):
		_web_play(name, str(info.get("file", "")))
		return
	if info.is_empty() or not FileAccess.file_exists(path):
		return
	var s: = AudioStreamOggVorbis.load_from_file(path)
	if s == null:
		return
	_start(name, s)



func _start(name: String, s: AudioStreamOggVorbis) -> void :
	s.loop = false

	_fade[_cur] = -1.0 / FADE_OUT
	_cur = 1 - _cur
	var p: AudioStreamPlayer = _players[_cur]
	p.stream = s
	_gain[_cur] = 0.0
	_fade[_cur] = 1.0 / FADE_IN
	_apply_gain()
	p.play()
	now = name
	track_changed.emit(now)




func _web_play(name: String, file: String) -> void :
	_web_want = name
	if _web_names.is_empty():
		var f: = FileAccess.open("res://assets/music/web_urls.json", FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text()) if f != null else null
		_web_names = d if d is Dictionary else {"": ""}
	if _web_fetch == null:
		_web_fetch = HTTPRequest.new()
		add_child(_web_fetch)
	_web_fetch.cancel_request()
	_web_fetch.request("%s/music/%s" % [str(JavaScriptBridge.eval("new URL('.', document.baseURI).href.slice(0, -1)")), str(_web_names.get(file, file)).uri_encode()])
	var r = await _web_fetch.request_completed
	if _web_want != name or r[0] != HTTPRequest.RESULT_SUCCESS or r[1] != 200:
		return
	var s: = AudioStreamOggVorbis.load_from_buffer(r[3])
	if s != null:
		_start(name, s)


func _stop() -> void :
	_fade[_cur] = -1.0 / FADE_OUT
	now = ""
	track_changed.emit(now)



func _on_finished(i: int) -> void :
	if i != _cur or now == "":
		return
	if shuffle:
		_play(_next_shuffled())
		return
	if _scene_once and now == _scene:
		_scene = ""
		now = ""
		return
	var choices: = _list.duplicate()
	if choices.size() > 1:
		choices.erase(now)
	if choices.is_empty():
		choices = [now]
	var next: String = choices[_rng.randi() % choices.size()]
	if next == now:
		_players[_cur].play()
	else:
		_play(next)


func _process(delta: float) -> void :
	var changed: = false
	for i in 2:
		if _fade[i] != 0.0:
			_gain[i] = clampf(_gain[i] + _fade[i] * delta, 0.0, 1.0)
			if _gain[i] <= 0.0 or _gain[i] >= 1.0:
				_fade[i] = 0.0
				if _gain[i] <= 0.0:
					(_players[i] as AudioStreamPlayer).stop()
			changed = true
	if changed:
		_apply_gain()


func _apply_gain() -> void :
	for i in 2:
		var g: float = 0.0 if muted or silent else _gain[i] * volume
		(_players[i] as AudioStreamPlayer).volume_db = linear_to_db(g) + GAIN_DB if g > 0.0001 else -80.0
