extends Node








const DIR: = "user://packs/"




const MEM_DIR: = "/tmp/packs/"


const JS_PACKS: = "\r\nwindow.skullPacks = window.skullPacks || (() => {\r\n  const S = {got: 0, net: 0, cache: 0};\r\n  async function read(res, size, own) {\r\n    const r = res.body.getReader();\r\n    let buf = new Uint8Array(size || (1 << 20)), n = 0;\r\n    for (;;) {\r\n      const {done, value} = await r.read();\r\n      if (done) break;\r\n      if (n + value.length > buf.length) { const b = new Uint8Array(Math.max(buf.length * 2, n + value.length)); b.set(buf.subarray(0, n)); buf = b; }\r\n      buf.set(value, n); n += value.length; S.got += value.length; own.n += value.length;\r\n    }\r\n    return n === buf.length ? buf : buf.slice(0, n);\r\n  }\r\n  async function inflate(u8) {\r\n    const st = new Blob([u8]).stream().pipeThrough(new DecompressionStream('deflate'));\r\n    return new Uint8Array(await new Response(st).arrayBuffer());\r\n  }\r\n  // The pack and on-demand filenames include content hashes. Keep using the\r\n  // existing cache entry when only the version directory changed.\r\n  const cached = new Map();\r\n  const assetName = url => url.slice(url.indexOf('/packs/'));\r\n  S.cacheKey = url => cached.get(assetName(url)) || url;\r\n  async function one(p, cache) {\r\n    const own = {n: 0};\r\n    const key = S.cacheKey(p.url);\r\n    try {\r\n      let res = cache ? await cache.match(key) : null;\r\n      const hit = !!res;\r\n      if (!res) {\r\n        res = await fetch(p.url, {cache: 'no-store'});\r\n        if (!res.ok) throw new Error('HTTP ' + res.status);\r\n      }\r\n      const z = await read(res, p.wire, own);\r\n      if (z.length !== p.wire) throw new Error('cut short');\r\n      if (hit) S.cache += z.length;\r\n      else {\r\n        S.net += z.length;\r\n        if (cache) await cache.put(p.url, new Response(z, {headers: {'Content-Type': 'application/octet-stream'}})).catch(() => {});\r\n      }\r\n      let out = z;\r\n      if (p.pieces) {\r\n        out = new Uint8Array(p.bytes);\r\n        let at = 0, o = 0;\r\n        for (const zs of p.pieces) {\r\n          const piece = await inflate(z.subarray(at, at + zs));\r\n          if (o + piece.length > out.length) throw new Error('too long');\r\n          out.set(piece, o); at += zs; o += piece.length;\r\n        }\r\n        if (o !== p.bytes) throw new Error('unzipped to the wrong size');\r\n      }\r\n      engine.rtenv.copyToFS(p.path, out.buffer);\r\n    } catch (e) {\r\n      S.got -= own.n;\r\n      cached.delete(assetName(p.url));\r\n      if (cache) await cache.delete(key).catch(() => {});\r\n      throw e;\r\n    }\r\n  }\r\n  S.fetchAll = (json, keepJson, cb) => {\r\n    const list = JSON.parse(json), keep = new Set(JSON.parse(keepJson).map(assetName));\r\n    (async () => {\r\n      let cache = null;\r\n      try { cache = self.caches ? await caches.open('skull-packs') : null; } catch (e) { cache = null; }\r\n      if (navigator.storage && navigator.storage.persist && navigator.userAgentData) navigator.storage.persist().catch(() => {});\r\n      if (cache) {\r\n        try {\r\n          for (const req of await cache.keys()) {\r\n            if (req.url.startsWith(location.origin + '/') && req.url.includes('/packs/')) {\r\n              cached.set(assetName(req.url), req.url);\r\n            }\r\n          }\r\n        } catch (e) { cache = null; }\r\n      }\r\n      let next = 0, failed = '';\r\n      async function worker() {\r\n        while (next < list.length && !failed) {\r\n          const p = list[next++];\r\n          for (let t = 0; ; t++) {\r\n            try { await one(p, cache); break; }\r\n            catch (e) { if (t >= 3) { failed = p.url.split('/').pop() + ': ' + e; break; } }\r\n          }\r\n        }\r\n      }\r\n      await Promise.all([worker(), worker(), worker()]);\r\n      if (!failed && cache) {\r\n        try { for (const req of await cache.keys()) if (!keep.has(assetName(req.url))) await cache.delete(req); } catch (e) {}\r\n      }\r\n      cb(!failed, failed);\r\n    })();\r\n  };\r\n  return S;\r\n})();\r\n"





























































































const CHUNK: = 8 * 1024 * 1024
const TRIES: = 4
const MAIN: = "res://main.tscn"
const UiStyle: = preload("res://ui_style.gd")
const BAR_RED: = Color("8c1111")
const HINT: = "The first visit downloads the game once. After that it starts straight away."
const FAN_NOTE: = "Skull Slayer is an unofficial, non-commercial fan project. It is not affiliated with or endorsed by Jagex Ltd."

var _base: = ""
var _packs: Array = []
var _mounted: = {}
var _total: = 0
var _done: = 0
var _http: HTTPRequest
var _ui: CanvasLayer
var _label: Label
var _bar: ProgressBar
var _retry: Button
var _failed: = false
var _hint: Label
var _note: Label
var _logo: TextureRect
var _box: VBoxContainer
var _art: = false
var _error: = ""
var _splash: = false

var marks: = {}
var net_bytes: = 0
var cache_bytes: = 0
var mounted_bytes: = 0
var notes: Array = []
var _js: JavaScriptObject
var _js_cb: JavaScriptObject
var _js_res: Array = []
var _js_got: = 0
signal _js_done
const SPLASH: = "res://branding/splash.png"


func _ready() -> void :
	name = "WebLoader"
	_mark("engine")
	_build_ui()
	_http = HTTPRequest.new()

	_http.accept_gzip = not OS.has_feature("web")
	_http.timeout = 60.0
	_http.download_chunk_size = CHUNK
	add_child(_http)
	_base = _page_address()
	var cli: = OS.get_cmdline_user_args()
	if cli.has("--packs") and cli.size() > cli.find("--packs") + 1:
		_base = cli[cli.find("--packs") + 1].trim_suffix("/")
	await _start()




func _build_ui() -> void :
	_art = FileAccess.file_exists("res://assets/ui/fonts/b12.fnt")
	_ui = CanvasLayer.new()
	add_child(_ui)
	var root: = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(root)
	var bg_tex: = _image(SPLASH)
	_splash = bg_tex != null
	if bg_tex == null:
		bg_tex = _image("res://assets/menu/background.jpg")
	if bg_tex != null:
		var bg: = TextureRect.new()
		bg.texture = bg_tex
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(bg)
	var shade: = ColorRect.new()
	shade.color = Color(0, 0, 0, 0.0 if _splash else 0.45) if bg_tex != null else Color(0.02, 0.03, 0.04)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	_box = VBoxContainer.new()
	_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(_box)
	_logo = TextureRect.new()
	_logo.texture = _image("res://assets/menu/logo_skull.png")
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_logo.visible = _logo.texture != null and not _splash
	_box.add_child(_logo)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_box.add_child(_bar)
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.clip_text = true
	_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_bar.add_child(_label)
	_hint = Label.new()
	_hint.text = HINT
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_box.add_child(_hint)
	_retry = Button.new()
	_retry.text = "Try again"
	_retry.visible = false
	_retry.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_retry.pressed.connect( func(): _failed = false)
	_box.add_child(_retry)
	_note = Label.new()
	_note.text = FAN_NOTE
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.visible = not _splash
	root.add_child(_note)
	get_viewport().size_changed.connect(_layout)
	_layout()



func _layout() -> void :
	if _ui == null:
		return
	var vs: = get_viewport().get_visible_rect().size
	var k: = vs.y / 1080.0
	var room: = maxf(vs.x - 32.0, 120.0)
	var lw: = minf(vs.y * 0.4 * 1000.0 / 715.0, room)
	_logo.custom_minimum_size = Vector2(lw, lw * 715.0 / 1000.0)
	var bw: = minf(maxf(vs.x * 0.45, 480.0), room)
	var style: = "subheading" if vs.x >= 1200.0 else "label"
	var px: = UiStyle.size_of(style, k)
	var line: = maxi(1, int(round(k))) * 2
	_bar.custom_minimum_size = Vector2(bw, round(px * 1.9))
	var back: = StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.8)
	back.border_color = BAR_RED
	back.set_border_width_all(line)
	var fill: = StyleBoxFlat.new()
	fill.bg_color = BAR_RED
	_bar.add_theme_stylebox_override("background", back)
	_bar.add_theme_stylebox_override("fill", fill)
	_hint.custom_minimum_size = Vector2(bw, 0)
	_box.add_theme_constant_override("separation", int(round(14.0 * maxf(k, 0.75))))
	if _splash:
		_box.alignment = BoxContainer.ALIGNMENT_BEGIN
		_box.offset_top = round(vs.y * 2.0 / 3.0 - _bar.custom_minimum_size.y / 2.0)
	_note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_note.offset_left = 16
	_note.offset_right = -16
	_note.offset_top = - px * 4.0
	_note.offset_bottom = - maxf(12.0, 16.0 * k)
	if _art:
		UiStyle.apply(_label, style, k)
		UiStyle.apply(_hint, style, k)
		UiStyle.apply(_note, "caption", k)
		UiStyle.apply(_retry, "label", k)
		for st in ["normal", "hover", "pressed", "focus"]:
			var sb: = StyleBoxFlat.new()
			sb.bg_color = UiStyle.BG_CARD_ON if st == "hover" else UiStyle.BG_CARD
			sb.border_color = UiStyle.EDGE_GOLD if st == "hover" else UiStyle.EDGE_STONE
			sb.set_border_width_all(line)
			sb.content_margin_left = px
			sb.content_margin_right = px
			sb.content_margin_top = px * 0.4
			sb.content_margin_bottom = px * 0.4
			_retry.add_theme_stylebox_override(st, sb)
		_retry.add_theme_color_override("font_color", UiStyle.TEXT)
		_retry.add_theme_color_override("font_hover_color", UiStyle.GOLD)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_hint.add_theme_color_override("font_color", UiStyle.ERROR if _error != "" else UiStyle.TEXT)
	_note.add_theme_color_override("font_color", UiStyle.MUTED)


func _image(path: String) -> Texture2D:
	if not FileAccess.file_exists(path):
		return null
	var img: = Image.load_from_file(preload("res://asset_path.gd").of(path))
	return ImageTexture.create_from_image(img) if img != null else null

func _page_address() -> String:
	return str(JavaScriptBridge.eval("new URL('.', document.baseURI).href.slice(0, -1)")) if OS.has_feature("web") else ""


func _start() -> void :
	DirAccess.make_dir_recursive_absolute(DIR)
	while not await _load_manifest():
		await _stall("Cannot reach the game files.")
	_clean()
	for p in _packs:
		if p.get("required", true):
			_total += _wire(p)
	if OS.has_feature("web"):
		var need: = _packs.filter( func(p): return p.get("required", true))
		while not await _web_fetch(need):
			await _stall("The download stopped.")
	else:
		for p in _packs:
			if p.get("required", true):
				var before: = _done
				while not await _fetch(p):
					_done = before
					await _stall("The download stopped.")

	preload("res://asset_path.gd").packed = true
	_label.text = "Starting..."
	_mark("files")
	await get_tree().process_frame

	var tree: = get_tree()
	var game: Node = (load(MAIN) as PackedScene).instantiate()
	tree.root.add_child(game)
	tree.current_scene = game
	_ui.queue_free()
	_ui = null
	_bar = null
	_label = null
	_hint = null
	set_process(false)
	for p in _packs:
		if not p.get("required", true):
			if OS.has_feature("web"):
				await _web_fetch([p])
			else:
				await _fetch(p)



func ensure(pack_name: String) -> bool:
	while not _mounted.has(pack_name):
		var known: = false
		for p in _packs:
			known = known or p["name"] == pack_name
		if not known:
			return false
		await get_tree().process_frame
	return true


func _stall(text: String) -> void :
	_failed = true
	if _error == "":
		_error = text
	_label.text = "Stopped"
	_hint.text = _error
	_layout()
	_retry.visible = true
	while _failed:
		await get_tree().process_frame
	_retry.visible = false
	_error = ""
	_hint.text = HINT
	_layout()


func _load_manifest() -> bool:
	_label.text = "Connecting..."
	_http.request(_base + "/packs/packs.json")
	var r = await _http.request_completed
	if r[0] != HTTPRequest.RESULT_SUCCESS or r[1] != 200:
		return false
	var d = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())
	if not d is Dictionary or not d.get("packs") is Array:
		return false
	_packs = d["packs"]
	if OS.has_feature("web") and d.get("files") is Dictionary:
		preload("res://web_files.gd").setup(_base, d["files"])
	return true



func _clean() -> void :
	var keep: = {}
	for p in _packs:
		if not OS.has_feature("web"):
			keep[p["file"]] = true
	for f in DirAccess.get_files_at(DIR):
		if not keep.has(f):
			DirAccess.remove_absolute(DIR + f)




func _web_fetch(list: Array) -> bool:
	if _js == null:
		JavaScriptBridge.eval(JS_PACKS, true)
		_js = JavaScriptBridge.get_interface("skullPacks")
		_js_cb = JavaScriptBridge.create_callback( func(args: Array):
			_js_res = args
			_js_done.emit())
	var want: Array = []
	for p in list:
		if not _mounted.has(p["name"]):
			want.append({"url": _url(p), "path": MEM_DIR + str(p["file"]), "bytes": int(p["bytes"]), "wire": _wire(p), 
				"pieces": p.get("pieces", null) if p.has("z") else null})
	if want.is_empty():
		return true
	var keep: Array = _packs.map( func(p): return _url(p)) + preload("res://web_files.gd").urls()
	_js_got = _done
	_js.fetchAll(JSON.stringify(want), JSON.stringify(keep), _js_cb)
	await _js_done
	_done = _js_got + int(_js.got)
	net_bytes = int(_js.net)
	cache_bytes = int(_js.cache)
	if _js_res.is_empty() or not bool(_js_res[0]):
		_error = "The download stopped (%s)." % (str(_js_res[1]) if _js_res.size() > 1 else "?")
		return false
	for p in list:
		if _mounted.has(p["name"]):
			continue
		var path: String = MEM_DIR + str(p["file"])
		if not ProjectSettings.load_resource_pack(path, false):
			_error = "A game file would not open (%s)." % p["file"]
			return false
		_mounted[p["name"]] = true
		mounted_bytes += int(p["bytes"])
		notes.append("pack %s mounted" % p["name"])
	return true



func _url(p: Dictionary) -> String:
	return _base + "/packs/" + str(p.get("z", p["file"]))



func _fetch(p: Dictionary) -> bool:
	var path: String = DIR + p["file"]
	var size: = int(p["bytes"])
	var counted: bool = p.get("required", true) and _ui != null
	if _mounted.has(p["name"]):
		return true
	if FileAccess.file_exists(path) and _size(path) == size:
		_done += _wire(p) if counted else 0
		cache_bytes += size
	else:




		var f: = FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			_error = "Your browser would not store the game files (a private window, or the disk is full)."
			return false
		var have: = 0
		if p.has("pieces"):

			var at: = 0
			var step: = int(p.get("chunk", CHUNK))
			for zsize in p["pieces"]:
				var zbody: = await _chunk(_base + "/packs/" + str(p["z"]), at, at + int(zsize) - 1)
				var body: = zbody.decompress(mini(step, size - have), FileAccess.COMPRESSION_DEFLATE) if not zbody.is_empty() else zbody
				if body.is_empty() or body.size() != mini(step, size - have):
					f.close()
					return false
				f.store_buffer(body)
				have += body.size()
				at += int(zsize)
				_done += int(zsize) if counted else 0
				net_bytes += int(zsize)
		while have < size:
			var last: = mini(have + CHUNK, size) - 1
			var body: = await _chunk(_base + "/packs/" + p["file"], have, last)
			if body.is_empty():
				f.close()
				return false
			f.store_buffer(body)
			have += body.size()
			_done += body.size() if counted else 0
			net_bytes += body.size()
		f.close()
	if not ProjectSettings.load_resource_pack(path, false):
		DirAccess.remove_absolute(path)
		return false
	_mounted[p["name"]] = true
	mounted_bytes += size
	notes.append("pack %s mounted" % p["name"])
	return true


func _mark(what: String) -> void :
	if OS.has_feature("web"):
		marks[what] = float(JavaScriptBridge.eval("performance.now()"))



func _wire(p: Dictionary) -> int:
	return int(p.get("zbytes", p["bytes"]))


func _size(path: String) -> int:
	if not FileAccess.file_exists(path):
		return 0
	var f: = FileAccess.open(path, FileAccess.READ)
	var n: = f.get_length() if f != null else 0
	return n


func _chunk(url: String, first: int, last: int) -> PackedByteArray:
	for _t in TRIES:
		_http.request(url, ["Range: bytes=%d-%d" % [first, last]])
		var r = await _http.request_completed
		var body: PackedByteArray = r[3]
		if r[0] == HTTPRequest.RESULT_SUCCESS and (r[1] == 206 or (r[1] == 200 and first == 0)) and body.size() == last - first + 1:
			return body
	return PackedByteArray()


func _process(_delta: float) -> void :
	if _bar == null or _total == 0:
		return
	var live: = maxi(0, _http.get_downloaded_bytes()) if _http.get_http_client_status() == HTTPClient.STATUS_BODY else 0
	var got: = _done + live
	if _js != null:
		got = _js_got + int(_js.got)
	_bar.max_value = _total
	_bar.value = got
	if not _failed:
		_label.text = "Loading game files - %d / %d MB" % [got / 1048576, _total / 1048576]
