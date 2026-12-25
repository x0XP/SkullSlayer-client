extends Node





const SEEN: = "user://slow_report_day.txt"
const SLOW_FPS: = 5.0
const HOLD: = 10
const SETTLE: = 20.0

var main
var window
var _online_for: = 0.0
var _second: = 0.0
var _frames: = 0
var _slow: = []
var _done: = false
var _measuring: = false


func _process(delta: float) -> void :
	if _done or main == null or not main.online:
		_online_for = 0.0
		_slow = []
		return
	_online_for += delta
	if _online_for < SETTLE:
		return
	_second += delta
	_frames += 1
	if _second < 1.0:
		return
	var fps: = _frames / _second
	_second = 0.0
	_frames = 0
	if fps >= SLOW_FPS:
		_slow = []
		_measure(false)
		return
	_slow.append(snappedf(fps, 0.1))
	if _slow.size() == 3:
		_measure(true)
	if _slow.size() >= HOLD:
		_done = true
		if _asked_today() or window == null or window.is_open():
			_measure(false)
			return
		var payload: = report()
		_measure(false)
		var f: = FileAccess.open(SEEN, FileAccess.WRITE)
		if f != null:
			f.store_line(Time.get_date_string_from_system())
		window.ask_slow(payload)


func _asked_today() -> bool:
	return FileAccess.file_exists(SEEN) and FileAccess.get_file_as_string(SEEN).strip_edges() == Time.get_date_string_from_system()


func _measure(on: bool) -> void :
	if _measuring != on:
		_measuring = on
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), on)



func report() -> Dictionary:
	var c: Dictionary = main.bug_report._client() if main.bug_report != null else {}
	var mem: Dictionary = preload("res://render_quality.gd").memory_mb()
	var vp: = get_viewport().get_viewport_rid()
	var mb: = func(v) -> int: return int(float(v) / 1048576.0) if float(v) >= 0.0 else -1
	c.merge({"phone": OS.get_model_name(), "ram_mb": mem["total"], "ram_free_mb": mem["free"], "ram_avail_mb": mem["available"], 
		"lite": preload("res://render_quality.gd").phone_lite(), "game_mb": mb.call(OS.get_static_memory_usage()), 
		"video_mb": mb.call(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)), 
		"texture_mb": mb.call(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)), 
		"cpu_ms": snappedf(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu(), 0.1), 
		"gpu_ms": snappedf(RenderingServer.viewport_get_measured_render_time_gpu(vp), 0.1), 
		"process_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1), 
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), 
		"objects": int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)), 
		"primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)), 
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "slow_fps": str(_slow)}, true)
	var g = main.get("gfx")
	if g != null:
		c.merge({"options": str(g.overrides), "render_scale": g.p.get("render_scale", 1.0), "view": g.p.get("view_distance", 0), 
			"weather": "%d (rain %.2f, snow %.2f, falling %s)" % [g.atmosphere, float(g.p.get("rain", 0.0)), float(g.p.get("snow", 0.0)), g.weather_fx]}, true)
	if main.player != null and "pos" in main.player:
		c["tile"] = "%d, %d" % [int(floor(main.player.pos.x)), int(floor(main.player.pos.y))]
	var lines: = [scene_counts(main)]
	lines.append_array(preload("res://bug_report_ui.gd")._log_tail(30))
	var model: = OS.get_model_name()
	return {"type": "perf", "title": ("Slow phone: %s, %.1f fps" % [model, _avg()]).substr(0, 80), 
		"text": "Sent from the slow-game window: under %d fps for %d seconds in a row (%s)." % [int(SLOW_FPS), HOLD, model], 
		"shots": 0, "client": c, "log": lines}


func _avg() -> float:
	var s: = 0.0
	for f in _slow:
		s += float(f)
	return s / maxf(1.0, _slow.size())




static func scene_counts(main: Node) -> String:
	var rows: Array = []
	var tot: = [0, 0, 0, 0]
	for c in main.get_children():
		var m: = 0
		var l: = 0
		var pt: = 0
		var mm: = 0
		for n in [c] + c.find_children("*", "", true, false):
			if n is Node3D and not (n as Node3D).is_visible_in_tree():
				continue
			if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
				var multi: = (n as MultiMeshInstance3D).multimesh
				mm += multi.visible_instance_count if multi.visible_instance_count >= 0 else multi.instance_count
			elif n is MeshInstance3D:
				m += 1
			elif n is Light3D:
				l += 1
			elif n is GPUParticles3D and (n as GPUParticles3D).emitting:
				pt += (n as GPUParticles3D).amount
			elif n is CPUParticles3D and (n as CPUParticles3D).emitting:
				pt += (n as CPUParticles3D).amount
		tot[0] += m
		tot[1] += l
		tot[2] += pt
		tot[3] += mm
		if m + mm > 300 or l > 3 or pt > 200:
			var scr = c.get_script()
			rows.append("%s:%s m=%d l=%d p=%d mm=%d" % [scr.resource_path.get_file() if scr != null else c.get_class(), c.name, m, l, pt, mm])
	return "SCENE meshes=%d lights=%d particles=%d multimesh=%d | %s" % [tot[0], tot[1], tot[2], tot[3], " | ".join(rows)]
