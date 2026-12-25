extends RefCounted




const SPIKE_MS: = 20.0
static var on: = false
static var cost: = {}
static var log_to: FileAccess


static func _out(line: String) -> void :
	print(line)
	if log_to != null:
		log_to.store_line("%d %s" % [Time.get_ticks_msec(), line])
		log_to.flush()



static func add(what: String, since_us: int) -> void :
	if on:
		cost[what] = int(cost.get(what, 0)) + Time.get_ticks_usec() - since_us

var main: Node3D
var _last_events: = 0
var spikes: = 0
var worst_ms: = 0.0
var _pipes: = 0
var _nodes: = 0
var _kinds: Array = []


func _init(game: Node3D) -> void :
	main = game



func trace(on: bool) -> void :
	main.chunk_events = [] if on else null
	RenderingServer.viewport_set_measure_render_time(main.get_viewport().get_viewport_rid(), on)
	set_script_static(on)
	_last_events = 0
	spikes = 0
	worst_ms = 0.0


static func set_script_static(v: bool) -> void :
	on = v
	cost.clear()


func frame(delta: float) -> void :
	var ev = main.chunk_events
	if ev == null:
		return
	var parts: = ""
	var ks: = cost.keys()
	ks.sort_custom( func(a, b): return int(cost[a]) > int(cost[b]))
	for k in ks:
		if int(cost[k]) >= 1000:
			parts += " %s %.1f" % [k, int(cost[k]) / 1000.0]
	cost.clear()


	var spike: = delta * 1000.0 > SPIKE_MS
	var kind_d: Array = [0, 0, 0, 0]
	var d_pipes: = 0
	if spike:
		var pk: = [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION, 
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW]
		var kinds: Array = pk.map( func(k): return RenderingServer.get_rendering_info(k))
		kind_d = []
		for i in 4:
			kind_d.append(int(kinds[i]) - int(_kinds[i]) if _kinds.size() == 4 else 0)
		_kinds = kinds
		var pipes: = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE) + RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION) + RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH) + RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)
		d_pipes = pipes - _pipes
		_pipes = pipes
	var nodes: = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var d_nodes: = nodes - _nodes
	_nodes = nodes
	var fresh: Array = ev.slice(_last_events)
	_last_events = ev.size()
	var far: = 0
	for e in fresh:
		if e[1] == "far":
			far += 1
			continue
		_out("CHUNK %s %s %s" % [e[1], e[2], e[3]])
	fresh = fresh.filter( func(e): return e[1] != "far")
	if spike:
		spikes += 1
		worst_ms = maxf(worst_ms, delta * 1000.0)
		var why: Array = fresh.map( func(e): return "%s %s" % [e[1], e[2]])

		var rid: RID = main.get_viewport().get_viewport_rid()
		var times: = ("pipes s/sp/m/d %s " % "/".join(kind_d.map( func(v): return str(v)))) + "gpu %.1f cpu %.1f script %.1f physics %.1f draws %d far +%d alt %.0f" % [RenderingServer.viewport_get_measured_render_time_gpu(rid), 
			RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu(), 
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), far, 
			float(main.player.sky.alt) if main.player.sky != null else 0.0]
		_out("SPIKE %.1f ms at (%.0f, %.0f) pipelines +%d nodes %+d %s | %s | timed:%s" % [delta * 1000.0, main.player.pos.x, - main.player.pos.y, d_pipes, d_nodes, 
			", ".join(why) if not why.is_empty() else "no chunk event", times, parts])


func summary() -> void :
	var loads: = 0
	var unloads: = 0
	var per: = {}
	for e in main.chunk_events if main.chunk_events != null else []:
		if e[1] == "far":
			continue
		if e[1] == "load":
			loads += 1
		else:
			unloads += 1
		per[e[2]] = int(per.get(e[2], 0)) + 1
	var again: = 0
	for k in per:
		if int(per[k]) > 2:
			again += 1
	print("CHUNKSUM loads=%d unloads=%d squares_touched=%d touched_more_than_twice=%d spikes_over_%dms=%d worst=%.1fms" % [loads, unloads, per.size(), again, int(SPIKE_MS), spikes, worst_ms])




static func _part(nm: String) -> String:
	var head: = nm.get_slice("_", 0)
	if head in ["terrain", "terrtex", "objects", "objtex", "resa", "resd", "locd", "doorc", "dooro"]:
		return head
	return "other"



func census(key: Vector2i) -> void :
	var roots: Array = []
	if main.region_nodes.has(key):
		roots.append(main.region_nodes[key])
	for lv in range(1, 4):
		if main.upper_nodes.has(Vector3i(key.x, key.y, lv)):
			roots.append(main.upper_nodes[Vector3i(key.x, key.y, lv)])
	if roots.is_empty():
		print("CENSUS %s not loaded" % key)
		return
	var cls: = {}
	var parts: = {}
	var scripted: = 0
	var total: = 0
	for r in roots:
		for n in [r] + (r as Node).find_children("*", "", true, false):
			total += 1
			cls[n.get_class()] = int(cls.get(n.get_class(), 0)) + 1
			if n.get_script() != null:
				scripted += 1
			if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
				var pt: = _part(String(n.name))
				if pt == "terrtex":
					pt = "terrtex" + String(n.name).get_slice("_", 1)
				var e: Array = parts.get(pt, [0, 0, 0])
				e[0] += 1
				var m: = (n as MeshInstance3D).mesh
				e[1] += m.get_surface_count()
				if m is ArrayMesh:
					for si in m.get_surface_count():
						e[2] += (m as ArrayMesh).surface_get_array_len(si)
				parts[pt] = e
	var cl: Array = []
	for k in cls:
		cl.append("%s=%d" % [k, cls[k]])
	var pl: Array = []
	for k in parts:
		pl.append("%s: %d meshes / %d surfaces / %dk verts" % [k, parts[k][0], parts[k][1], parts[k][2] / 1000])
	pl.sort()
	print("CENSUS %s nodes=%d scripted=%d | %s | %s" % [key, total, scripted, ", ".join(cl), " | ".join(pl)])



func census_all() -> void :
	var keys: Array = main.region_nodes.keys()
	keys.sort()
	for k in keys:
		census(k)






func ticking() -> void :
	var here: = Vector2i(floori(main.player.pos.x / 64.0), floori( - main.player.pos.y / 64.0))
	var groups: = {}
	var total: = 0
	var stack: Array = [main.get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if not (n.is_processing() or n.is_physics_processing()) or not n.can_process():
			continue
		if not n.is_inside_tree() or n.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		total += 1
		var bucket: = "global"
		if n is Node3D:
			var p: = (n as Node3D).global_position
			var d: = maxi(absi(floori(p.x / 64.0) - here.x), absi(floori( - p.z / 64.0) - here.y))
			bucket = "squares away %d" % mini(d, 4) if d < 4 else "squares away 4+"
		var scr = n.get_script()
		var label: String = (scr.resource_path.get_file() if scr != null else n.get_class())
		var g: Dictionary = groups.get(bucket, {})
		g[label] = int(g.get(label, 0)) + 1
		groups[bucket] = g
	print("TICKING total=%d" % total)
	var names: = groups.keys()
	names.sort()
	for b in names:
		var g: Dictionary = groups[b]
		var rows: Array = []
		var sum: = 0
		for k in g:
			rows.append([g[k], k])
			sum += int(g[k])
		rows.sort_custom( func(x, y): return x[0] > y[0])
		print("TICKING %s: %d  %s" % [b, sum, ", ".join(rows.slice(0, 8).map( func(r): return "%s x%d" % [r[1], r[0]]))])



func tick_who() -> void :
	var here: = Vector2i(floori(main.player.pos.x / 64.0), floori( - main.player.pos.y / 64.0))
	var groups: = {}
	var stack: Array = [main.get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		var scr = n.get_script()
		if scr == null or scr.resource_path.get_file() != "character.gd" or not n.is_processing() or not n.can_process() or not n is Node3D:
			continue
		var p: = (n as Node3D).global_position
		var sq: = Vector2i(floori(p.x / 64.0), floori( - p.z / 64.0))
		if maxi(absi(sq.x - here.x), absi(sq.y - here.y)) < 4:
			continue
		var chain: = ""
		var up: = n.get_parent()
		for i in 3:
			if up == null:
				break
			chain += "%s/" % (up.name if up.get_script() == null else up.get_script().resource_path.get_file())
			up = up.get_parent()
		var key: = "%s sq%d,%d vis=%s" % [chain, sq.x, sq.y, str((n as Node3D).is_visible_in_tree())]
		groups[key] = int(groups.get(key, 0)) + 1
	var rows: Array = []
	for k in groups:
		rows.append([groups[k], k])
	rows.sort_custom( func(x, y): return x[0] > y[0])
	print("TICKWHO " + " | ".join(rows.slice(0, 12).map( func(r): return "%s x%d" % [r[1], r[0]])))




func climb_check() -> void :
	var wi = main.world_act
	var me0: Vector2 = main.player.pos
	var lv0: int = main.player.level
	var bad: = 0
	var total: = 0
	var empty: = 0
	var step: = maxi(1, main.climbs.size() / 120)
	var n: = 0
	for k in main.climbs:
		n += 1
		if n % step != 0:
			continue
		var kp: = String(k).split(",")
		var c: Dictionary = main.climbs[k]
		for off in [Vector2.ZERO, Vector2(2.0, 0.0), Vector2(0.0, 2.0)]:
			main.player.pos = Vector2(float(kp[0]) + float(c["w"]) / 2.0, - (float(kp[1]) + float(c["l"]) / 2.0)) + off
			main.player.level = int(kp[2])
			var want: Array = []
			for k2 in main.climbs:
				var p2: = String(k2).split(",")
				if int(p2[2]) != main.player.level:
					continue
				var c2: Dictionary = main.climbs[k2]
				var d: = Vector2(float(p2[0]) + float(c2["w"]) / 2.0, - (float(p2[1]) + float(c2["l"]) / 2.0)).distance_to(main.player.pos)
				if d > wi.CLIMB_REACH:
					continue
				want.append(k2)
			var got: Array = wi.climbs_in_reach().map( func(x): return x["key"])
			want.sort()
			got.sort()
			total += 1
			if want.is_empty():
				empty += 1
			if want != got:

				var extra: = got.filter( func(x): return not want.has(x))
				var dead_end: bool = (bool(c["down"]) and not bool(c["up"]) and main.player.level == 0) or (bool(c["up"]) and not bool(c["down"]) and main.player.level >= 3)
				if not extra.is_empty() or (got.is_empty() and not dead_end):
					bad += 1
	main.player.pos = me0
	main.player.level = lv0
	print("CLIMBCHECK climbs=%d positions=%d (with nothing in reach %d) wrong=%d" % [main.climbs.size(), total, empty, bad])



func main_parts() -> void :
	var parts: = {
		"menu_tick": func(): main.session.menu_tick(0.0), 
		"gfx_tick": func(): main.gfx.tick(0.0), 
		"worldfx_step": func(): main.WorldFx.step(main, main.player.position, not main.gfx.cave and not main.gfx.dungeon), 
		"stream": func(): main._stream_regions(0.0), 
		"drain": func(): main._drain_free_queue(), 
		"watch_fps": func(): main.session.watch_overworld_fps(0.0), 
		"cave_look": func(): main.cave_look.update_cave_look(), 
		"levels": func(): main._update_levels(), 
		"loot_prompt": func(): main.hud._prompt_at = 0;main.hud.update_loot_prompt(), 
		"music_ctx": func(): main.cave_look.music_ctx(), 
		"hub_near": func(): main.hub.near("duel", main.player.pos.x, - main.player.pos.y, 5.0), 
		"timeline": func(): main.hooks.run_timeline(0.0), 
		"p.ground_nearest": func(): main.ground.nearest(main.player.pos), 
		"p.npc_info": func(): main.npcs.nearest_info(main.player.pos, 2.5), 
		"p.climb": func(): main.world_act.nearest_climb(), 
		"p.bank": func(): main.world_act.nearest_bank(), 
		"p.generic_npc": func(): main.world_act.generic_npc(), 
		"p.door": func(): main.world_act.nearest_door(), 
		"p.resource": func(): main.world_act.nearest_resource(), 
		"p.range": func(): main.world_act.nearest_range(), 
		"p.cave_door": func(): main.world_act.cave_door(), 
		"p.generic_loc": func(): main.world_act.generic_loc(), 
		"p.fishing": func(): main.npcs.nearest_named(main.player.pos, main.RESOURCE_REACH, "ishing spot"), 
	}
	var rows: Array = []
	for k in parts:
		var t0: = Time.get_ticks_usec()
		for i in 30:
			parts[k].call()
		rows.append("%s %.0f" % [k, (Time.get_ticks_usec() - t0) / 30.0])
	var t1: = Time.get_ticks_usec()
	for i in 30:
		main._process(0.0)
	rows.append("WHOLE %.0f" % ((Time.get_ticks_usec() - t1) / 30.0))
	print("MAINPARTS usec: " + ", ".join(rows))




func tick_cost(everything: = false) -> void :
	var rows: Array = []
	var stack: Array = [main.get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		var scr = n.get_script()
		if scr == null or (n == main and not everything) or (n is Control and not everything) or not n.is_processing() or not n.can_process() or not n.has_method("_process"):
			continue
		var file: String = scr.resource_path.get_file()
		if not everything and file in ["player.gd", "character.gd", "lights.gd", "npcs.gd"]:
			continue
		var t0: = Time.get_ticks_usec()
		for i in 30:
			n._process(0.0)
		rows.append([(Time.get_ticks_usec() - t0) / 30.0, "%s:%s" % [file, n.name]])
	rows.sort_custom( func(x, y): return x[0] > y[0])
	var by_file: = {}
	for r in rows:
		var f: String = String(r[1]).get_slice(":", 0)
		by_file[f] = float(by_file.get(f, 0.0)) + float(r[0])
	print("TICKFILES usec per frame: " + str(by_file))
	print("TICKCOST usec per frame: " + ", ".join(rows.slice(0, 12).map( func(r): return "%s %.0f" % [r[1], r[0]])))



func trim(what: String) -> void :
	var before: = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	var vbefore: = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	match what:
		"tiles":
			main.world_pack.forget_tiles({}, -1)
		"lib":
			preload("res://instanced.gd").forget(main.world_pack.lib, {})
		"npc":
			var np = main.npcs.npc_pack
			np._built.clear()
			np._built_locs.clear()
			np._groups.clear()
			np._bases.clear()
		"texmat":
			main._tex_materials.clear()
	print("TRIM %s: memory %.0f -> %.0f MB, video memory %.0f -> %.0f MB" % [what, before, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 
		vbefore, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])




func caches() -> void :
	var Inst: = preload("res://instanced.gd")
	var WorldFx: = preload("res://world_fx.gd")
	var parts: Array = []
	parts.append("tex_materials=%d" % main._tex_materials.size())
	parts.append("model_lib=%d" % Inst._lib.size())
	if main.npcs != null and main.npcs.npc_pack != null:
		parts.append("npc_types_built=%d" % main.npcs.npc_pack._built.size())
	parts.append("world_tiles=%d" % main.world_pack._tiles.size())
	parts.append("loc_info=%d" % main.world_pack._info.size())
	parts.append("fx_blocks=%d tree_mats=%d surface_mats=%d translucent=%d detail=%d" % [WorldFx._blocks.size(), WorldFx._tree_mats.size(), 
		WorldFx._surface_mats.size(), WorldFx._translucent.size(), WorldFx._detail_cache.size()])
	parts.append("resources=%d doors=%d dynlocs=%d" % [main.resources.size(), main.doors.size(), main.dynlocs.size()])
	print("CACHES " + " ".join(parts))
