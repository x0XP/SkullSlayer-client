extends RefCounted







const SEEN: = "user://crash_seen.txt"

const REASONS: = {1: "exit_self", 2: "signaled", 3: "low_memory", 4: "crash", 5: "crash_native", 6: "anr", 7: "initialization_failure", 
	8: "permission_change", 9: "excessive_resource_usage", 10: "user_requested", 11: "user_stopped", 12: "dependency_died", 13: "other", 
	14: "freezer", 15: "package_state_change", 16: "package_updated"}
const UNEXPECTED: = [2, 3, 4, 5, 6, 7, 9, 13]




static func exits(n: = 5) -> Array:
	var out: Array = []
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"):
		return out
	var ctx = Engine.get_singleton("AndroidRuntime").getApplicationContext()
	if ctx == null:
		return out
	var am = ctx.getSystemService("activity")
	if am == null:
		return out
	var list = am.getHistoricalProcessExitReasons(ctx.getPackageName(), 0, n)
	if list == null:
		return out
	var items: Array = list if list is Array else []
	if not list is Array:
		for i in int(list.size()):
			items.append(list.get(i))
	for e in items:
		if e == null:
			continue
		var code: = int(e.getReason())
		var d: = {"code": code, "reason": REASONS.get(code, str(code)), "at": int(e.getTimestamp()), "description": str(e.getDescription()), 
			"pss_kb": int(e.getPss()), "rss_kb": int(e.getRss()), "status": int(e.getStatus()), "importance": int(e.getImportance())}
		if code == 5:
			var s = e.getTraceInputStream()
			if s != null:
				var b = s.readAllBytes()
				d["trace"] = b if b is PackedByteArray else PackedByteArray(b)
				s.close()
		out.append(d)
	return out



static func unseen() -> Dictionary:
	var seen: = int(FileAccess.get_file_as_string(SEEN).strip_edges()) if FileAccess.file_exists(SEEN) else 0
	var oldest: = int(Time.get_unix_time_from_system() * 1000.0) - 3 * 86400000
	for e in exits():
		if int(e["at"]) <= maxi(seen, oldest):
			break
		if int(e["code"]) in UNEXPECTED and int(e["importance"]) <= 200:
			return e
	return {}


static func mark_seen(e: Dictionary) -> void :
	var f: = FileAccess.open(SEEN, FileAccess.WRITE)
	if f != null:
		f.store_line(str(e.get("at", 0)))



static func report(e: Dictionary) -> Dictionary:
	var t: = _tombstone(e.get("trace", PackedByteArray()))
	var when : = Time.get_datetime_string_from_unix_time(int(e["at"]) / 1000, true)
	var what: = String(e["reason"]).replace("_", " ")
	var sig: String = t.get("signal", "")
	var client: = {"exit": "%s (%s)" % [what, e["description"]], "exit_at": when + " UTC", "rss_mb": int(e["rss_kb"]) / 1024, 
		"phone": "%s %s" % [OS.get_model_name(), t.get("fingerprint", "")]}
	for k in ["signal", "fault", "abort", "thread"]:
		if t.has(k):
			client[k] = t[k]
	var lines: Array = t.get("frames", []).slice(0, 28)
	var prev: = previous_log(40 - lines.size())
	if not prev.is_empty():
		lines.append("--- the end of that session's log ---")
		lines.append_array(prev.slice(maxi(0, prev.size() - (39 - lines.size()))))
	return {"title": ("Phone crash: %s%s" % [what, " (%s)" % sig if sig != "" else ""]).substr(0, 80), 
		"text": "Sent from the crash window after the game closed by itself at %s UTC (Android: %s)." % [ when , e["description"]], "client": client, "lines": lines}



static func previous_log(n: int) -> Array:
	var path: = str(ProjectSettings.get_setting("debug/file_logging/log_path", "user://logs/skullslayer.log"))
	var dir: = path.get_base_dir()
	var newest: = ""
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".log") and dir.path_join(f) != path and f > newest:
			newest = f
	if newest == "" or n <= 0:
		return []
	var all: = FileAccess.get_file_as_string(dir.path_join(newest)).split("\n", false)
	var out: = []
	for i in range(maxi(0, all.size() - n), all.size()):
		out.append(all[i].substr(0, 300))
	return out







static func _tombstone(b: PackedByteArray) -> Dictionary:
	var out: = {}
	if b.is_empty():
		return out
	var top: = _fields(b)
	var tid: = -1
	for f in top:
		match f[0]:
			2: out["fingerprint"] = (f[1] as PackedByteArray).get_string_from_utf8()
			6: tid = f[1]
			14: out["abort"] = (f[1] as PackedByteArray).get_string_from_utf8().substr(0, 300)
			10:
				var s: = {}
				for g in _fields(f[1]):
					s[g[0]] = g[1]
				out["signal"] = "%s %s" % [_text(s.get(2)), _text(s.get(4))]
				if s.has(9):
					out["fault"] = "0x%x" % s[9]
	for f in top:
		if f[0] != 16:
			continue
		for entry in _fields(f[1]):
			if entry[0] != 2:
				continue
			var th: = _fields(entry[1])
			var id: = -2
			var name: = ""
			for g in th:
				if g[0] == 1: id = g[1]
				elif g[0] == 2: name = _text(g[1])
			if id != tid:
				continue
			out["thread"] = name
			var frames: Array = []
			for g in th:
				if g[0] != 4:
					continue
				var fr: = {}
				for h in _fields(g[1]):
					fr[h[0]] = h[1]
				frames.append("#%02d %s %s+%d pc 0x%x" % [frames.size(), _text(fr.get(6)).get_file(), _text(fr.get(4)).substr(0, 120), int(fr.get(5, 0)), int(fr.get(1, 0))])
			out["frames"] = frames
	return out


static func _text(v) -> String:
	return (v as PackedByteArray).get_string_from_utf8() if v is PackedByteArray else ""



static func _fields(b: PackedByteArray) -> Array:
	var out: Array = []
	var i: = 0
	while i < b.size():
		var r: = _varint(b, i)
		i = r[1]
		var f: int = r[0] >> 3
		match r[0] & 7:
			0:
				r = _varint(b, i)
				i = r[1]
				out.append([f, r[0]])
			1: i += 8
			5: i += 4
			2:
				r = _varint(b, i)
				var n: int = r[0]
				i = r[1]
				if n < 0 or i + n > b.size():
					return out
				out.append([f, b.slice(i, i + n)])
				i += n
			_: return out
	return out


static func _varint(b: PackedByteArray, i: int) -> Array:
	var v: = 0
	var s: = 0
	while i < b.size():
		var c: = b[i]
		i += 1
		v |= (c & 127) << s
		s += 7
		if c < 128:
			break
	return [v, i]
