extends CanvasLayer





const UiStyle: = preload("res://ui_style.gd")
const AssetPath: = preload("res://asset_path.gd")
const WAIT: = 25.0
const SETTLE: = 0.6
const MEASURE: = 1.4

var main: Node
var _label: Label
var _back: ColorRect
var _rid: RID
var _shown: = false
var _rows: Array = []


func setup(m: Node) -> void :
	main = m
	var files: = SAVE_TO.get_base_dir()
	if OS.has_feature("android") and FileAccess.file_exists(files.path_join("export_shader_cache")):
		DirAccess.remove_absolute(files.path_join("export_shader_cache"))
		_copy_tree(AssetPath.of("user://shader_cache"), files.path_join("shader_cache"))
		OS.kill(OS.get_process_id())
		return


	var wipes: = {"wipe_all": ["shader_cache", "vulkan"], "wipe_pipelines": ["vulkan"], "wipe_shaders": ["shader_cache"]}
	for flag in wipes:
		if OS.has_feature("android") and FileAccess.file_exists(files.path_join(flag)):
			DirAccess.remove_absolute(files.path_join(flag))
			for dir in wipes[flag]:
				_wipe(AssetPath.of(dir))
			DirAccess.remove_absolute(AssetPath.of("user://graphics_ready.txt"))
			OS.kill(OS.get_process_id())
			return
	layer = 120
	_back = ColorRect.new()
	_back.color = Color(0, 0, 0, 0.8)
	_back.visible = false
	add_child(_back)
	_label = Label.new()
	UiStyle.apply(_label, "body", 1.0)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.position = Vector2(24, 60)
	_label.mouse_filter = Control.MOUSE_FILTER_STOP
	_label.gui_input.connect(_tapped)
	add_child(_label)
	if OS.has_feature("android"):
		preload("res://chunk_audit.gd").log_to = FileAccess.open(SAVE_TO.get_base_dir().path_join("chunktrace.txt"), FileAccess.WRITE)
		if main.hooks != null:
			main.hooks.audit.trace(true)
	_run()


var _go: = false
const SAVE_TO: = "/storage/emulated/0/Android/data/online.skullslayer.client/files/probe.txt"


func _save() -> void :
	var f: = FileAccess.open(SAVE_TO if OS.has_feature("android") else "user://probe.txt", FileAccess.WRITE)
	if f == null:
		return
	for r in _rows:
		f.store_line("%s:  %.1f  /  %.1f ms  /  %d fps   (%.1f, %d)" % r)


func _tapped(ev: InputEvent) -> void :
	if not ((ev is InputEventScreenTouch or ev is InputEventMouseButton) and ev.pressed):
		return
	if not _go:
		_go = true
	elif not _rows.is_empty():
		_show()


var _last_us: = 0
var _beat_us: = 0




func _process(_d: float) -> void :
	var now: = Time.get_ticks_usec()
	var heap_flag: = SAVE_TO.get_base_dir().path_join("dump_heap")
	if Engine.get_process_frames() % 60 == 0 and OS.has_feature("android") and FileAccess.file_exists(heap_flag):
		DirAccess.remove_absolute(heap_flag)
		var hf: = FileAccess.open(SAVE_TO.get_base_dir().path_join("heap.txt"), FileAccess.WRITE)
		hf.store_string("\n".join(preload("res://mem_audit.gd").report(get_tree().root, 120)))
		hf.store_string("\n\nstatic peak %.0f MB; smaps.txt has what Android counts\n" % (OS.get_static_memory_peak_usage() / 1048576.0))
		hf.close()

		OS.execute("sh", ["-c", "cat /proc/%d/smaps > %s" % [OS.get_process_id(), SAVE_TO.get_base_dir().path_join("smaps.txt")]])

	if Engine.get_process_frames() % 60 == 0 and OS.has_feature("android") and FileAccess.file_exists(SAVE_TO.get_base_dir().path_join("crash_now")):
		DirAccess.remove_absolute(SAVE_TO.get_base_dir().path_join("crash_now"))
		OS.crash("crash_record test")
	if Engine.get_process_frames() % 60 == 0 and OS.has_feature("android") and FileAccess.file_exists(SAVE_TO.get_base_dir().path_join("exits")):
		DirAccess.remove_absolute(SAVE_TO.get_base_dir().path_join("exits"))
		var ef: = FileAccess.open(SAVE_TO.get_base_dir().path_join("exits.txt"), FileAccess.WRITE)
		for e in preload("res://crash_record.gd").exits():
			var t: PackedByteArray = e.get("trace", PackedByteArray())
			e.erase("trace")
			ef.store_line("%s  trace %d bytes" % [JSON.stringify(e), t.size()])
			if not t.is_empty():
				FileAccess.open(SAVE_TO.get_base_dir().path_join("tombstone_%d.pb" % e["at"]), FileAccess.WRITE).store_buffer(t)
		ef.close()
	if Engine.get_process_frames() % 60 == 0 and OS.has_feature("android") and FileAccess.file_exists(SAVE_TO.get_base_dir().path_join("dump_pipelines")):
		DirAccess.remove_absolute(SAVE_TO.get_base_dir().path_join("dump_pipelines"))
		_dump_pipelines(SAVE_TO.get_base_dir().path_join("pipelines.txt"))
	var log_to: FileAccess = preload("res://chunk_audit.gd").log_to
	if log_to != null and _last_us > 0:
		var gap: = (now - _last_us) / 1000
		if gap > 250 or now - _beat_us > 5000000:
			_beat_us = now
			var where: = "%.0f, %.0f" % [main.player.pos.x, - main.player.pos.y] if main.player != null else "-"
			log_to.store_line("%d %s %d ms at (%s) online %s menu %s pipelines %d" % [Time.get_ticks_msec(), "LONG" if gap > 250 else "BEAT", gap, where, 
				main.online, main.menu != null and main.menu.visible, 
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE) + RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION)])
			log_to.flush()
	_last_us = now


static func _copy_tree(from: String, to: String) -> void :
	var d: = DirAccess.open(from)
	if d == null:
		return
	DirAccess.make_dir_recursive_absolute(to)
	for f in d.get_files():
		DirAccess.copy_absolute(from.path_join(f), to.path_join(f))
	for sub in d.get_directories():
		_copy_tree(from.path_join(sub), to.path_join(sub))




func _dump_pipelines(to: String) -> void :
	var combos: = {}
	var shaders: = {}
	for n in main.get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var gi: = n as GeometryInstance3D
		if not gi.is_visible_in_tree():
			continue
		var mesh: Mesh = null
		if gi is MeshInstance3D:
			mesh = (gi as MeshInstance3D).mesh
		elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
			mesh = (gi as MultiMeshInstance3D).multimesh.mesh
		if mesh == null:
			continue
		for s in mesh.get_surface_count():
			var mat: Material = gi.material_override
			if mat == null and gi is MeshInstance3D:
				mat = (gi as MeshInstance3D).get_active_material(s)
			if mat == null:
				mat = mesh.surface_get_material(s)
			var sh: = "none"
			if mat is ShaderMaterial and (mat as ShaderMaterial).shader != null:
				var code: String = (mat as ShaderMaterial).shader.code
				sh = "shader#%d %s" % [code.hash() & 65535, code.substr(code.find("render_mode"), 60).replace("\n", " ")]
			elif mat is BaseMaterial3D:
				var b: = mat as BaseMaterial3D
				sh = "std t%d s%d vc%d tex%d cull%d" % [b.transparency, b.shading_mode, int(b.vertex_color_use_as_albedo), int(b.albedo_texture != null), b.cull_mode]
			elif mat != null:
				sh = mat.get_class()
			var fmt: = 0
			if mesh is ArrayMesh:
				fmt = (mesh as ArrayMesh).surface_get_format(s) & 134217727
			var key: = "%s | fmt %x | %s" % [sh, fmt, "multi" if gi is MultiMeshInstance3D else ("skin" if gi is MeshInstance3D and (gi as MeshInstance3D).skin != null else "")]
			if not combos.has(key):
				combos[key] = [0, String(gi.name)]
			combos[key][0] += 1
			shaders[sh] = true
	var f: = FileAccess.open(to, FileAccess.WRITE)
	if f == null:
		return
	f.store_line("distinct shader x format combos: %d, distinct shaders: %d" % [combos.size(), shaders.size()])
	var keys: = combos.keys()
	keys.sort_custom( func(a, b): return combos[a][0] > combos[b][0])
	for k in keys:
		f.store_line("%5d  %s   (e.g. %s)" % [combos[k][0], k, combos[k][1]])


static func _wipe(path: String) -> void :
	var d: = DirAccess.open(path)
	if d == null:
		return
	for f in d.get_files():
		d.remove(f)
	for sub in d.get_directories():
		_wipe(path.path_join(sub))
	DirAccess.remove_absolute(path)


func _wait(s: float) -> void :
	await get_tree().create_timer(s).timeout


func _run() -> void :
	while not main.online and OS.get_environment("SKULL_PROBE") == "":
		await _wait(0.5)
	if OS.get_environment("SKULL_PROBE") == "":
		_label.text = "GPU probe: go where it is slow, then tap here and stand still"
		while not _go:
			await _wait(0.2)
	for s in 5:
		_label.text = "GPU probe in %d s: stand still" % (5 - s)
		await _wait(1.0)
	_rid = main.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_rid, true)
	var fps_was: = Engine.max_fps
	var vsync_was: = DisplayServer.window_get_vsync_mode()
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var tests: = _tests()
	var i: = 0
	for t in tests:
		i += 1
		if _shown:
			break
		_label.text = "GPU probe %d / %d  %s   (tap here to stop)" % [i, tests.size(), t[0]]
		var base: Vector2 = await _measure()
		var back: Variant = t[1].call()
		var off: Vector2 = await _measure()
		if not back is Callable or not (back as Callable).is_valid():
			continue
		(back as Callable).call()
		_rows.append([t[0], base.x - off.x, off.x, off.y, base.x, base.y])
		_save()
	Engine.max_fps = fps_was
	DisplayServer.window_set_vsync_mode(vsync_was)
	_show()



func _measure() -> Vector2:
	await _wait(SETTLE)
	var ms: = 0.0
	var n: = 0
	var t0: = Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < MEASURE * 1000000.0:
		await get_tree().process_frame
		ms += RenderingServer.viewport_get_measured_render_time_gpu(_rid)
		n += 1
	return Vector2(ms / maxf(n, 1.0), n * 1000000.0 / float(Time.get_ticks_usec() - t0))



func _tests() -> Array:
	var gfx = main.gfx
	var out: Array = []
	out.append(["nothing (noise)", func(): return func(): pass])
	out.append(["all 3D", _prop.bind(main.cam, "cull_mask", 0)])
	out.append(["interface", _hide_ui])
	out.append(["render scale 25%", _prop.bind(gfx.viewport, "scaling_3d_scale", 0.25)])
	out.append(["all shading (unshaded)", _prop.bind(gfx.viewport, "debug_draw", Viewport.DEBUG_DRAW_UNSHADED)])
	out.append(["sun", _prop.bind(gfx.sun, "visible", false)])
	out.append(["lamp lights", _lamps])
	out.append(["particles", _all.bind( func(n): return n is CPUParticles3D or n is GPUParticles3D)])
	out.append(["sky reflections", _prop.bind(gfx.env, "reflected_light_source", Environment.REFLECTION_SOURCE_DISABLED)])
	out.append(["sky ambient (one colour)", _prop.bind(gfx.env, "ambient_light_source", Environment.AMBIENT_SOURCE_COLOR)])
	out.append(["sun highlights", _prop.bind(gfx.sun, "light_specular", 0.0)])
	out.append(["tone curve", _prop.bind(gfx.env, "tonemap_mode", Environment.TONE_MAPPER_LINEAR)])
	out.append(["clouds", _prop.bind(gfx.clouds, "visible", false)])
	out.append(["haze", _prop.bind(gfx.env, "fog_enabled", false)])
	out.append(["glow", _prop.bind(gfx.env, "glow_enabled", false)])
	out.append(["colour adjust", _prop.bind(gfx.env, "adjustment_enabled", false)])
	out.append(["sky picture", _prop.bind(gfx.env, "background_mode", Environment.BG_COLOR)])
	out.append(["minimap", _minimap])
	out.append(["characters", _all.bind( func(n): return n.get_script() == preload("res://character.gd"))])
	out.append(["multimeshes (grass ..)", _all.bind( func(n): return n is MultiMeshInstance3D)])
	out.append(["see-through / depth-reading", _all.bind(_reads_screen)])
	out.append(["name tags, 3D text", _all.bind( func(n): return n is Label3D or n is Sprite3D)])
	for l in main.get_tree().root.find_children("*", "CanvasLayer", true, false):
		if l == self or not l.visible:
			continue
		for c in l.get_children():
			if c is Control and c.is_visible_in_tree():
				var of: String = (c.get_script() as Script).resource_path.get_file() if c.get_script() != null else c.get_class()
				var key: = "ui " + of
				var found: = out.filter( func(t): return t[0] == key)
				if found.is_empty():
					out.append([key, _nodes.bind([c])])
	var groups: = {}
	for c in main.get_children() + (main.hub_map.get_children() if main.hub_map != null else []):
		if c is Node3D and c.visible and not c is Camera3D and not c.find_children("*", "VisualInstance3D", true, false).is_empty() and (c.get_script() == null or c.get_script().resource_path.get_file() in ["player.gd", "npcs.gd", "sky_world.gd", "hub.gd"]):
			var what: = String(c.name).left(22)
			if what.begins_with("@"):
				what = (c.get_script() as Script).resource_path.get_file() if c.get_script() != null else "unnamed pieces"
			groups[what] = groups.get(what, []) + [c]
	for what in groups:
		out.append(["node %s x%d" % [what, groups[what].size()], _nodes.bind(groups[what])])
	return out


func _nodes(list: Array) -> Callable:
	for n in list:
		if is_instance_valid(n):
			n.visible = false
	return func():
		for n in list:
			if is_instance_valid(n):
				n.visible = true


func _prop(o: Variant, key: String, v: Variant) -> Callable:
	if not is_instance_valid(o):
		return func(): pass
	var was: Variant = o.get(key)
	o.set(key, v)
	return func(): if is_instance_valid(o): o.set(key, was)


func _all(pick: Callable) -> Callable:
	var hit: Array = []
	for n in main.find_children("*", "Node3D", true, false):
		if n.visible and pick.call(n):
			n.visible = false
			hit.append(n)
	return func():
		for n in hit:
			if is_instance_valid(n):
				n.visible = true



func _lamps() -> Callable:
	var hit: Array = []
	for n in main.find_children("*", "Light3D", true, false):
		if not n is DirectionalLight3D and n.light_cull_mask != 0:
			hit.append([n, n.light_cull_mask])
			n.light_cull_mask = 0
	return func():
		for h in hit:
			if is_instance_valid(h[0]):
				h[0].light_cull_mask = h[1]


func _hide_ui() -> Callable:
	var hit: Array = []
	for n in main.get_tree().root.find_children("*", "CanvasLayer", true, false):
		if n != self and n.visible:
			n.visible = false
			hit.append(n)
	for n in main.get_children():
		if n is Control and n.visible:
			n.visible = false
			hit.append(n)
	return func():
		for n in hit:
			if is_instance_valid(n):
				n.visible = true


func _minimap() -> Callable:
	var o = main.orbs
	if o == null or o.sub == null:
		return func(): pass
	var was: bool = o.is_processing()
	o.set_process(false)
	o.sub.render_target_update_mode = SubViewport.UPDATE_DISABLED
	return func(): o.set_process(was)



func _reads_screen(n: Node) -> bool:
	if not n is MeshInstance3D or n.mesh == null:
		return false
	for i in n.mesh.get_surface_count():
		var m = n.get_active_material(i)
		if m is ShaderMaterial and m.shader != null and ("hint_depth_texture" in m.shader.code or "hint_screen_texture" in m.shader.code):
			return true
	return false


func _show() -> void :
	if _shown:
		return
	_shown = true
	_rows.sort_custom( func(a, b): return a[1] > b[1])
	var lines: Array = ["what           ms saved / gpu without it / fps (plain scene: gpu, fps)"]
	for r in _rows:
		lines.append("%s:  %.1f  /  %.1f ms  /  %d fps   (%.1f, %d)" % r)
	for l in lines:
		print("PROBE ", l)
	if OS.get_environment("SKULL_PROBE") == "quit":
		get_tree().quit()
	var half: = (lines.size() + 1) / 2
	_label.text = "\n".join(lines.slice(0, half))
	var s: = get_viewport().get_visible_rect().size
	_back.size = s
	_back.visible = true
	_back.mouse_filter = Control.MOUSE_FILTER_STOP
	_back.gui_input.connect( func(ev): if (ev is InputEventScreenTouch or ev is InputEventMouseButton) and ev.pressed: hide())
	var right: = _label.duplicate() as Label
	right.text = "\n".join(lines.slice(half))
	right.position.x = s.x * 0.5
	add_child(right)
	for l: Label in [_label, right]:
		var k: = minf((s.x * 0.5 - 40.0) / maxf(l.get_minimum_size().x, 1.0), (s.y - 90.0) / maxf(l.get_minimum_size().y, 1.0))
		l.scale = Vector2.ONE * minf(k, 3.0)
