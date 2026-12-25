extends RefCounted







const MARK: = ""

const CODES: = {":)": "1f642", "=')": "1f602", "3:)": "1f920", "^_^": "1f60a", ":D": "1f601", "=D": "1f600", ";)": "1f609", "X-P": "1f61d", ":P": "1f61b", 
	"=P~": "1f60b", ">:D<": "1f917", ":>": "1f624", ":-?": "1f914", ":/": "1f615", "=|": "1f610", ":|": "1f611", ":-|": "1f612", ":(": "1f641", "=(": "2639", 
	":'(": "1f622", ":_(": "1f62d", ":$": "1f633", ":-#": "1f910", ">_<": "1f623", "8-)": "1f60e", "O:)": "1f607", ">:)": "1f608", ">:(": "1f621", ":-O": "1f62f", 
	":O": "1f62e", ":-@": "1f631", "X_X": "1f648", "\\:D/": "1f483", "(Ok)": "1f44c", "(Y)": "1f44d", "(N)": "1f44e", "<3": "2764", "</3": "1f494", "Zzz": "1f4a4", 
	"<><": "1f41f", ":3": "1f63a", "=3": "1f436", "V(;,;)V": "1f980", "--E": "1f374", "--(o)": "1f373", "@@@": "1f389", "O.O": "1f440", ";;": "1f4a6", "~@~": "1f4a9", 
	"(/\\)": "1f525", "(@.@)": "1f47d", "8=D": "1f346", "(^_^)/": "1f44b", "(*.*)": "1f60d", "M-)": "1f926", "V_V": "1f614", "<D~": "1f330", ":G": "1f98d", 
	"(n_n)": "1f97a", "Xd": "1f606", "--o": "1f944", "Dx": "1f629", ">==>": "1f680", ":O)": "1f921", "3:O": "1f42e", "(=)": "1f91d", "=:3": "1f430"}

static var _names: = {}
static var _custom: = {}
static var _loaded: = false
static var _tex: = {}


static func _load() -> void :
	if _loaded:
		return
	_loaded = true
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://assets/emoji/shortcodes.json")) if FileAccess.file_exists("res://assets/emoji/shortcodes.json") else null
	if raw is Dictionary:
		for name in raw:
			_names[":%s:" % str(name)] = str(raw[name])
	var custom = JSON.parse_string(FileAccess.get_file_as_string("res://emojis_custom.json")) if FileAccess.file_exists("res://emojis_custom.json") else null
	if custom is Dictionary:
		for name in custom:
			_custom[str(name)] = str(custom[name])



static func texture(key: String) -> Texture2D:
	if _tex.has(key):
		return _tex[key]
	_load()
	var full: = preload("res://asset_path.gd").of(_path(key))
	var t: Texture2D = ImageTexture.create_from_image(Image.load_from_file(full)) if FileAccess.file_exists(full) else null
	if t != null:
		t = _animated(full, t)
	_tex[key] = t
	return t


static func _path(key: String) -> String:
	if _custom.has(key):
		return str(_custom[key]) if str(_custom[key]).begins_with("res://") else "res://assets/ui/" + str(_custom[key])
	return "res://assets/emoji/%s.png" % key




static func _animated(full: String, still: Texture2D) -> Texture2D:
	var meta_path: = full.get_basename() + ".frames.json"
	var strip_path: = full.get_basename() + ".frames.png"
	if not FileAccess.file_exists(meta_path) or not FileAccess.file_exists(strip_path):
		return still
	var meta = JSON.parse_string(FileAccess.get_file_as_string(meta_path))
	var strip: = Image.load_from_file(strip_path)
	if not meta is Dictionary or strip == null or strip.get_height() <= 0:
		return still
	var delays: Array = meta.get("delays", [])
	var side: = strip.get_height()
	var n: = mini(mini(delays.size(), strip.get_width() / side), AnimatedTexture.MAX_FRAMES)
	if n < 2:
		return still
	var anim: = AnimatedTexture.new()
	anim.frames = n
	for i in n:
		anim.set_frame_texture(i, ImageTexture.create_from_image(strip.get_region(Rect2i(i * side, 0, side, side))))
		anim.set_frame_duration(i, float(delays[i]))
	return anim



static func still_image(key: String) -> Image:
	var t: = texture(key)
	if t is AnimatedTexture:
		t = (t as AnimatedTexture).get_frame_texture(0)
	return t.get_image() if t != null else null



static func key_for(word: String) -> String:
	_load()
	var key: = ""
	if CODES.has(word):
		key = CODES[word]
	elif _custom.has(word):
		key = word
	elif _names.has(word):
		key = _names[word]
	return key if key != "" and texture(key) != null else ""





static func matches(part: String) -> Array:
	_load()
	part = part.to_lower()
	var first: = []
	var rest: = []
	var code: = RegEx.create_from_string("^:u[0-9a-f]{4}:$")
	for word: String in _custom.keys() + _names.keys().filter( func(n): return not _custom.has(n) and code.search(n) == null):
		var at: = word.to_lower().find(part, 1)
		if at > 0 and FileAccess.file_exists(preload("res://asset_path.gd").of(_path(word if _custom.has(word) else str(_names[word])))):
			(first if at == 1 else rest).append(word)
	var rank: = func(word: String) -> int: return 0 if word.to_lower() == ":%s:" % part else (1 if _custom.has(word) else 2)
	for list: Array in [first, rest]:
		list.sort_custom( func(a: String, b: String):
			var ra: int = rank.call(a)
			var rb: int = rank.call(b)
			return ra < rb if ra != rb else a.trim_suffix(":").to_lower() < b.trim_suffix(":").to_lower())
	return first + rest



static func mark(text: String) -> String:
	var words: = text.split(" ")
	var changed: = false
	for i in words.size():
		var key: = key_for(words[i])
		if key != "":
			words[i] = MARK + key + "|" + words[i] + MARK
			changed = true
	return " ".join(words) if changed else text



static func append(view: RichTextLabel, bb: String) -> void :
	if not bb.contains(MARK):
		view.append_text(bb)
		return
	var parts: = bb.split(MARK)
	for i in parts.size():
		if i % 2 == 0:
			if parts[i] != "":
				view.append_text(parts[i])
		else:
			var key: = parts[i].get_slice("|", 0)
			var t: = texture(key)
			if t != null:
				view.add_image(t, 16, 16)
			else:
				view.append_text(parts[i].get_slice("|", 1))
