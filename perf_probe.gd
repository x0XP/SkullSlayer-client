extends Node










var gfx
var main_node: Node
var _wait: = 14.0
var _samples: = 6
var _quit: = false
var _acc: = {}
var _count: = 0
var _t: = 0.0
var _started: = false
var _hide: PackedStringArray = []
var _tag: = ""
var _dump: = false
var _out: = ""
var _loot: = 0



func _scatter_loot() -> void :
	var g = main_node.get("ground")
	var me = main_node.get("player")
	if g == null or me == null:
		return
	var ids: = [526, 995, 1925, 1205, 554, 1351, 2309, 1917, 1139, 532, 314, 440, 1511, 2132, 557, 1355]
	var rng: = RandomNumberGenerator.new()
	rng.seed = 7
	var at: Vector3 = me.global_position
	for n in _loot:
		g._create(-1 - n, int(ids[n % ids.size()]), 1, at.x + rng.randf_range(-8, 8), - at.z + rng.randf_range(-8, 8), 999, 0, false)
	_loot = 0


func _ready() -> void :
	var cli: = OS.get_cmdline_user_args()
	var i: = cli.find("--perfwait")
	if i >= 0:
		_wait = float(cli[i + 1])
	i = cli.find("--perfsamples")
	if i >= 0:
		_samples = int(cli[i + 1])
	_quit = cli.has("--perfquit")
	i = cli.find("--perfout")
	if i >= 0:
		_out = cli[i + 1]
	_dump = cli.has("--perfdump")
	if cli.has("--perfnovsync"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	i = cli.find("--perftag")
	if i >= 0:
		_tag = cli[i + 1]
	i = cli.find("--perfloot")
	if i >= 0:
		_loot = int(cli[i + 1])
	i = cli.find("--perfhide")
	if i >= 0:
		_hide = cli[i + 1].split(",")
	i = cli.find("--perfset")
	if i >= 0 and gfx != null:
		for pair in cli[i + 1].split(","):
			var kv: = pair.split("=")
			if kv.size() == 2:
				var cur = gfx.p.get(kv[0])
				if typeof(cur) == TYPE_BOOL:
					gfx.p[kv[0]] = kv[1] == "1"
				elif typeof(cur) == TYPE_INT:
					gfx.p[kv[0]] = int(kv[1])
				else:
					gfx.p[kv[0]] = float(kv[1])
		gfx.apply()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


func _process(delta: float) -> void :
	_t += delta
	if _hide.size() > 0 and _t > _wait - 2.0:
		_apply_hide()
	if _loot > 0 and _t > _wait - 2.0:
		_scatter_loot()
	if _t < _wait:
		return
	if not _started:
		_started = true
		_t = 0.0
		return
	if _t < 1.0:
		return
	_t = 0.0
	if _dump:
		_dump = false
		preload("res://perf_dump.gd").dump(main_node)
	var rid: = get_viewport().get_viewport_rid()
	var s: = {
		"fps": Engine.get_frames_per_second(), 
		"gpu": RenderingServer.viewport_get_measured_render_time_gpu(rid), 
		"cpu": RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu(), 
		"script": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 
		"draws": float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)), 
		"objects": float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)), 
		"prims": float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)) / 1000.0, 
		"vram": float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)) / 1048576.0, 
		"tex": float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)) / 1048576.0, 
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT), 
		"ram": float(OS.get_static_memory_usage()) / 1048576.0, 
	}
	for k in s:
		_acc[k] = float(_acc.get(k, 0.0)) + float(s[k])
	_count += 1
	var npcs = main_node.get("npcs")
	_say("PERF %s fps %d gpu %.1f ms cpu %.1f ms script %.1f ms draws %d objects %d prims %dk vram %d MB (textures %d MB) nodes %d ram %d MB" % [_tag, s["fps"], s["gpu"], 
		s["cpu"], s["script"], s["draws"], s["objects"], s["prims"], s["vram"], s["tex"], s["nodes"], s["ram"]]
		+ " atmos %d physics %.1f ms npcs %d overworld %s" % [gfx.atmosphere, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 
		npcs.npcs.size() if npcs != null else 0, main_node.get("in_overworld")])
	if _count >= _samples:
		var a: = {}
		for k in _acc:
			a[k] = float(_acc[k]) / _count
		_say("PERFSUM %s fps %.1f gpu %.2f ms cpu %.2f ms script %.2f ms draws %d objects %d prims %dk vram %d MB nodes %d ram %d MB" % [_tag, a["fps"], a["gpu"], a["cpu"], 
			a["script"], a["draws"], a["objects"], a["prims"], a["vram"], a["nodes"], a["ram"]])
		_acc.clear()
		_count = 0
		if _quit:
			get_tree().quit()



func _apply_hide() -> void :
	if _hide.has("minimap") and main_node.get("orbs") != null and main_node.orbs.get("sub") != null:
		main_node.orbs.sub.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for n in main_node.get_children():
		_hide_in(n, 0)


func _hide_in(n: Node, depth: int) -> void :
	if n is MeshInstance3D or n is MultiMeshInstance3D:
		var nm: = String(n.name)
		for g in _hide:
			var hit: = false
			match g:
				"objects":
					hit = nm.begins_with("objects") or nm.begins_with("objtex")
				"terrain":
					hit = nm.begins_with("terr") or nm.begins_with("floor")
				"water":
					hit = nm.begins_with("water") or n.is_in_group("water")
				"grass":
					hit = nm.to_lower().contains("grass") or nm.to_lower().contains("vegetation") or nm.to_lower().contains("foliage")
				"crowd":
					hit = n is MultiMeshInstance3D
			if hit:
				(n as Node3D).visible = false
	if depth < 4:
		for c in n.get_children():
			_hide_in(c, depth + 1)



func _say(line: String) -> void :
	print(line)
	if _out != "":
		var f: = FileAccess.open(_out, FileAccess.READ_WRITE if FileAccess.file_exists(_out) else FileAccess.WRITE)
		if f != null:
			f.seek_end()
			f.store_line(line)
