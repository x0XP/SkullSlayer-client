extends Control























const AssetPath: = preload("res://asset_path.gd")
const BG_WINDOW: = Color("1c1b1a")
const BG_SLOT: = Color("171614")
const CRIMSON: = Color("9e1c1f")
const CODE: = "SkullSlayer.pck"
const FIRST: = ["base.pck", "assets_ui.pck"]
const FONTS: = "res://assets/ui/fonts/"
const CODE_NEEDS_APK: = "This update needs a newer Skull Slayer app. Download the new APK and install it over this one."
const TAP_FOR_APK: = " Tap to download it."
const ASK_MB: = 50
const SPARE: = 50000000
const DIR: = "user://packs/"
const INDEX: = "user://packs/index.json"
const PARALLEL: = 3
const TRIES: = 5
const RETRY_WAIT: = 2.0
const STALL: = 30.0
const BAR: = Vector2(400, 36)

var _base: = ""
var _index: = {}
var _manifest: = {}
var _queue: Array = []
var _slots: Array = []
var _tries: = {}
var _total: = 0
var _done: = 0
var _mounted: = {}
var _font: FontFile
var _failed: = false
var _playing: = false
var _asking: = false
var _need_app: = false
var _poll: = 0.0
var _back: ColorRect
var _title: Label
var _rim: ColorRect
var _well: ColorRect
var _fill: ColorRect
var _pct: Label


func _ready() -> void :
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_back = _rect(BG_WINDOW)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.add_theme_color_override("font_color", Color.WHITE)
	add_child(_title)
	_rim = _rect(Color.BLACK)
	_well = _rect(BG_SLOT)
	_fill = _rect(CRIMSON)
	_pct = Label.new()
	_pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pct.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pct.add_theme_color_override("font_color", Color.WHITE)
	add_child(_pct)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_base = _arg("--update-url", _read("res://update.txt")).trim_suffix("/")
	if _base == "":
		_play()
		return
	DirAccess.make_dir_recursive_absolute(DIR)
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(INDEX)) if FileAccess.file_exists(INDEX) else null
	_index = data if data is Dictionary else {}
	for name: String in FIRST:
		if _index.has(name):
			_mount(name)
	_check()


func _rect(c: Color) -> ColorRect:
	var r: = ColorRect.new()
	r.color = c
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


func _arg(key: String, fallback: String) -> String:
	var cli: = OS.get_cmdline_user_args()
	var i: = cli.find(key)
	return cli[i + 1] if i >= 0 and i + 1 < cli.size() else fallback


func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path).strip_edges() if FileAccess.file_exists(path) else ""



func _check() -> void :
	_failed = false
	_say("Checking the game files...")
	var http: = HTTPRequest.new()
	http.timeout = 20.0
	add_child(http)
	http.request_completed.connect(_on_manifest.bind(http))
	var source: = _arg("--update-source", _read("res://android_source.txt"))
	var url: = "%s/channels/%s/%s.json?t=%d" % [_base, _arg("--update-channel", _read("res://channel.txt")), source if source != "" else "android", int(Time.get_unix_time_from_system())]
	if http.request(url) != OK:
		_on_manifest(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray(), http)


func _on_manifest(result: int, code: int, _h: PackedStringArray, body: PackedByteArray, http: HTTPRequest) -> void :
	http.queue_free()
	var data: Variant = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and code == 200 else null
	if data is Dictionary and preload("res://update_verify.gd").check(data, preload("res://update_key.gd").PUBLIC_KEY_PEM) != "":
		print("[update] manifest refused: ", preload("res://update_verify.gd").check(data, preload("res://update_key.gd").PUBLIC_KEY_PEM))
		data = null
	if not (data is Dictionary) or not (data.get("files") is Dictionary):
		if _have_all_from_before():
			_play()
		else:
			_fail("The game's download server can't be reached (%s). Check the connection, then tap to try again." % (
				"HTTP %d" % code if result == HTTPRequest.RESULT_SUCCESS else "no connection"))
		return
	_manifest = {}
	var live: bool = data["files"].has(CODE)
	var own_code: = _read("res://own_code.txt") != ""
	var want_shell: = str(data.get("android_shell", ""))
	var have_shell: = _read("res://android_shell.txt")
	if live and not own_code and want_shell != "" and have_shell != "" and want_shell != have_shell:
		print("[update] the release needs app shell %s, this APK is %s" % [want_shell, have_shell])
		_needs_app()
		return
	for rel: String in data["files"]:
		if (rel == CODE and not own_code) or (rel.begins_with("packs/") and rel.ends_with(".pck") and not (live and rel.begins_with("packs/assets_music"))):
			_manifest[rel.get_file()] = data["files"][rel]
	var keep: = {}
	_queue.clear()
	_total = 0
	_done = 0
	for name: String in _manifest:
		var f: Dictionary = _manifest[name]
		keep[name] = true
		var ok: bool = _index.get(name, "") == str(f["sha256"]) and FileAccess.file_exists(DIR + name)\
		and _size(DIR + name) == int(f["size"])
		if not ok:
			_index.erase(name)
			if name in FIRST:
				_queue.push_front(name)
			else:
				_queue.append(name)
			_total += int(f["size"])
	for name in DirAccess.get_files_at(DIR):
		if not keep.has(name) and name != "index.json":
			DirAccess.remove_absolute(DIR + name)
			_index.erase(name)
	_save_index()
	if _queue.is_empty():
		_play()
		return
	var room: = _space_left()
	var need: = _space_needed()
	if room >= 0 and room < need:
		_fail("The game files don't fit: about %d MB of free space is needed. Free some space, then tap to try again." % (need / 1000000))
		return
	if _total >= ASK_MB * 1000000 and _metered() == 1 and OS.has_feature("android"):
		_asking = true
		_poll = 0.0
		_say("This update is about %d MB and you're on mobile data. Connect to Wi-Fi to start it, or tap to download it now." % (_total / 1000000))
		return
	_start()



func _start() -> void :
	_asking = false
	DisplayServer.screen_set_keep_on(true)
	for i in PARALLEL:
		var h: = HTTPRequest.new()
		h.timeout = 0.0
		h.use_threads = true
		h.download_chunk_size = 1 << 20
		add_child(h)
		var slot: = {"http": h, "name": "", "seen": 0, "since": 0.0}
		h.request_completed.connect(_on_pack.bind(slot))
		_slots.append(slot)
		_next(slot)



static func _metered() -> int:
	if not Engine.has_singleton("AndroidRuntime"):
		return -1
	var rt: Variant = Engine.get_singleton("AndroidRuntime")
	var ctx: Variant = rt.getApplicationContext()
	var cm: Variant = ctx.getSystemService("connectivity") if ctx != null else null
	var m: Variant = cm.isActiveNetworkMetered() if cm != null else null
	return -1 if typeof(m) != TYPE_BOOL else (1 if m else 0)



func _space_left() -> int:
	var d: = DirAccess.open(DIR)
	return d.get_space_left() if d != null else -1



func _space_needed() -> int:
	var grow: = 0
	var biggest: = 0
	for name: String in _queue:
		var bytes: = int(_manifest[name]["size"])
		grow += bytes - maxi(0, _size(DIR + name))
		biggest = maxi(biggest, bytes)
	return maxi(grow, 0) + biggest * PARALLEL + SPARE



func _needs_app() -> void :
	_fail(CODE_NEEDS_APK + (TAP_FOR_APK if _read("res://apk_url.txt") != "" else ""))
	_need_app = true


func _have_all_from_before() -> bool:
	return not _index.is_empty() and _index.keys().all( func(n): return FileAccess.file_exists(DIR + String(n)))


func _size(path: String) -> int:
	var f: = FileAccess.open(path, FileAccess.READ)
	return f.get_length() if f != null else -1


func _next(slot: Dictionary) -> void :
	slot["name"] = ""
	if _failed or _queue.is_empty():
		if _slots.all( func(s): return s["name"] == "") and not _failed:
			_play()
		return
	var name: String = _queue.pop_front()
	slot["name"] = name
	slot["seen"] = 0
	slot["since"] = Time.get_ticks_msec() / 1000.0
	var h: HTTPRequest = slot["http"]
	h.download_file = DIR + name + ".part"
	if h.request("%s/files/%s" % [_base, _manifest[name]["sha256"]]) != OK:
		_on_pack(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray(), slot)


func _on_pack(result: int, code: int, _h: PackedStringArray, _body: PackedByteArray, slot: Dictionary) -> void :
	var name: String = slot["name"]
	if name == "":
		return
	var want: Dictionary = _manifest[name]
	var part: = DIR + name + ".part"
	if result == HTTPRequest.RESULT_SUCCESS and code == 200 and _size(part) == int(want["size"]) and _sha256(part) == str(want["sha256"]):
		DirAccess.remove_absolute(DIR + name)
		DirAccess.rename_absolute(part, DIR + name)
		_index[name] = str(want["sha256"])
		_save_index()
		_done += int(want["size"])
		if name in FIRST:
			_mounted.erase(name)
			_mount(name)
		_next(slot)
		return
	DirAccess.remove_absolute(part)
	_tries[name] = int(_tries.get(name, 0)) + 1
	if _tries[name] < TRIES:
		await get_tree().create_timer(RETRY_WAIT * pow(2.0, _tries[name] - 1)).timeout
		if _failed or not is_instance_valid(slot["http"]) or slot["name"] != name:
			return
		_queue.push_front(name)
		_next(slot)
		return
	slot["name"] = ""
	if result == HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR or result == HTTPRequest.RESULT_DOWNLOAD_FILE_CANT_OPEN:
		_fail("The game files don't fit: about %d MB of free space is needed. Free some space, then tap to try again." % (_total / 1000000))
	else:
		_fail("A download failed (%s). Check the connection, then tap to try again." % ("HTTP %d" % code if code != 0 else "no connection"))


static func _sha256(path: String) -> String:
	var f: = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var ctx: = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	while f.get_position() < f.get_length():
		ctx.update(f.get_buffer(1 << 20))
	return ctx.finish().hex_encode()


func _save_index() -> void :
	var f: = FileAccess.open(INDEX, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_index))


func _mount(name: String) -> void :
	if _mounted.has(name):
		return
	_mounted[name] = ProjectSettings.load_resource_pack(DIR + name)
	if name in FIRST and _font == null and FileAccess.file_exists(FONTS + "p12.fnt"):
		_style()



func _style() -> void :
	_font = FontFile.new()
	_font.load_bitmap_font(FONTS + "p12.fnt")
	_font.allow_system_fallback = false
	_font.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_ENABLED
	_layout()


func _set_font(l: Label, px: int) -> void :
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_shadow_color", Color.BLACK)
	l.add_theme_constant_override("shadow_offset_x", maxi(1, px / 16))
	l.add_theme_constant_override("shadow_offset_y", maxi(1, px / 16))
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST



static func _fits(path: String) -> bool:
	var f: = FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "GDPC":
		return false
	f.get_32()
	var v: = Engine.get_version_info()
	return f.get_32() == int(v["major"]) and f.get_32() == int(v["minor"])


func _fail(why: String) -> void :
	_failed = true
	_need_app = false
	_asking = false
	for s in _slots:
		(s["http"] as HTTPRequest).cancel_request()
		s["name"] = ""
	_say(why)


func _gui_input(event: InputEvent) -> void :
	if not ((event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed):
		return
	if _asking:
		_start()
		return
	if _need_app:
		var link: = _read("res://apk_url.txt")
		if link != "":
			OS.shell_open(link)
			return
	if _failed:
		for s in _slots:
			(s["http"] as HTTPRequest).queue_free()
		_slots.clear()
		_tries.clear()
		_check()


func _say(text: String) -> void :
	_title.text = text


func _process(delta: float) -> void :
	if _asking:
		_poll += delta
		if _poll >= 2.0:
			_poll = 0.0
			if _metered() == 0:
				_start()
	if _total <= 0 or _failed or _asking:
		_fill.size.x = 0.0
		_pct.text = ""
		return
	var now: = _done
	var t: = Time.get_ticks_msec() / 1000.0
	for s in _slots:
		if s["name"] != "":
			var got: = (s["http"] as HTTPRequest).get_downloaded_bytes()
			if got != int(s["seen"]):
				s["seen"] = got
				s["since"] = t
			elif t - float(s["since"]) > STALL + RETRY_WAIT * pow(2.0, TRIES - 1):
				(s["http"] as HTTPRequest).cancel_request()
				_on_pack(HTTPRequest.RESULT_TIMEOUT, 0, PackedStringArray(), PackedByteArray(), s)
				continue
			now += got
	_fill.size.x = _well.size.x * clampf(float(now) / float(_total), 0.0, 1.0)
	_pct.text = "%d / %d MB" % [now / 1000000, _total / 1000000]
	if _queue.size() + _slots.filter( func(s): return s["name"] != "").size() > 0:
		_say("Downloading the game files - please wait. (About %d MB: Wi-Fi is best.)" % (_total / 1000000))


func _play() -> void :
	if _playing:
		return
	DisplayServer.screen_set_keep_on(false)
	if _base != "":
		var names: Array = (_manifest if not _manifest.is_empty() else _index).keys()
		if names.has(CODE) and not _fits(DIR + CODE):
			_needs_app()
			return
		AssetPath.packed = true
		names.sort()
		for last: String in ["patch.pck", CODE]:
			if names.has(last):
				names.erase(last)
				names.append(last)
		for name: String in names:
			_mount(name)
			if not _mounted[name]:
				_mounted.erase(name)
				DirAccess.remove_absolute(DIR + name)
				_index.erase(name)
				_save_index()
				_fail("A game file could not be read. Tap to download it again.")
				return
	_playing = true
	_say("Loading - please wait.")
	if OS.get_cmdline_user_args().has("--boot-quit"):
		print("BOOT downloaded %d MB, mounted %d packs (%d ok), failed %s" % [_done / 1000000, _mounted.size(), 
			_mounted.values().count(true), _failed])
		get_tree().quit()
		return
	get_tree().change_scene_to_file.call_deferred("res://main.tscn")


func _layout() -> void :
	var vp: = get_viewport().get_visible_rect().size
	var k: = vp.y / 1080.0
	_back.position = Vector2.ZERO
	_back.size = vp
	var px: = 16 * maxi(1, int(round(k)))
	if _font != null:
		_set_font(_title, px)
		_set_font(_pct, px)
	var text_h: = float(px) if _font != null else 24.0 * k
	var bar: = Vector2(maxf(BAR.x * k, text_h * 10.0), maxf(BAR.y * k, text_h + 8.0)).round()
	bar.x = minf(bar.x, vp.x - 32.0)
	var title_h: = (float(px) if _font != null else 28.0 * k) * 3.8
	var top: = roundf((vp.y - title_h - 12.0 - bar.y) * 0.5)
	_title.position = Vector2(vp.x * 0.15, top)
	_title.size = Vector2(vp.x * 0.7, title_h)
	_title.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	var at: = Vector2(roundf((vp.x - bar.x) * 0.5), top + title_h + 12.0)
	_rim.position = at - Vector2(2, 2)
	_rim.size = bar + Vector2(4, 4)
	_well.position = at
	_well.size = bar
	_fill.position = at
	_fill.size.y = bar.y
	_pct.position = at
	_pct.size = bar
