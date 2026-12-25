extends Node















const UiStyle: = preload("res://ui_style.gd")
const US: = preload("res://ui_scale.gd")
const Polished: = preload("res://polished_ui.gd")
const LoadingScreen: = preload("res://loading_screen.gd")
const ChunkAudit: = preload("res://chunk_audit.gd")
const HITCH_MS: = 50.0
const SUMMARY_EVERY: = 60.0
const BUCKETS: = 251
const ROUTE: = [
	["", 60.0], 
	["say /tele varrock", 45.0], 
	["say /tele ge", 45.0], 
	["say /tele lumbridge", 45.0], 
	["say /tele bastion", 30.0], 
]

static var marks: = {}
static var _notes: Array = []
static var _prev: Array = []

var main: Node
var _loader: Node
var _last_us: = 0
var _win: = PackedInt32Array()
var _all: = PackedInt32Array()
var _causes: = {}
var _worst: = 0.0
var _worst_cause: = ""
var _t: = 0.0
var _since: = 0.0
var _sec: = 0.0
var _samples: = 0
var _draws: = 0.0
var _draws_peak: = 0
var _objects: = 0.0
var _prims: = 0.0
var _proc_ms: = 0.0
var _phys_ms: = 0.0
var _nodes: = 0
var _tex: = 0
var _buf: = 0
var _mem: = {}
var _setup: = {}
var _route: = -1
var _route_t: = 0.0
var _cover: Node
var _cover_seen: = false
var _layer: CanvasLayer
var _box: PanelContainer
var _text: Label
var _k: = 0.0

var _t_phys: = 0
var _t_proc: = 0
var _t_draw0: = 0
var _t_draw1: = 0
var _glt: = false
var _gl_prev: = PackedFloat64Array([0, 0, 0, 0])



var _seg: = {}
var _seg_sum: = {}
var _seg_label: = ""
var _seg_t: = 0
var _split_sum: = {}
var _frames_n: = 0
var _mark_scan: = 0.0
var _detailed: = false
var _mark_scan_active: = false


class Mark extends Node:
	var diag: Node
	var target: WeakRef
	var label: = ""

	func _process(_d: float) -> void :
		diag._mark(label)



static func mark(what: String) -> void :
	if OS.has_feature("web") and not marks.has(what):
		marks[what] = float(JavaScriptBridge.eval("performance.now()"))



static func note(what: String) -> void :
	if _notes.size() < 8:
		_notes.append(what)


func _ready() -> void :
	name = "WebDiag"
	process_priority = 1000
	_win.resize(BUCKETS)
	_all.resize(BUCKETS)
	_last_us = Time.get_ticks_usec()
	_nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	_tex = int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))
	_buf = int(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED))
	get_tree().physics_frame.connect(_on_physics)
	_glt = bool(JavaScriptBridge.eval("!!window.__glt"))
	get_tree().process_frame.connect( func():
		_t_proc = Time.get_ticks_usec()
		_seg.clear()
		_seg_label = "queued calls" if _mark_scan_active else ""
		_seg_t = _t_proc)
	RenderingServer.frame_pre_draw.connect( func(): _t_draw0 = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect( func(): _t_draw1 = Time.get_ticks_usec())
	_detailed = _glt or bool(JavaScriptBridge.eval("new URLSearchParams(location.search).get('ticks') === '1' || !!document.querySelector(\"script[src$='__live.js']\")"))
	_setup = _read_setup()
	print("[webdiag] setup ", JSON.stringify(_setup))
	ChunkAudit.on = true
	if str(JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('route') || ''")) == "1":
		_route = -2


func _process(_delta: float) -> void :
	var now: = Time.get_ticks_usec()
	var ms: = (now - _last_us) / 1000.0
	var prev: = _last_us
	_last_us = now
	var dt: = ms / 1000.0
	_t += dt
	_since += dt
	_win[mini(int(ms), BUCKETS - 1)] += 1
	_all[mini(int(ms), BUCKETS - 1)] += 1
	var nodes: = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var tex: = int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))
	var buf: = int(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED))
	_from_loader()
	var gl: = _gl_delta()
	_mark("")
	var parts: = _split_parts(prev, now)
	_frames_n += 1
	for p in parts:
		_split_sum[p[0]] = int(_split_sum.get(p[0], 0)) + int(p[1])
	for k in _seg:
		_seg_sum[k] = int(_seg_sum.get(k, 0)) + int(_seg[k])
	if ms >= HITCH_MS:
		_timed()
		_hitch(ms, nodes - _nodes, tex - _tex, buf - _buf, _split_text(parts), gl)
	ChunkAudit.cost.clear()
	_prev = _notes.duplicate()
	_notes.clear()
	_nodes = nodes
	_tex = tex
	_buf = buf
	_watch_load()
	_mark_scan += dt
	if _mark_scan >= 2.0 and (_detailed or _route != -1 or (_box != null and _box.visible)):
		_mark_scan = 0.0
		_mark_scan_active = true
		_place_marks()
	_sec += dt
	if _sec >= 1.0:
		_sec = 0.0
		_sample()
		if _box != null and _box.visible:
			_show()
	if _since >= SUMMARY_EVERY:
		summary("minute")
	_play_route(dt)


func _on_physics() -> void :
	if _t_phys <= _last_us:
		_t_phys = Time.get_ticks_usec()





func _split_parts(prev: int, now: int) -> Array:
	var parts: = []
	var start: = _t_proc
	if _t_phys > prev and _t_phys < _t_proc:
		parts.append(["physics", _t_proc - _t_phys])
		start = _t_phys
	if _t_draw0 > prev and _t_draw1 >= _t_draw0 and _t_draw1 <= start:
		parts.append(["after", _t_draw0 - prev])
		parts.append(["drawing", _t_draw1 - _t_draw0])
		parts.append(["browser", start - _t_draw1])
	else:
		parts.append(["after + drawing + browser", start - prev])
	parts.append(["scripts", now - _t_proc])
	parts.sort_custom( func(a, b): return a[1] > b[1])
	return parts


func _split_text(parts: Array) -> String:
	return ", ".join(parts.filter( func(p): return p[1] >= 5000).map( func(p): return "%s %d" % [p[0], p[1] / 1000]))




func _timed() -> void :
	var ticks: = _seg.keys().filter( func(k): return int(_seg[k]) >= 20000)
	ticks.sort_custom( func(a, b): return int(_seg[a]) > int(_seg[b]))
	for i in range(mini(ticks.size(), 3) - 1, -1, -1):
		_notes.push_front("tick %s %d ms" % [ticks[i], int(_seg[ticks[i]]) / 1000])
	var ks: = ChunkAudit.cost.keys().filter( func(k): return int(ChunkAudit.cost[k]) >= 20000)
	ks.sort_custom( func(a, b): return int(ChunkAudit.cost[a]) > int(ChunkAudit.cost[b]))
	for i in range(mini(ks.size(), 3) - 1, -1, -1):
		_notes.push_front("%s %d ms" % [ks[i], int(ChunkAudit.cost[ks[i]]) / 1000])



func _mark(label: String) -> void :
	var now: = Time.get_ticks_usec()
	if _seg_label != "":
		_seg[_seg_label] = int(_seg.get(_seg_label, 0)) + now - _seg_t
	_seg_label = label
	_seg_t = now




func _place_marks() -> void :
	var parents: Array = [get_tree().root]
	if main != null:
		parents.append(main)
		for c in main.get_children():
			if c is CanvasLayer:
				parents.append(c)
	for p in parents:
		var kids: Array = p.get_children()
		for i in kids.size():
			var c: Node = kids[i]
			if c is Mark:
				var t = c.target.get_ref()
				if t == null or t.get_parent() != p or i + 1 >= kids.size() or kids[i + 1] != t:
					c.queue_free()
				continue
			if c == self or c.process_priority != 0:
				continue
			if i > 0 and kids[i - 1] is Mark and kids[i - 1].target.get_ref() == c:
				continue
			var m: = Mark.new()
			m.diag = self
			m.target = weakref(c)
			m.process_mode = Node.PROCESS_MODE_ALWAYS
			var scr = c.get_script()
			m.label = scr.resource_path.get_file() if scr != null and scr.resource_path != "" else str(c.name)
			if p == get_tree().root and c == main:
				m.label = "main.gd (own)"
			p.add_child(m)
			p.move_child(m, c.get_index())



func _gl_delta() -> String:
	if not _glt:
		return ""
	var v: = str(JavaScriptBridge.eval("[__glt.programs, __glt.wait_ms, __glt.draw_wait_ms, __glt.upload_mb].join(',')")).split_floats(",")
	if v.size() < 4:
		return ""
	var d: = PackedFloat64Array([v[0] - _gl_prev[0], v[1] - _gl_prev[1], v[2] - _gl_prev[2], v[3] - _gl_prev[3]])
	_gl_prev = PackedFloat64Array(v)
	if d[0] < 1 and d[1] < 5 and d[2] < 5:
		return ""
	var out: = "gl: %d shaders linked, %d ms waiting on compiles, %d ms on first draws, %d MB uploaded" % [int(d[0]), int(d[1]), int(d[2]), int(d[3])]
	if d[1] >= HITCH_MS:

		var slow: = str(JavaScriptBridge.eval("__glt.slowTake ? __glt.slowTake() : ''"))
		if slow != "":
			out += " [" + slow + "]"
	return out


func _hitch(ms: float, nodes: int, tex: int, buf: int, split: = "", gl: = "") -> void :
	var what: Array = _notes.duplicate()
	for n in _prev:
		what.append("drawn after " + str(n))
	if nodes > 100:
		what.append("nodes +%d" % nodes)
	if tex > 1 << 20:
		what.append("textures +%d MB" % (tex >> 20))
	if buf > 1 << 20:
		what.append("meshes +%d MB" % (buf >> 20))
	if gl != "":
		what.append(gl)
	var cause: = "unknown"
	if not what.is_empty():
		cause = str(what[0]).trim_prefix("drawn after ").get_slice(" ", 0)
	_causes[cause] = int(_causes.get(cause, 0)) + 1
	if ms > _worst:
		_worst = ms
		_worst_cause = ", ".join(what) if not what.is_empty() else "nothing known: likely a shader compiled on first sight"
	print("[hitch] %d ms%s: %s" % [int(ms), (" (" + split + ")") if split != "" else "", ", ".join(what) if not what.is_empty() else "nothing known (likely a shader compile)"])



func _from_loader() -> void :
	if _loader == null:
		_loader = get_tree().root.get_node_or_null("WebLoader")
		if _loader == null:
			return
		for k in _loader.marks:
			if not marks.has(k):
				marks[k] = _loader.marks[k]
		_loader.notes.clear()
	for n in _loader.notes:
		note(n)
	_loader.notes.clear()


func _loaded(key: String) -> int:
	return int(_loader.get(key)) if _loader != null else 0



func _watch_load() -> void :
	if main == null:
		return
	if not marks.has("login") and main.get("menu") != null and main.menu is CanvasItem and main.menu.visible:
		mark("login")
	if marks.has("in_game") or not main.get("online"):
		return
	if _cover == null:
		for c in main.get_children():
			if c.get_script() == LoadingScreen:
				_cover = c
	if _cover == null or (_cover_seen and not _cover.active):
		mark("in_game")
		if str(JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('probe') || ''")) == "1":
			_probe()
	_cover_seen = _cover_seen or (_cover != null and _cover.active)




func _probe() -> void :
	var path: String = preload("res://asset_path.gd").of("res://assets/world/lib.pack")
	var rid: = RenderingServer.mesh_create()
	var here: = [_probe_files(path, 200), _probe_rs(rid, 200)]
	var th: = Thread.new()
	th.start( func(): return [_probe_files(path, 200), _probe_rs(rid, 200)])
	while th.is_alive():
		await get_tree().process_frame
	var there: Array = th.wait_to_finish()
	RenderingServer.free_rid(rid)
	print("[probe] 200 library reads: page's thread %.1f ms, a worker %.1f ms; 200 RenderingServer answers: page's thread %.1f ms, a worker %.1f ms" % [here[0], there[0], here[1], there[1]])


static func _probe_files(path: String, n: int) -> float:
	var t: = Time.get_ticks_usec()
	for i in n:
		var f: = FileAccess.open(path, FileAccess.READ)
		if f == null:
			return -1.0
		f.get_buffer(4)
		f.get_32()
		FileAccess.get_modified_time(path)
		f.seek(4096 + i * 8192)
		f.get_buffer(2048)
	return (Time.get_ticks_usec() - t) / 1000.0


static func _probe_rs(rid: RID, n: int) -> float:
	var t: = Time.get_ticks_usec()
	for i in n:
		RenderingServer.mesh_get_surface_count(rid)
	return (Time.get_ticks_usec() - t) / 1000.0


func _sample() -> void :
	_samples += 1
	var d: = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_draws += d
	_draws_peak = maxi(_draws_peak, d)
	_objects += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
	_prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	_proc_ms += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	_phys_ms += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var crash_zone: = 0
	if main != null and main.get("online") and main.get("player") != null:
		var tile: = Vector2i(int(floor(main.player.pos.x)), int(floor( - main.player.pos.y)))
		crash_zone = 2 if Rect2i(2258, 4054, 28, 24).has_point(tile) else 1
	var marker: = "window.skullCrashSample?.(%d,%d);" % [crash_zone, _tex]
	var js = JavaScriptBridge.eval("(function(){" + marker + "var m=performance.memory;var w=0;try{w=engine.rtenv.HEAP8.length}catch(e){}" + 
		"return JSON.stringify({js:m?m.usedJSHeapSize:0,js_limit:m?m.jsHeapSizeLimit:0,wasm:w})})()")
	var m = JSON.parse_string(str(js)) if js != null else null
	_mem = {
		"js_mb": int(float(m.get("js", 0)) / 1048576.0) if m is Dictionary else 0, 
		"wasm_mb": int(float(m.get("wasm", 0)) / 1048576.0) if m is Dictionary else 0, 
		"engine_mb": int(OS.get_static_memory_usage() / 1048576.0), 
		"textures_mb": _tex >> 20, 
		"meshes_mb": _buf >> 20, 
		"mounted_mb": _loaded("mounted_bytes") >> 20, 
	}
	if _wasm_next < WASM_WARN_MB.size() and int(_mem["wasm_mb"]) >= WASM_WARN_MB[_wasm_next]:
		while _wasm_next < WASM_WARN_MB.size() and int(_mem["wasm_mb"]) >= WASM_WARN_MB[_wasm_next]:
			_wasm_next += 1
		print("[memory] the game's memory is at %d MB of the 2048 it can have; held: %s" % [_mem["wasm_mb"], JSON.stringify(_held())])


const WASM_WARN_MB: = [1600, 1800, 1950]
var _wasm_next: = 0



func _held() -> Dictionary:
	var Char: = preload("res://character.gd")
	var raw: = 0
	for lib_name in Char._libs:
		if String(lib_name).begins_with("npcanim/"):
			raw += (Char._libs[lib_name].get("extra", PackedByteArray()) as PackedByteArray).size()
	var out: = {
		"map_models": preload("res://instanced.gd")._lib.size(), "character_meshes": Char._meshes.size(), "anim_libs": Char._libs.size(), 
		"npc_anim_mb": raw >> 20, "pointed_at": preload("res://aim_pick.gd")._tri.size(), 
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)), 
		"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), 
	}
	var pack = preload("res://npc_pack.gd")._shared
	if pack != null:
		out["npc_types"] = pack._built.size()
	if main != null and main.get("world_pack") != null:
		out["map_tiles"] = main.world_pack._tiles.size()
	if main != null and main.get("region_nodes") != null:
		out["squares"] = main.region_nodes.size()
		out["to_free"] = main._free_queue.size()
	return out


func _pct(b: PackedInt32Array, q: float) -> int:
	var n: = 0
	for c in b:
		n += c
	if n == 0:
		return 0
	var want: = int(ceil(n * q))
	var run: = 0
	for i in b.size():
		run += b[i]
		if run >= want:
			return i
	return b.size() - 1


func _over(b: PackedInt32Array, ms: int) -> int:
	var n: = 0
	for i in range(mini(ms, b.size()), b.size()):
		n += b[i]
	return n


func _frames(b: PackedInt32Array) -> Dictionary:
	var n: = 0
	for c in b:
		n += c
	return {"n": n, "p50": _pct(b, 0.5), "p95": _pct(b, 0.95), "p99": _pct(b, 0.99), "over_50": _over(b, 50), "over_100": _over(b, 100)}



func summary(kind: String) -> String:
	var s: = maxi(1, _samples)
	var load: = {}
	for k in marks:
		load[k + "_s"] = snappedf(float(marks[k]) / 1000.0, 0.1)
	load["downloaded_mb"] = _loaded("net_bytes") >> 20
	load["from_cache_mb"] = _loaded("cache_bytes") >> 20
	var files: Dictionary = preload("res://web_files.gd").counts()
	if not files.is_empty():
		load["files"] = files["files"]
		load["files_net_kb"] = int(files["net"]) >> 10
		load["files_cache_kb"] = int(files["cache"]) >> 10
	if main != null and main.get("npcs") != null and main.npcs.has_method("web_waiting"):
		load["npc_models_waiting"] = main.npcs.web_waiting()
	var at: = Vector2i.ZERO
	if main != null and main.get("player") != null:
		at = Vector2i(int(floor(main.player.pos.x)), int(floor( - main.player.pos.y)))
	if main != null and main.get("world_act") != null:


		var waiting: Dictionary = main.world_act.get("_pending_spawned")
		var drawn: Dictionary = main.world_act.get("spawned")
		var near: = [0, 0]
		for i in 2:
			for key in (waiting if i == 0 else drawn):
				var p: = String(key).split(",")
				if maxf(absf(float(p[0]) - at.x), absf(float(p[1]) - at.y)) <= 64.0:
					near[i] += 1
		load["locs"] = {"drawn": drawn.size(), "drawn_near": near[1], "waiting": waiting.size(), "waiting_near": near[0]}
	var d: = {
		"kind": kind, "t_s": int(_t), "at": [at.x, at.y], "load": load, 
		"frames": _frames(_win), "visit": _frames(_all), 
		"longest_ms": int(_worst), "longest": _worst_cause, "hitches": _causes.duplicate(), 
		"draws": int(_draws / s), "draws_peak": _draws_peak, "objects": int(_objects / s), "tris_k": int(_prims / s / 1000.0), 
		"process_ms": snappedf(_proc_ms / s, 0.1), "physics_ms": snappedf(_phys_ms / s, 0.1), 

		"split": _per_frame(_split_sum, 8), "ticks": _per_frame(_seg_sum, 10), 
		"mem": _mem, "held": _held(), "settings": _settings(), "setup": _setup, 

		"shader_stubs": str(JavaScriptBridge.eval("window.__skullStubs ? __skullStubs.made + ' made, ' + __skullStubs.used + ' drawn' : 'off'")), 
	}
	var line: = JSON.stringify(d)
	print("[webdiag] ", line)
	_win.fill(0)
	_causes.clear()
	_worst = 0.0
	_worst_cause = ""
	_since = 0.0
	_samples = 0
	_draws = 0.0
	_draws_peak = 0
	_objects = 0.0
	_prims = 0.0
	_proc_ms = 0.0
	_phys_ms = 0.0
	_split_sum.clear()
	_seg_sum.clear()
	_frames_n = 0
	return line



func _per_frame(sums: Dictionary, top: int) -> Dictionary:
	var n: = maxi(1, _frames_n)
	var ks: = sums.keys()
	ks.sort_custom( func(a, b): return int(sums[a]) > int(sums[b]))
	var out: = {}
	for k in ks.slice(0, top):
		out[k] = snappedf(float(sums[k]) / n / 1000.0, 0.01)
	return out


func _settings() -> Dictionary:
	var g = main.get("gfx") if main != null else null
	if g == null:
		return {}
	var p: Dictionary = g.p
	return {"preset": ["LOW", "MEDIUM", "HIGH", "ULTRA"][clampi(int(g.quality), 0, 3)], "options": g.overrides.duplicate(), 
		"render_scale": p.get("render_scale", 1.0), "view": p.get("view_distance", 0), "shadows": p.get("shadows", false), 
		"lights": p.get("lights", 0), "max_fps": Engine.max_fps, "sharp_3d": g.web_sharp, 
		"drawn_scale": snappedf(get_viewport().scaling_3d_scale, 0.01)}


func _read_setup() -> Dictionary:
	var js = JavaScriptBridge.eval("(function(){var g='';try{var c=document.createElement('canvas').getContext('webgl2');" + 
		"var e=c.getExtension('WEBGL_debug_renderer_info');g=e?c.getParameter(e.UNMASKED_RENDERER_WEBGL):c.getParameter(c.RENDERER);" + 
		"var l=c.getExtension('WEBGL_lose_context');if(l)l.loseContext()}catch(x){}" + 
		"return JSON.stringify({gpu:g,ua:navigator.userAgent,isolated:!!self.crossOriginIsolated,dpr:window.devicePixelRatio||1," + 
		"cores:navigator.hardwareConcurrency||0,ram_gb:navigator.deviceMemory||0})})()")
	var d = JSON.parse_string(str(js)) if js != null else null
	if not d is Dictionary:
		d = {}
	d["threads"] = not OS.has_feature("nothreads")
	d["engine"] = Engine.get_version_info()["string"]
	d["window"] = [get_viewport().size.x, get_viewport().size.y]
	return d




func _play_route(dt: float) -> void :
	if _route == -1 or _route >= ROUTE.size():
		return
	if _route == -2:
		if not marks.has("in_game"):
			return
		summary("load")
		_route = 0
		_route_t = 0.0
		_route_step()
		return
	_route_t += dt
	if _route_t >= float(ROUTE[_route][1]):
		print("[route] step %d done: %s" % [_route, summary("route %d" % _route)])
		_route += 1
		_route_t = 0.0
		if _route < ROUTE.size():
			_route_step()
		else:
			print("[route] done")


func _route_step() -> void :
	var send: String = ROUTE[_route][0]
	print("[route] step %d: %s" % [_route, send if send != "" else "stay"])
	if send != "" and main != null and main.get("net") != null:
		main.net.send_line(send)




func toggle() -> void :
	if _box == null:
		_build()
	_box.visible = not _box.visible
	if _box.visible:
		_show()


func _build() -> void :
	_layer = CanvasLayer.new()
	_layer.layer = 90
	add_child(_layer)
	_box = PanelContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb: = StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.08, 0.06, 0.8)
	sb.border_color = Color(0.32, 0.27, 0.18, 0.9)
	sb.set_border_width_all(1)
	_box.add_theme_stylebox_override("panel", sb)
	_layer.add_child(_box)
	var col: = VBoxContainer.new()
	_box.add_child(col)
	col.add_child(UiStyle.label("Web diagnostics", "label", UiStyle.GOLD))
	_text = UiStyle.label("", "caption", UiStyle.TEXT)
	col.add_child(_text)
	var copy: = Button.new()
	copy.text = "Copy"
	copy.focus_mode = Control.FOCUS_NONE
	copy.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	Polished.button(copy, false, true)
	copy.pressed.connect( func():
		DisplayServer.clipboard_set(summary("copy"))
		copy.text = "Copied")
	col.add_child(copy)
	_box.visible = false


func _show() -> void :
	var k: = US.overlay()
	if k != _k:
		_k = k
		for c in _box.get_child(0).get_children():
			if c is Label:
				UiStyle.apply(c, "label" if c != _text else "caption", k)
		var sb: StyleBoxFlat = _box.get_theme_stylebox("panel")
		sb.set_content_margin_all(6.0 * k)
	var f: = _frames(_win)
	var s: = maxi(1, _samples)
	_text.text = "%d fps   frame p50 %d  p95 %d  p99 %d ms\nOver 50 ms: %d   longest %d ms\nDraws %d (peak %d)   tris %dk\nMemory: page %d MB, game %d MB, packs %d MB\n%s, scale %d%%, view %d" % [
		Engine.get_frames_per_second(), f["p50"], f["p95"], f["p99"], f["over_50"], int(_worst), 
		int(_draws / s), _draws_peak, int(_prims / s / 1000.0), 
		int(_mem.get("js_mb", 0)), int(_mem.get("engine_mb", 0)), int(_mem.get("mounted_mb", 0)), 
		_settings().get("preset", "?"), int(float(_settings().get("render_scale", 1.0)) * 100.0), int(_settings().get("view", 0))]
	_box.reset_size()
	var vp: = _box.get_viewport_rect().size
	_box.position = Vector2(round((vp.x - _box.size.x) / 2.0), round(8.0 * k))
