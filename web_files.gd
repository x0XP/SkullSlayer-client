extends RefCounted








const RETRY_MS: = 3000
const KEEP: = 64 << 20
const JS: = "\r\nwindow.skullFiles = window.skullFiles || (() => {\r\n  const S = {net: 0, cache: 0, got: 0, bufs: {}, errs: {}, ready: []};\r\n  let cache = null;\r\n  S.fetchOne = (url, id) => {\r\n    (async () => {\r\n      try {\r\n        if (cache === null) { try { cache = self.caches ? await caches.open('skull-packs') : false; } catch (e) { cache = false; } }\r\n        let res = cache ? await cache.match(window.skullPacks?.cacheKey?.(url) || url) : null;\r\n        const hit = !!res;\r\n        if (!res) {\r\n          res = await fetch(url, {cache: 'no-store'});\r\n          if (!res.ok) throw new Error('HTTP ' + res.status);\r\n        }\r\n        const z = new Uint8Array(await res.arrayBuffer());\r\n        if (hit) S.cache += z.length;\r\n        else {\r\n          S.net += z.length;\r\n          if (cache) await cache.put(url, new Response(z.slice(), {headers: {'Content-Type': 'application/octet-stream'}})).catch(() => {});\r\n        }\r\n        // (a name ending in .z is zlib: tools/web_packs.py on_demand stores a file so when that shrinks it)\r\n        const buf = url.endsWith('.z') ? new Uint8Array(await new Response(new Blob([z]).stream().pipeThrough(new DecompressionStream('deflate'))).arrayBuffer()) : z;\r\n        S.got++;\r\n        S.bufs[id] = buf;\r\n      } catch (e) { S.errs[id] = String(e); }\r\n      S.ready.push(id);\r\n    })();\r\n  };\r\n  S.next = () => S.ready.length ? S.ready.shift() : '';\r\n  S.buf = (id) => { const b = S.bufs[id] || null; delete S.bufs[id]; return b; };\r\n  S.err = (id) => { const e = S.errs[id] || ''; delete S.errs[id]; return e; };\r\n  return S;\r\n})();\r\n"


































static var _base: = ""
static var _map: = {}
static var _here: = {}
static var _here_bytes: = 0
static var _asked: = {}
static var _failed: = {}
static var _js: JavaScriptObject
static var _later: = {}



static func setup(base: String, files: Dictionary) -> void :
	_base = base
	_map = files



static func urls() -> Array:
	var out: = []
	for rel in _map:
		out.append(_base + "/packs/" + str(_map[rel]))
	return out


static func _rel(path: String) -> String:
	var i: = path.rfind("/assets/")
	if i >= 0:
		return path.substr(i + 8)
	return path.substr(7) if path.begins_with("assets/") else path




static func want(path: String) -> String:
	var rel: = _rel(path)
	if not _map.has(rel):
		return ""
	_poll()
	if _here.has(rel):
		return "+"
	if not _asked.has(rel) and Time.get_ticks_msec() - int(_failed.get(rel, - RETRY_MS)) >= RETRY_MS:
		_fetch(rel)
	return "-"



static func take(path: String) -> PackedByteArray:
	var rel: = _rel(path)
	var out: PackedByteArray = _here.get(rel, PackedByteArray())
	_here_bytes -= out.size()
	_here.erase(rel)
	return out





static func picture(path: String, fix: = Callable()) -> ImageTexture:
	var w: = want(path)
	if w == "":
		return null
	if w == "+":
		var img: = _image(take(path), fix)
		return ImageTexture.create_from_image(img) if img != null else null
	var rel: = _rel(path)
	var tex: = ImageTexture.create_from_image(Image.create_empty(128, 128, false, Image.FORMAT_RGBA8))
	if _later.is_empty():
		Engine.get_main_loop().create_timer(0.1).timeout.connect( func(): _fill_later())
	if not _later.has(rel):
		_later[rel] = []
	_later[rel].append([tex, fix])
	return tex



static func _fill_later() -> void :
	for rel: String in _later.keys():
		if want("res://assets/" + rel) != "+":
			continue
		var bytes: = take("res://assets/" + rel)
		for e: Array in _later[rel]:
			var img: = _image(bytes, e[1])
			if img != null:
				(e[0] as ImageTexture).set_image(img)
		_later.erase(rel)
	if not _later.is_empty():
		Engine.get_main_loop().create_timer(0.1).timeout.connect( func(): _fill_later())


static func _image(bytes: PackedByteArray, fix: Callable) -> Image:
	var img: = Image.new()
	if bytes.is_empty() or img.load_png_from_buffer(bytes) != OK:
		return null
	return fix.call(img) if fix.is_valid() else img


static func _fetch(rel: String) -> void :
	if _js == null:
		JavaScriptBridge.eval(JS, true)
		_js = JavaScriptBridge.get_interface("skullFiles")
	_asked[rel] = true
	_js.fetchOne(_base + "/packs/" + str(_map[rel]), rel)



static func _poll() -> void :
	if _asked.is_empty() or _js == null:
		return
	while true:
		var rel: = str(_js.next())
		if rel == "":
			break
		_asked.erase(rel)
		var buf = _js.buf(rel)
		if buf == null:
			_failed[rel] = Time.get_ticks_msec()
			print("[files] %s: %s (asked again in %d s)" % [rel, str(_js.err(rel)), RETRY_MS / 1000])
			continue
		_failed.erase(rel)
		_here[rel] = JavaScriptBridge.js_buffer_to_packed_byte_array(buf)
		_here_bytes += (_here[rel] as PackedByteArray).size()
		while _here_bytes > KEEP and _here.size() > 1:
			take(_here.keys()[0])



static func counts() -> Dictionary:
	if _js == null:
		return {}
	return {"files": int(_js.got), "net": int(_js.net), "cache": int(_js.cache)}
