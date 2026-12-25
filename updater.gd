extends Node















signal changed

enum {OFF, CHECKING, CURRENT, OFFLINE, NEEDED, DOWNLOADING, FAILED, APPLYING}

const SKIP: = ["version.txt", "channel.txt", "manifest.json"]
const Verify: = preload("res://update_verify.gd")
const CACHE: = "user://update_cache.json"
const PARALLEL: = 4
const TRIES: = 5
const BACKOFF: = 2.0
const BACKOFF_MAX: = 60.0

var state: = OFF
var installed: = ""
var manifest: Dictionary = {}
var message: = ""
var fatal_error: = false
var todo: Array = []
var _have: Dictionary = {}
var total_bytes: = 0
var scan_done: = 0
var scan_total: = 0
var done_bytes: = 0
var done_files: = 0
var _dir: = ""
var _base: = ""
var _channel: = ""
var _queue: Array = []
var _slots: Array = []
var _task: = -1
var _auto: = false
var _pem: = ""


func _ready() -> void :
	var cli: = OS.get_cmdline_user_args()
	_dir = _arg(cli, "--update-dir")
	if _dir == "":
		if OS.has_feature("editor") or OS.has_feature("web") or OS.has_feature("android"):
			return
		_dir = install_dir()
	_auto = cli.has("--update-auto")
	_channel = _read("channel.txt")
	var release: = is_release()
	_pem = preload("res://update_key.gd").PUBLIC_KEY_PEM
	_base = "" if release else _arg(cli, "--update-url")
	if not release and _arg(cli, "--update-pubkey") != "":
		_pem = FileAccess.get_file_as_string(_arg(cli, "--update-pubkey"))
	if _base == "":
		_base = _read("update.txt")
	if _channel == "" or _base == "":
		return
	_base = _base.trim_suffix("/")
	installed = build_version()
	if installed == "":
		installed = _read("version.txt")
	for leftover in ["manifest.json", "apply.bat", "apply.sh"]:
		DirAccess.remove_absolute(_dir.path_join(".update").path_join(leftover))
	var http: = HTTPRequest.new()
	http.timeout = 20.0
	add_child(http)
	http.request_completed.connect(_on_manifest.bind(http))
	state = CHECKING
	var url: = "%s/channels/%s/%s.json?t=%d" % [_base, _channel, _platform(), int(Time.get_unix_time_from_system())]
	if http.request(url) != OK:
		_offline("no request")



func blocks() -> bool:
	return state in [CHECKING, NEEDED, DOWNLOADING, FAILED, APPLYING]


func zip_url() -> String:
	return str(manifest.get("zip", ""))




static func install_dir() -> String:
	if OS.has_feature("android"):
		return "res://"
	var exe_dir: = OS.get_executable_path().get_base_dir()
	if OS.get_name() == "macOS" and exe_dir.ends_with("/Contents/MacOS"):
		return exe_dir.get_base_dir().path_join("Resources")
	return exe_dir


func _platform() -> String:
	return platform_name()


static func platform_name() -> String:
	if OS.has_feature("android"):
		return "android"
	if OS.has_feature("web"):
		return "web"
	return {"Windows": "windows", "macOS": "macos"}.get(OS.get_name(), "linux")





static func is_release() -> bool:
	return build_version() not in ["", "dev"]




static func desktop_relaunch_args(engine: PackedStringArray, user: PackedStringArray) -> Array:
	var args: = []
	var skip: = false
	for arg in engine:
		if skip:
			skip = false
			continue
		if arg == "--": break
		if arg in ["--rendering-driver", "--rendering-method", "--render-thread"]:
			skip = true
			continue
		args.append(arg)
	if user.has("--manual-opengl"):
		args.append_array(["--rendering-method", "gl_compatibility", "--render-thread", "safe"])
	else:
		args.append_array(["--rendering-driver", "vulkan"])
	var kept: = []
	for arg in user:
		if arg not in ["--driver-tried", "--render-thread-on"] and not arg.begins_with("--render-restarts="):
			kept.append(arg)
	if not kept.is_empty():
		args.append("--")
		args.append_array(kept)
	return args


static func build_version() -> String:
	if OS.has_feature("editor") or not FileAccess.file_exists("res://build_info.json"):
		return ""
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://build_info.json"))
	return str(j.get("version", "")).strip_edges() if j is Dictionary else ""


func _arg(cli: PackedStringArray, key: String) -> String:
	var i: = cli.find(key)
	return cli[i + 1] if i >= 0 and i + 1 < cli.size() else ""


func _read(file: String) -> String:
	var p: = _dir.path_join(file)
	return FileAccess.get_file_as_string(p).strip_edges() if FileAccess.file_exists(p) else ""


func _offline(why: String) -> void :
	print("[update] could not check for updates: ", why)
	state = OFFLINE
	message = "Could not check for updates."
	changed.emit()


func _fail(why: String, fatal: = false) -> void :
	print("[update] failed: ", why)
	for s in _slots:
		(s["http"] as HTTPRequest).cancel_request()
		s["rel"] = ""
	state = FAILED
	message = why
	fatal_error = fatal
	changed.emit()



func _safe(rel: String) -> bool:
	if rel == "" or rel in SKIP or rel.begins_with("/") or rel.contains("\\") or rel.contains(":"):
		return false
	return not (".." in rel.split("/"))


func _on_manifest(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray, http: HTTPRequest) -> void :
	http.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_offline("result %d, http %d" % [result, code])
		return
	var m: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not (m is Dictionary) or not (m.get("files") is Dictionary) or str(m.get("version", "")) == "":
		_offline("the manifest can not be read")
		return
	var bad: = Verify.check(m, _pem)
	if bad != "":
		_offline("refused, %s" % bad)
		return
	manifest = m
	if int(manifest.get("format", 0)) != 1:
		_fail("This version can not update itself to %s. Download the full game." % manifest["version"], true)
		return
	if str(manifest["version"]) == installed:
		_rmtree(_dir.path_join(".update"))
		state = CURRENT
		changed.emit()
		return
	print("[update] %s -> %s: checking the files" % [installed, manifest["version"]])
	_task = WorkerThreadPool.add_task(_scan)





func _scan() -> void :
	var cache: Dictionary = {}
	var cache_loaded: = false
	var cache_dirty: = false
	var old_files: Dictionary = {}
	var old: Variant = JSON.parse_string(_read("manifest.json")) if _read("manifest.json") != "" else null
	if old is Dictionary and old.get("files") is Dictionary:
		old_files = old["files"]
	var need: Array = []
	var bytes: = 0
	var bad: = false
	var files: Dictionary = manifest["files"]
	scan_total = files.size()
	scan_done = 0
	for rel in files:
		scan_done += 1
		if not _safe(str(rel)):
			bad = true
			continue
		var want: Dictionary = files[rel]
		var p: = _dir.path_join(str(rel))
		var same: = false
		var before: Variant = old_files.get(rel)
		if before is Dictionary and str(before.get("sha256", "")) == str(want.get("sha256", "")):
			same = FileAccess.file_exists(p)
		else:
			var size: = -1
			var f: = FileAccess.open(p, FileAccess.READ)
			if f != null:
				size = f.get_length()
				f.close()
			if size == int(want.get("size", -1)):
				if not cache_loaded:
					cache_loaded = true
					if FileAccess.file_exists(CACHE):
						var c: Variant = JSON.parse_string(FileAccess.get_file_as_string(CACHE))
						if c is Dictionary:
							cache = c
				var mt: = FileAccess.get_modified_time(p)
				var hit: Variant = cache.get(p)
				var sha: = ""
				if hit is Array and hit.size() == 3 and int(hit[0]) == size and int(hit[1]) == mt:
					sha = str(hit[2])
				else:
					sha = _sha256(p)
					cache[p] = [size, mt, sha]
					cache_dirty = true
				same = sha == str(want.get("sha256", ""))
		if not same:
			need.append(str(rel))
			bytes += int(want.get("size", 0))
	var staged: Dictionary = {}
	for rel in need:
		var sp: = _dir.path_join(".update/files").path_join(str(rel))
		if FileAccess.file_exists(sp):
			var sf: = FileAccess.open(sp, FileAccess.READ)
			var ssize: = sf.get_length() if sf != null else -1
			if sf != null:
				sf.close()
			if ssize == int(files[rel].get("size", -1)) and _sha256(sp) == str(files[rel].get("sha256", "")):
				staged[str(rel)] = true
			else:
				DirAccess.remove_absolute(sp)
	if cache_dirty:
		var out: = FileAccess.open(CACHE, FileAccess.WRITE)
		if out != null:
			out.store_string(JSON.stringify(cache))
			out.close()
	_scanned.call_deferred(need, bytes, bad, staged)


func _scanned(need: Array, bytes: int, bad: bool, staged: Dictionary) -> void :
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	if bad:
		_fail("The update list has a path this game will not write. Download the full game.", true)
		return
	todo = need
	total_bytes = bytes
	_have = staged
	state = NEEDED
	print("[update] %d files to download (%.1f MB), %d already here from an earlier try" % [todo.size(), total_bytes / 1000000.0, _have.size()])
	changed.emit()
	if _auto:
		start()


static func _sha256(path: String) -> String:
	var f: = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var h: = HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	while f.get_position() < f.get_length():
		h.update(f.get_buffer(1 << 20))
	f.close()
	return h.finish().hex_encode()



func start() -> void :
	if (state != NEEDED and state != FAILED) or manifest.is_empty() or fatal_error:
		return
	state = DOWNLOADING
	message = ""
	done_bytes = 0
	done_files = 0
	_queue = []
	for rel in todo:
		if _have.has(rel):
			done_bytes += int(manifest["files"][rel]["size"])
			done_files += 1
		else:
			_queue.append(rel)
	DirAccess.make_dir_recursive_absolute(_dir.path_join(".update/files"))
	if not DirAccess.dir_exists_absolute(_dir.path_join(".update/files")):
		if _dir.contains("AppTranslocation"):
			_fail("macOS is running Skull Slayer from a read-only copy. Quit, drag Skull Slayer into your Applications folder, and open it from there.", true)
		else:
			_fail("Can not write to the game's folder (%s). Download the full game and unzip it somewhere you can write." % _dir)
		return
	for i in PARALLEL:
		if _slots.size() <= i:
			var http: = HTTPRequest.new()
			http.timeout = 120.0
			http.use_threads = true
			add_child(http)
			var slot: = {"http": http, "rel": "", "tries": 0}
			http.request_completed.connect(_on_file.bind(slot))
			_slots.append(slot)
		_next(_slots[i])
	if _queue.is_empty() and _busy() == 0:
		_apply()
	changed.emit()


func _busy() -> int:
	var n: = 0
	for s in _slots:
		if str(s["rel"]) != "":
			n += 1
	return n


func _next(slot: Dictionary) -> void :
	slot["rel"] = ""
	if _queue.is_empty() or state != DOWNLOADING:
		return
	slot["rel"] = _queue.pop_front()
	slot["tries"] = 0
	_fetch(slot)


func _fetch(slot: Dictionary) -> void :
	var rel: = str(slot["rel"])
	var dest: = _dir.path_join(".update/files").path_join(rel)
	DirAccess.make_dir_recursive_absolute(dest.get_base_dir())
	var http: HTTPRequest = slot["http"]
	http.download_file = dest
	http.timeout = 120.0 + float(manifest["files"][rel]["size"]) / 150000.0
	slot["tries"] = int(slot["tries"]) + 1
	if http.request("%s/files/%s" % [_base, manifest["files"][rel]["sha256"]]) != OK:
		_on_file(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray(), slot)


func _on_file(result: int, code: int, headers: PackedStringArray, _body: PackedByteArray, slot: Dictionary) -> void :
	if state != DOWNLOADING:
		slot["rel"] = ""
		return
	var rel: = str(slot["rel"])
	var want: Dictionary = manifest["files"][rel]
	var dest: = _dir.path_join(".update/files").path_join(rel)

	var ok: bool = result == HTTPRequest.RESULT_SUCCESS and code == 200 and _sha256(dest) == str(want["sha256"])
	if not ok:
		if int(slot["tries"]) < TRIES:

			var wait: = minf(BACKOFF * pow(2.0, int(slot["tries"]) - 1), BACKOFF_MAX)
			if code == 429 or code == 503:
				wait = maxf(wait, _retry_after(headers))
			print("[update] %s: http %d, try %d again in %.0f s" % [rel, code, int(slot["tries"]) + 1, wait])
			get_tree().create_timer(wait).timeout.connect( func() -> void :
				if state == DOWNLOADING and str(slot["rel"]) == rel:
					_fetch(slot))
			return
		_fail("Could not download %s (http %d). Check your connection and press Retry, or download the full game." % [rel, code])
		return
	_have[rel] = true
	done_bytes += int(want["size"])
	done_files += 1
	changed.emit()
	_next(slot)
	if _queue.is_empty() and _busy() == 0:
		_apply()




static func _retry_after(headers: PackedStringArray) -> float:
	for h in headers:
		if h.to_lower().begins_with("retry-after:"):
			var v: = h.substr(12).strip_edges()
			return minf(float(v), BACKOFF_MAX) if v.is_valid_float() else BACKOFF_MAX
	return 0.0


func progress() -> float:
	var b: = done_bytes
	for s in _slots:
		if str(s["rel"]) != "":
			b += (s["http"] as HTTPRequest).get_downloaded_bytes()
	return clampf(float(b) / maxf(float(total_bytes), 1.0), 0.0, 1.0)


func _process(_delta: float) -> void :
	if state == DOWNLOADING or (state == CHECKING and _task != -1):
		changed.emit()



func _apply() -> void :
	state = APPLYING
	changed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var stage: = _dir.path_join(".update")
	var mf: = FileAccess.open(stage.path_join("manifest.json"), FileAccess.WRITE)
	if mf == null:
		_fail("Can not write to the game's folder (%s)." % _dir)
		return
	mf.store_string(JSON.stringify(manifest))
	mf.close()
	var gone: Array = []
	var old: Variant = JSON.parse_string(_read("manifest.json")) if _read("manifest.json") != "" else null
	if old is Dictionary and old.get("files") is Dictionary:
		for rel in old["files"]:
			if _safe(str(rel)) and not manifest["files"].has(rel):
				gone.append(str(rel))

	var wipe: = false
	if not gone.is_empty() and not manifest["files"].keys().any( func(r) -> bool: return str(r).begins_with("assets/")):
		var kept: Array = []
		for rel in gone:
			if str(rel).begins_with("assets/"):
				wipe = true
			else:
				kept.append(rel)
		gone = kept
	var relaunch: = desktop_relaunch_args(OS.get_cmdline_args(), OS.get_cmdline_user_args())
	var windows: = OS.get_name() == "Windows"
	var helper: = stage.path_join("apply.bat" if windows else "apply.sh")
	var text: = _bat(gone, relaunch, wipe) if windows else _sh(gone, relaunch, wipe)
	var hf: = FileAccess.open(helper, FileAccess.WRITE)
	if hf == null:
		_fail("Can not write to the game's folder (%s)." % _dir)
		return
	hf.store_string(text)
	hf.close()
	print("[update] %d files ready, %d to delete: restarting into %s" % [todo.size(), gone.size(), manifest["version"]])
	var pid: = OS.create_process("cmd.exe", ["/c", helper.replace("/", "\\")]) if windows else OS.create_process("/bin/sh", [helper])
	if pid <= 0:
		_fail("Could not start the updater's helper. Download the full game.")
		return
	get_tree().quit()



func _bat(gone: Array, relaunch: Array, wipe: = false) -> String:
	var q: = func(s: String) -> String: return "\"" + s.replace("\"", "").replace("%", "%%") + "\""
	var win: = func(rel: String) -> String: return rel.replace("/", "\\")
	var pid: = str(OS.get_process_id())
	var l: Array = ["@echo off", "chcp 65001 >nul", "cd /d " + q.call(_dir.replace("/", "\\")), 
		":wait", "tasklist /FI \"PID eq %s\" 2>nul | find \" %s \" >nul && (ping -n 2 127.0.0.1 >nul & goto wait)" % [pid, pid], 
		"ping -n 2 127.0.0.1 >nul", "set FAIL="]


	var exe: = OS.get_executable_path().get_file()
	var order: Array = todo.filter( func(r): return str(r) == exe) + todo.filter( func(r): return str(r) != exe)
	var dirs: = {}
	for rel in order:
		var d: String = win.call(str(rel).get_base_dir())
		if d != "" and not dirs.has(d):
			dirs[d] = true
			l.append("if not exist %s mkdir %s" % [q.call(d + "\\"), q.call(d)])
		l.append("move /y %s %s >nul || set FAIL=1" % [q.call(".update\\files\\" + win.call(str(rel))), q.call(win.call(str(rel)))])
		if str(rel) == exe:
			l.append("if defined FAIL goto start")
	for rel in gone:
		l.append("if exist %s del /f /q %s" % [q.call(win.call(str(rel))), q.call(win.call(str(rel)))])
	l.append("if not defined FAIL (")
	if wipe:
		l.append("  if exist \"assets\\\" rmdir /s /q \"assets\"")
	l.append("  move /y \".update\\manifest.json\" \"manifest.json\" >nul")
	l.append("  >version.txt echo %s" % str(manifest["version"]).replace("%", "%%"))
	l.append(")")
	l.append(":start")
	var start: String = "start \"\" " + q.call(OS.get_executable_path().replace("/", "\\"))
	for a in relaunch:
		start += " " + q.call(str(a))
	l.append(start)
	l.append("rmdir /s /q \".update\" & exit /b")
	return "\r\n".join(l) + "\r\n"



func _sh(gone: Array, relaunch: Array, wipe: = false) -> String:
	var q: = func(s: String) -> String: return "'" + s.replace("'", "'\\''") + "'"
	var pid: = str(OS.get_process_id())
	var l: Array = ["#!/bin/sh", "cd " + q.call(_dir) + " || exit 1", 
		"while kill -0 %s 2>/dev/null; do sleep 0.5; done" % pid, "fail=0"]
	for rel in todo:
		var d: = str(rel).get_base_dir()
		var mk: = ("mkdir -p %s && " % q.call(d)) if d != "" else ""
		l.append("%smv -f %s %s || fail=1" % [mk, q.call(".update/files/" + str(rel)), q.call(str(rel))])
	for rel in gone:
		l.append("rm -f " + q.call(str(rel)))
	l.append("if [ $fail = 0 ]; then %smv -f .update/manifest.json manifest.json; printf '%%s\\n' %s > version.txt; fi" % [("rm -rf assets; " if wipe else ""), q.call(str(manifest["version"]))])
	l.append("chmod +x " + q.call(OS.get_executable_path()) + " start-if-it-crashes.sh 2>/dev/null")
	l.append("rm -rf .update")
	var run: String = "exec " + q.call(OS.get_executable_path())
	for a in relaunch:
		run += " " + q.call(str(a))
	l.append(run)
	return "\n".join(l) + "\n"


func _rmtree(path: String) -> void :
	var d: = DirAccess.open(path)
	if d == null:
		return
	d.include_hidden = true
	for f in d.get_files():
		DirAccess.remove_absolute(path.path_join(f))
	for sub in d.get_directories():
		_rmtree(path.path_join(sub))
	DirAccess.remove_absolute(path)
