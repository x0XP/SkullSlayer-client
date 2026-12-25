extends Node












const AssetPath: = preload("res://asset_path.gd")
const OPEN: = "user://session_open.json"
const PENDING: = "user://crash_pending.json"
const HANDLER: = "user://crash_handler.txt"
const BEAT: = 5.0
const TRAIL: = 14
const STACK_HITS: = 16
const STACK_SCAN: = 32768
const CODES: = {3221225477: "access violation", 3221226505: "fast fail", 3221225725: "stack overflow", 2147483651: "breakpoint", 
	3221225501: "illegal instruction", 3221226356: "heap corruption", 3765269347: "C++ exception", 3221225620: "divide by zero", 
	3221225495: "out of memory", 1073741845: "abort"}
const SIGNALS: = {4: "illegal instruction", 6: "abort", 8: "arithmetic error", 11: "segmentation fault"}

var main
var _trail: = Trail.new()
var _started: = 0
var _pending: = {}





class Trail extends Logger:
	var lines: Array[String] = []
	var lock: = Mutex.new()
	var crash: FileAccess

	func _log_message(message: String, _error: bool) -> void :
		_add(message)

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, type: int, 
			_backtraces: Array[ScriptBacktrace]) -> void :
		_add("%s: %s (%s:%d %s)" % ["WARNING" if type == ERROR_TYPE_WARNING else "ERROR", rationale if rationale != "" else code, file.get_file(), line, function])

	func _add(text: String) -> void :
		lock.lock()
		for l in text.split("\n", false):
			var s: = l.strip_edges().replace(" - no debug info in PE/COFF executable", "").substr(0, 200)
			if s == "":
				continue
			if crash == null and s.contains("CrashHandlerException"):
				crash = FileAccess.open(HANDLER, FileAccess.WRITE)
				if crash != null:
					crash.store_line(str(OS.get_process_id()))
					for k in lines.slice(-2):
						crash.store_line(k)
			if crash != null:
				crash.store_line(s)
				crash.flush()
			lines.append(s)
			if lines.size() > TRAIL:
				lines.pop_front()
		lock.unlock()

	func copy() -> Array:
		lock.lock()
		var out: = lines.duplicate()
		lock.unlock()
		return out


static func enabled() -> bool:
	return OS.get_name() == "Windows" and ( not OS.has_feature("editor") or OS.get_cmdline_user_args().has("--crash-test"))


func _ready() -> void :
	if not enabled():
		queue_free()
		return
	if FileAccess.file_exists(OPEN):
		DirAccess.remove_absolute(AssetPath.of(PENDING))
		DirAccess.rename_absolute(AssetPath.of(OPEN), AssetPath.of(PENDING))
	if FileAccess.file_exists(PENDING):
		var p = JSON.parse_string(FileAccess.get_file_as_string(PENDING))
		_pending = p if p is Dictionary else {}
		if _pending.is_empty():
			DirAccess.remove_absolute(AssetPath.of(PENDING))
	_started = Time.get_ticks_msec()
	OS.add_logger(_trail)
	_beat()
	var t: = Timer.new()
	t.wait_time = BEAT
	t.timeout.connect(_beat)
	add_child(t)
	t.start()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--crash-now=") and OS.get_cmdline_user_args().has("--crash-test"):
			get_tree().create_timer(float(a.get_slice("=", 1))).timeout.connect( func(): OS.crash("pc_crash.gd --crash-now"))
	_hook.call_deferred()


func _hook() -> void :
	if _pending.is_empty() or main == null:
		return
	if main.net != null:
		main.net.welcome.connect( func(_m): _send.call_deferred(), CONNECT_ONE_SHOT)
	else:
		get_parent().child_entered_tree.connect( func(n): if n == main.net: _hook(), CONNECT_ONE_SHOT)


func _exit_tree() -> void :
	if _started == 0:
		return
	OS.remove_logger(_trail)
	DirAccess.remove_absolute(AssetPath.of(OPEN))



func _beat() -> void :
	var f: = FileAccess.open(OPEN, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"pid": OS.get_process_id(), "exe": OS.get_executable_path().get_file(), "ver": preload("res://net.gd").client_version(), 
		"renderer": RenderingServer.get_current_rendering_driver_name() + ("" if RenderingServer.is_on_render_thread() else " (render thread)"), 
		"gpu": RenderingServer.get_video_adapter_name(), "at": int(Time.get_unix_time_from_system()), "up": (Time.get_ticks_msec() - _started) / 1000, 
		"fps": int(Engine.get_frames_per_second()), "mem_mb": OS.get_static_memory_usage() / 1048576, 
		"vram_mb": int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576, "trail": _trail.copy()}))



func _send() -> void :
	var p: = _pending
	_pending = {}
	DirAccess.remove_absolute(AssetPath.of(PENDING))
	var on = main.side.settings.get("crash_send", true) if main.side != null else true
	if not on:
		return
	var r: = report(p)
	if r.is_empty():
		return
	var client: Dictionary = main.bug_report._client() if main.bug_report != null else {}
	client.merge(r["client"], true)
	main.net.send_line("bugsend " + JSON.stringify({"type": "crash", "title": r["title"], "text": r["text"], "shots": 0, "client": client, "log": r["lines"]}))






static func report(p: Dictionary) -> Dictionary:
	var pid: = int(p.get("pid", 0))
	var ev: = windows_event(pid)
	var dmp: = dump_facts(OS.get_environment("LOCALAPPDATA").path_join("CrashDumps").path_join("%s.%d.dmp" % [p.get("exe", ""), pid]))
	var handler: = crash_handler(pid)
	if ev.is_empty() and dmp.is_empty() and handler.is_empty():
		return {}
	var code: = int(dmp.get("code", ev.get("code", 0)))
	var what: String = "hang" if ev.get("kind") == "hang" else CODES.get(code, "0x%08X" % code)
	var module: String = ev.get("module", dmp.get("module", "?"))
	if ev.is_empty() and dmp.is_empty():
		var sig: = RegEx.create_from_string("signal ([0-9]+)").search(" ".join(handler))
		what = SIGNALS.get(int(sig.get_string(1)) if sig != null else 0, "crash")
		module = "the game (main thread)"
	var when : = Time.get_datetime_string_from_unix_time(int(p.get("at", 0)), true)
	var client: = {"crash_ver": p.get("ver", ""), "crash_renderer": p.get("renderer", ""), "crash_gpu": p.get("gpu", ""), 
		"exit": "%s in %s" % [what, module], "exit_at": "about %s UTC, %d s into the run" % [ when , int(p.get("up", 0))], 
		"fps_last": p.get("fps", 0), "mem_mb": p.get("mem_mb", 0), "vram_mb": p.get("vram_mb", 0)}
	for k in ["module_ver", "offset"]:
		if ev.has(k):
			client[k] = ev[k]
	for k in ["fault", "thread"]:
		if dmp.has(k):
			client[k] = dmp[k]
	client["dump"] = "read" if not dmp.is_empty() else "none (Windows keeps dumps only with WER LocalDumps on)"
	var lines: Array = []
	if not handler.is_empty():
		lines.append("--- Godot's crash handler ---")
		lines.append_array(handler)
	if dmp.has("stack"):
		lines.append("--- crashing thread: stack scan (return addresses, may include stale ones) ---")
		lines.append_array(dmp["stack"])
	lines.append("--- the run's last log lines (its marker) ---")
	lines.append_array(p.get("trail", []))
	return {"title": ("PC crash: %s in %s" % [what, module]).substr(0, 80), "lines": lines.slice(0, 40), "client": client, 
		"text": "Sent by the game at the next login after it closed by itself (Windows: %s)." % ev.get("raw", "no event" + (", from the crash dump" if not dmp.is_empty() else ""))}



static func crash_handler(pid: int) -> Array:
	if not FileAccess.file_exists(HANDLER):
		return []
	var all: = FileAccess.get_file_as_string(HANDLER).split(String.chr(10), false)
	DirAccess.remove_absolute(AssetPath.of(HANDLER))
	if all.is_empty() or int(all[0]) != pid:
		return []
	var out: Array = []
	var frames: = 0
	for l in all.slice(1):
		if l.begins_with("===") or l.begins_with("Engine version") or l.begins_with("Dumping the backtrace") or l.begins_with("-- END"):
			continue
		if l.begins_with("["):
			frames += 1
			if frames > 14 and not l.contains("res://"):
				continue
		out.append(l)
	return out.slice(0, 26)






static func graphics_module(module: String) -> bool:
	return module.replace("\\", "/").get_file().to_lower() in [
		"vulkan-1.dll", "d3d12.dll", "d3d12core.dll", "dxgi.dll", 
		"nvoglv64.dll", "nvwgf2umx.dll", "amdvlk64.dll", "amdxc64.dll", 
		"atidxx64.dll", "igvk64.dll", "igd12umd64.dll", "igd12um64xe.dll"]


static func graphics_fault(pid: int) -> bool:
	if pid <= 0 or not FileAccess.file_exists(OPEN):
		return false
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(OPEN))
	var exe: = OS.get_executable_path().get_file()
	if not p is Dictionary or int(p.get("pid", 0)) != pid or p.get("exe") != exe:
		return false
	var at: = int(p.get("at", 0))
	if at <= 0:
		return false
	var path: = OS.get_environment("LOCALAPPDATA").path_join("CrashDumps").path_join("%s.%d.dmp" % [exe, pid])
	if FileAccess.file_exists(path) and FileAccess.get_modified_time(path) >= at:
		if graphics_module(dump_facts(path).get("module", "")):
			return true
	var event: = windows_event(pid, exe, at)
	return event.get("kind") == "crash" and graphics_module(event.get("module", ""))




static func windows_event(pid: int, exe: = "", since: = 0) -> Dictionary:
	if pid <= 0:
		return {}
	var out: Array = []
	var q: = "*[System[(Provider[@Name='Application Error'] and EventID=1000) or (Provider[@Name='Application Hang'] and EventID=1002)]]"
	if OS.execute("wevtutil", ["qe", "Application", "/q:" + q, "/c:30", "/rd:true", "/f:xml"], out) != 0 or out.is_empty():
		return {}
	return parse_events(str(out[0]), pid, exe, since)


static func parse_events(events: String, pid: int, exe: String, since: int) -> Dictionary:
	var ev_re: = RegEx.create_from_string("(?s)<Event .*?</Event>")
	var data_re: = RegEx.create_from_string("(?s)<Data[^>]*>(.*?)</Data>")
	for m in ev_re.search_all(events):
		var xml: = m.get_string()
		var d: Array = []
		for dm in data_re.search_all(xml):
			d.append(dm.get_string(1).strip_edges())
		if exe != "":
			if d.is_empty() or str(d[0]).to_lower() != exe.to_lower():
				continue
			var stamp: = RegEx.create_from_string("SystemTime=.[0-9T:-]{19}").search(xml)
			if stamp == null or Time.get_unix_time_from_datetime_string(stamp.get_string().right(19)) < since:
				continue
		var hang: = xml.contains("Application Hang")
		if hang and d.size() > 2 and _hex(d[2]) == pid:
			return {"kind": "hang", "module": d[0], "raw": "Application Hang, %s %s" % [d[0], d[1]]}
		if not hang and d.size() > 8 and _hex(d[8]) == pid:
			return {"kind": "crash", "module": d[3], "module_ver": d[4], "code": str(d[6]).hex_to_int(), "offset": d[7], 
				"raw": "Application Error, %s %s, exception %s at %s" % [d[3], d[4], d[6], d[7]]}
	return {}


static func _hex(s: String) -> int:
	s = s.strip_edges().to_lower().trim_prefix("0x")
	return s.hex_to_int() if s.is_valid_hex_number() else -1




static func dump_facts(path: String) -> Dictionary:
	var f: = FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() < 32 or f.get_32() != 1347241037:
		return {}
	f.get_32()
	var n: = f.get_32()
	var dir: = f.get_32()
	var streams: = {}
	for i in mini(n, 64):
		f.seek(dir + i * 12)
		var type: = f.get_32()
		var size: = f.get_32()
		streams[type] = [f.get_32(), size]
	if not streams.has(6):
		return {}
	var out: = {}
	f.seek(streams[6][0])
	var tid: = f.get_32()
	f.get_32()
	out["code"] = f.get_32()
	f.get_32()
	f.get_64()
	var addr: = f.get_64()
	f.seek(streams[6][0] + 160)
	f.get_32()
	var ctx_rva: = f.get_32()
	var mods: = _modules(f, streams)
	out["fault"] = _where(mods, addr)
	out["module"] = out["fault"].get_slice("+", 0)
	if streams.has(24):
		f.seek(streams[24][0])
		var c: = f.get_32()
		for i in mini(c, 512):
			f.seek(streams[24][0] + 4 + i * 12)
			if f.get_32() == tid:
				out["thread"] = _string(f, f.get_64())
				break
	var rsp: = 0
	if ctx_rva > 0:
		f.seek(ctx_rva + 152)
		rsp = f.get_64()
	var stack: = _stack(f, streams, tid, rsp)
	var hits: Array = []
	for i in range(0, stack.size() - 7, 8):
		var v: = stack.decode_s64(i)
		var w: = _where(mods, v, true)
		if w != "":
			hits.append(w)
			if hits.size() >= STACK_HITS:
				break
	if not hits.is_empty():
		out["stack"] = hits
	return out



static func _modules(f: FileAccess, streams: Dictionary) -> Array:
	var out: Array = []
	if not streams.has(4):
		return out
	f.seek(streams[4][0])
	var c: = f.get_32()
	for i in mini(c, 1024):
		f.seek(streams[4][0] + 4 + i * 108)
		var base: = f.get_64()
		var size: = f.get_32()
		f.get_32()
		f.get_32()
		out.append([base, base + size, _string(f, f.get_32()).get_file()])
	return out



static func _where(mods: Array, a: int, code_only: = false) -> String:
	for m in mods:
		if a >= m[0] and a < m[1] and ( not code_only or a - m[0] >= 4096):
			return "%s+0x%x" % [m[2], a - m[0]]
	return "" if code_only else "0x%x" % a




static func _stack(f: FileAccess, streams: Dictionary, tid: int, rsp: int) -> PackedByteArray:
	var lo: = 0
	var size: = 0
	var rva: = 0
	if streams.has(3):
		f.seek(streams[3][0])
		var c: = f.get_32()
		for i in mini(c, 4096):
			f.seek(streams[3][0] + 4 + i * 48)
			if f.get_32() != tid:
				continue
			f.seek(streams[3][0] + 4 + i * 48 + 24)
			lo = f.get_64()
			size = f.get_32()
			rva = f.get_32()
			break
	if rsp <= 0:
		rsp = lo
	if rva > 0 and rsp >= lo and rsp < lo + size:
		f.seek(rva + (rsp - lo))
		return f.get_buffer(mini(STACK_SCAN, lo + size - rsp))
	if streams.has(9) and rsp > 0:
		f.seek(streams[9][0])
		var count: = f.get_64()
		var at: = f.get_64()
		for i in mini(count, 200000):
			f.seek(streams[9][0] + 16 + i * 16)
			var start: = f.get_64()
			var len: = f.get_64()
			if rsp >= start and rsp < start + len:
				f.seek(at + (rsp - start))
				return f.get_buffer(mini(STACK_SCAN, start + len - rsp))
			at += len
	return PackedByteArray()


static func _string(f: FileAccess, rva: int) -> String:
	if rva <= 0 or rva >= f.get_length():
		return ""
	f.seek(rva)
	var n: = mini(f.get_32(), 1024)
	return f.get_buffer(n).get_string_from_utf16()
