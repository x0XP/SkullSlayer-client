extends Node













signal command(line: String)

const FILE: = "user://lag_trace.jsonl"
const SPIKE_MS: = 25.0
const WATCHED: = ["swing", "dash", "block", "spec", "inv", "eq", "pray", "quick", "spell"]
const WAITS_FOR_CYCLE: = ["inv", "eq", "pray", "quick", "spell"]

var on: = false
var recording: = false
var overlay: = false
var my_slot: = -1
var _file: FileAccess
var _frames: Array = []
var _spikes: Array = []
var _notes: Array = []
var _ping_t: = 0.0
var _ping_id: = 0
var _ping_sent: = {}
var _rtt: Array = []
var _best: = []
var offset: = 0.0
var _snap_last: = 0
var _snap_iv: Array = []
var _snap_k: = -1
var _snap_skipped: = 0
var _fixes: Array = []
var _pending: = {}
var _lat: = {}
var _wait: = {}
var _refused: = {}
var _last_refusal: = ""
var server: = {}
var _server_at: = 0
var _label: Label
var _measuring: = false


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS


func set_on(want: bool) -> void :
	if want == on:
		return
	on = want
	command.emit("diag %d" % (1 if want else 0))
	if not want:
		set_recording(false)
		_show_overlay(false)



func resend() -> void :
	if on:
		command.emit("diag 1")


func set_recording(want: bool) -> void :
	recording = want and on
	if recording:
		_file = FileAccess.open(FILE, FileAccess.WRITE)
		_rec({"ev": "start", "clock": "Time.get_ticks_usec", "offset_to_server_us": offset})
	elif _file != null:
		_file.close()
		_file = null


func _rec(d: Dictionary) -> void :
	if _file == null:
		return
	if not d.has("at"):
		d["at"] = Time.get_ticks_usec()
	_file.store_line(JSON.stringify(d))



func note(what: String) -> void :
	if on:
		_notes.append(what)


var _cost: = {}
var _cost_shown: = ""
var _cost_t: = 10.0




func cost(what: String, ms: float) -> void :
	if not on or ms < 2.0:
		return
	_notes.append("%s %.0f ms" % [what, ms])
	var c: Array = _cost.get(what, [0, 0.0, 0.0])
	_cost[what] = [int(c[0]) + 1, float(c[1]) + ms, maxf(float(c[2]), ms)]



func cost_line() -> String:
	return "slow pieces (10 s): " + (_cost_shown if _cost_shown != "" else "none over 2 ms")


func _push(a: Array, v: Variant, keep: int) -> void :
	a.append(v)
	while a.size() > keep:
		a.pop_front()


func _process(delta: float) -> void :
	if not on:
		return
	var ms: = delta * 1000.0
	_push(_frames, ms, 600)
	if ms > SPIKE_MS:
		var why: = ", ".join(_notes)
		_push(_spikes, [Time.get_ticks_usec(), ms, why], 50)
		_rec({"ev": "spike", "ms": snappedf(ms, 0.1), "note": why})
	_notes.clear()
	_cost_t -= delta
	if _cost_t <= 0.0:
		_cost_t = 10.0
		var names: Array = _cost.keys()
		names.sort_custom( func(a, b): return float(_cost[a][1]) > float(_cost[b][1]))
		var parts: = PackedStringArray()
		for w in names.slice(0, 6):
			parts.append("%s %dx %.0f ms (worst %.0f)" % [w, int(_cost[w][0]), float(_cost[w][1]) / int(_cost[w][0]), float(_cost[w][2])])
		_cost_shown = "   ".join(parts)
		_cost.clear()
	_ping_t -= delta
	if _ping_t <= 0.0:
		_ping_t = 0.5
		_ping_id += 1
		_ping_sent[_ping_id] = Time.get_ticks_usec()
		command.emit("ping %d" % _ping_id)
		if _ping_sent.size() > 20:
			_ping_sent.erase(_ping_sent.keys()[0])
	if _label != null:
		_show_overlay(overlay)
		if overlay and Engine.get_process_frames() % 10 == 0:
			_label.text = line() + """
""" + engine_line() + "\r\n"\
			+ cost_line()


func on_pong(m: Dictionary) -> void :
	var id: = int(m.get("id", 0))
	if not _ping_sent.has(id):
		return
	var now: = Time.get_ticks_usec()
	var t0: int = _ping_sent[id]
	_ping_sent.erase(id)
	var rtt: = float(now - t0)
	_push(_rtt, rtt / 1000.0, 40)
	_push(_best, [rtt, float(m.get("us", 0)) - (float(t0) + rtt * 0.5)], 12)
	var pick: Array = _best[0]
	for b in _best:
		if float(b[0]) < float(pick[0]):
			pick = b
	offset = float(pick[1])



func on_snapshot(m: Dictionary) -> void :
	if not on:
		return
	var now: = Time.get_ticks_usec()
	if _snap_last != 0:
		_push(_snap_iv, float(now - _snap_last) / 1000.0, 300)
	_snap_last = now
	var k: = int(m.get("k", 0))
	if _snap_k >= 0 and k > _snap_k + 1:
		_snap_skipped += k - _snap_k - 1
	_snap_k = k
	if recording:
		for e in m.get("ev", []):
			if (str(e[0]) == "sw" or str(e[0]) == "dash") and str(e[1]) == "p" and int(e[2]) == my_slot:
				_rec({"ev": "seen", "what": "swing" if str(e[0]) == "sw" else "dash", "step": k, "at": now})



func on_sent(text: String) -> void :
	if not on:
		return
	var what: = text.get_slice(" ", 0)
	if not WATCHED.has(what):
		return
	var now: = Time.get_ticks_usec()
	if not _pending.has(what):
		_pending[what] = []
	_push(_pending[what], now, 16)
	if recording:
		_rec({"ev": "input", "what": what, "line": text, "at": now})
		if what == "swing" or what == "dash":
			_rec({"ev": "anim", "what": what, "at": now})
		_rec({"ev": "sent", "what": what, "at": now})



func on_trace(m: Dictionary) -> void :
	if not on:
		return
	var now: = Time.get_ticks_usec()
	for e in m.get("e", []):
		var kind: = str(e[0])
		match kind:
			"ok", "no":
				var what: = str(e[1])
				var q: Array = _pending.get(what, [])
				if kind == "ok":
					if not _wait.has(what):
						_wait[what] = []
					_push(_wait[what], float(e[3]), 40)
				else:
					var why: = str(e[3])
					_refused[why] = int(_refused.get(why, 0)) + 1
					_last_refusal = "%s: %s" % [what, why]
				if not q.is_empty():
					var t0: int = q.pop_front()
					if kind == "ok":
						if not _lat.has(what):
							_lat[what] = []
						_push(_lat[what], float(now - t0) / 1000.0, 40)
				_rec({"ev": "srv_" + kind, "what": what, "us": e[2], "local": float(e[2]) - offset, "detail": e.slice(3), "at": now})
			"rx":
				_rec({"ev": "srv_rx", "what": str(e[2]), "us": e[1], "local": float(e[1]) - offset, "at": now})
			"hit":
				_rec({"ev": "srv_hit", "us": e[1], "local": float(e[1]) - offset, "swing": e[2], "damage": e[3], "at": now})
			"tick":
				_rec({"ev": "srv_tick", "us": e[1], "local": float(e[1]) - offset, "n": e[2], "at": now})
			"gear":
				_rec({"ev": "srv_gear", "us": e[1], "local": float(e[1]) - offset, "weapon": e[2], "at": now})


func on_diag(m: Dictionary) -> void :
	server = m
	_server_at = Time.get_ticks_usec()



func on_fix(tiles: float) -> void :
	if not on:
		return
	_push(_fixes, [Time.get_ticks_usec(), tiles], 200)
	_rec({"ev": "fix", "tiles": snappedf(tiles, 0.01)})


func _stats(a: Array) -> Array:

	if a.is_empty():
		return [0.0, 0.0, 0.0, 0.0]
	var sum: = 0.0
	var mx: = 0.0
	for x in a:
		sum += float(x)
		mx = maxf(mx, float(x))
	var mean: = sum / a.size()
	var sq: = 0.0
	for x in a:
		sq += (float(x) - mean) * (float(x) - mean)
	var sorted: = a.duplicate()
	sorted.sort()
	return [mean, mx, sqrt(sq / a.size()), float(sorted[int((sorted.size() - 1) * 0.99)])]


func _recent(a: Array, seconds: float) -> int:
	var cut: = Time.get_ticks_usec() - int(seconds * 1000000.0)
	var n: = 0
	for x in a:
		if int(x[0]) >= cut:
			n += 1
	return n


func _lat_line(what: String) -> String:
	var l: Array = _lat.get(what, [])
	var w: Array = _wait.get(what, [])
	if l.is_empty():
		return "-"
	var a: = _stats(l)
	var b: = _stats(w)
	return "%.0f ms (worst %.0f; the server's part %.0f)" % [a[0], a[1], b[0]]



func report() -> String:
	var f: = _stats(_frames)
	var r: = _stats(_rtt)
	var s: = _stats(_snap_iv)
	var out: = PackedStringArray()
	out.append("FRAMES   %.0f a second    frame %.1f ms average, %.1f worst, %.1f at the 99th percentile" % [1000.0 / maxf(float(f[0]), 0.01), f[0], f[1], f[3]])
	var last_spike: = "none yet"
	if not _spikes.is_empty():
		var sp: Array = _spikes[-1]
		last_spike = "%.0f ms, %.0f s ago%s" % [float(sp[1]), float(Time.get_ticks_usec() - int(sp[0])) / 1000000.0, ("  (" + str(sp[2]) + ")") if str(sp[2]) != "" else ""]
	out.append("         frames over %d ms in the last 10 s: %d      the last one: %s" % [int(SPIKE_MS), _recent(_spikes, 10.0), last_spike])
	out.append("")
	out.append("NETWORK  round trip %.1f ms average, %.1f worst, spread %.1f      my clock is %.0f ms behind the server's start" % [r[0], r[1], r[2], offset / 1000.0])
	out.append("         snapshots every %.1f ms, spread %.1f, worst gap %.1f      steps never received: %d" % [s[0], s[2], s[1], _snap_skipped])
	out.append("")
	if server.is_empty():
		out.append("SERVER   (nothing yet)")
	else:
		var st: Dictionary = server.get("step", {})
		var wk: Dictionary = server.get("work", {})
		var tk: Dictionary = server.get("tick", {})
		var wt: Dictionary = server.get("wait", {})
		out.append("SERVER   combat step every %.2f ms, spread %.2f, 99th %.2f, worst %.2f (ever %.1f)      late %d, missed %d of %d" % [float(st.get("avg", 0)), float(st.get("sd", 0)), float(st.get("p99", 0)), float(st.get("max", 0)), float(st.get("worst", 0)), 
			int(st.get("late", 0)), int(st.get("missed", 0)), int(server.get("steps", 0))])
		out.append("         a step's work %.2f ms average, %.2f worst      next to a game cycle a step comes after %.2f ms (worst %.2f)" % [float(wk.get("avg", 0)), float(wk.get("max", 0)), float(st.get("near_tick_avg", 0)), float(st.get("near_tick_max", 0))])
		out.append("         game cycle every %.1f ms, spread %.1f, worst %.1f      our part of it %.2f ms (worst %.2f)      %d fighters, %d npcs" % [float(tk.get("avg", 0)), float(tk.get("sd", 0)), float(tk.get("max", 0)), float(tk.get("ours_avg", 0)), float(tk.get("ours_max", 0)), 
			int(server.get("players", 0)), int(server.get("npcs", 0))])
		out.append("         wear / eat / pray waited %.0f ms for their cycle on average (worst %.0f)" % [float(wt.get("avg", 0)), float(wt.get("max", 0))])
	out.append("")
	out.append("MY INPUTS, from the key to knowing the server acted")
	out.append("         swing   %s" % _lat_line("swing"))
	out.append("         dodge   %s" % _lat_line("dash"))
	out.append("         guard   %s" % _lat_line("block"))
	out.append("         special %s" % _lat_line("spec"))
	out.append("         gear    %s      prayer  %s      (these wait for the 600 ms game cycle: that is the rule, not lag)" % [_lat_line("inv"), _lat_line("pray")])
	var refused: = PackedStringArray()
	for k in _refused:
		refused.append("%s %d" % [str(k), int(_refused[k])])
	out.append("         refused: %s%s" % [", ".join(refused) if not refused.is_empty() else "none", ("      last: " + _last_refusal) if _last_refusal != "" else ""])
	var worst: = 0.0
	for x in _fixes:
		worst = maxf(worst, float(x[1]))
	out.append("")
	out.append("CORRECTIONS  the server moved me %d times in the last minute (%d in all, the biggest %.1f tiles)" % [_recent(_fixes, 60.0), _fixes.size(), worst])
	return "\n".join(out)



func line() -> String:
	var f: = _stats(_frames)
	var r: = _stats(_rtt)
	var s: = _stats(_snap_iv)
	var st: Dictionary = server.get("step", {})
	var sw: = _stats(_lat.get("swing", []))
	return "frame %.1f / %.1f ms   rtt %.0f ms   snapshots %.1f +- %.1f (max %.0f)   server step +- %.2f max %.1f late %d   swing %.0f ms   fixes/min %d   spikes/10s %d" % [
		f[0], f[1], r[0], s[0], s[2], s[1], float(st.get("sd", 0)), float(st.get("max", 0)), int(st.get("late", 0)), sw[0], _recent(_fixes, 60.0), _recent(_spikes, 10.0)]



func engine_line() -> String:
	var rid: = get_viewport().get_viewport_rid()
	var gpu: = RenderingServer.viewport_get_measured_render_time_gpu(rid)
	var cpu: = RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu()
	return "gpu %.1f ms   render cpu %.1f ms   scripts %.1f ms   " % [gpu, cpu, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0] + "fps %d   draw calls %d   triangles %dk   objects %d   nodes %d   memory %d MB   video memory %d MB" % [Engine.get_frames_per_second(), 
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000, 
		Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), 
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576]


func _show_overlay(want: bool) -> void :
	if _label != null:
		_label.visible = want
	if want != _measuring:
		_measuring = want
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), want)


func attach_overlay(parent: Node) -> void :
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 12)
	_label.add_theme_color_override("font_color", Color(0.75, 1.0, 0.8))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_label.add_theme_constant_override("outline_size", 3)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.position = Vector2(8, 66)
	_label.visible = false
	parent.add_child(_label)
