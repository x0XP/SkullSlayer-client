extends Control










const UiFont: = preload("res://ui_font.gd")
const US: = preload("res://ui_scale.gd")
const UiStyle: = preload("res://ui_style.gd")
const Binds: = preload("res://binds.gd")
const WI: = preload("res://world_interact.gd")
const Ground: = preload("res://ground.gd")
const LinkMode: = preload("res://link_mode.gd")
const PosePick: = preload("res://pose_pick.gd")
const FarAim: = preload("res://far_aim.gd")
const ChunkAudit: = preload("res://chunk_audit.gd")
const ROW: = 16.0
const FARM_H: = 46.0
const BODY: = Color(0.365, 0.329, 0.278)
const BAND: = Color(0.47, 0.43, 0.37)
const CYAN: = Color(0, 1, 1)
const ORANGE: = Color(1, 0.565, 0.251)
const YELLOW: = Color(1, 1, 0)
const SCAN: = 0.1
const GROUND_ROWS: = 12
const TAKE_HIDE_MS: = 1500
const PAD: = 1.0
const TRUNK_FOOT: = 1.0
const PLAYER_REACH: = 4.0
const BODY_PICKS: = 2

const HINT_FADE: = 0.2
const HINT_DELAY: = 0.7
const HINT_ITEM: = 0.2
const MUTTADILE_TREE: = 7564
const HINT_BODY: = 0.05

var main: Node3D


var target: = {}
var sel: = 0
var _near: Array = []
var _scan: = 0.0
var _box: Control
var _glow_on: Array = []
var _hl: MeshInstance3D
var player_ops: = {}
var hint_enabled: = true
var _hint: = {}
var _hint_t: = 0.0
var far: = FarAim.new()
var dot_on: = false
var _swap_file: = "user://world_swaps.cfg"
var _swaps: = {}
var _swaps_loaded: = false
static var _mat: ShaderMaterial
static var _hint_mat: ShaderMaterial


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 44
	_box = Control.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.visible = false
	_box.draw.connect(_draw_box)
	add_child(_box)


func _process(delta: float) -> void :
	queue_redraw()
	if not _active():
		_set_target({})
		_box.visible = false
		far.clear()
		if _hint_on():
			_look(delta)
			_set_hint(_aimed())
			_fade_hint(delta)
		else:
			_set_hint({})
			_near.clear()
		return
	_set_hint({})
	_look(delta)
	var held: = _held_target()
	var part_at: = Time.get_ticks_usec()
	var on: = _aimed() if held.is_empty() else held
	ChunkAudit.add("aim outline", part_at)
	part_at = Time.get_ticks_usec()
	if on.is_empty():
		far.main = main
		on = far.look(delta, _aim_point(), _near)
		ChunkAudit.add("aim far", part_at)
	else:
		far.clear()
	_set_target(on)
	_box.visible = not target.is_empty()
	if _box.visible:
		_box.scale = Vector2(US.s, US.s)
		var vp: = get_viewport_rect().size
		var at: = _box.position if not held.is_empty() else _aim_point() + Vector2(22, 18)
		_box.position = Vector2(minf(at.x, vp.x - _box.size.x * US.s), minf(at.y, vp.y - _box.size.y * US.s))
		if target.has("farm"):
			_box.queue_redraw()



func _held_target() -> Dictionary:
	if target.is_empty() or not _box.visible or _test_point.x >= 0.0 or is_far():
		return {}
	var zone: = Rect2(_box.position, _box.size * US.s).grow_individual(24.0, 20.0, 6.0, 6.0)
	if not zone.has_point(_aim_point()):
		return {}
	for c in _near:
		if c["id"] == target["id"]:
			return c
	return {}


func _look(delta: float) -> void :
	_scan -= delta
	if _scan <= 0.0:
		_scan = SCAN
		_near = _in_reach()





func _active() -> bool:
	if main == null or not main.online or main.player == null or main.player.dead or main.ground == null:
		return false
	if main.director != null and main.director.mode != 0:
		return false
	if _test_point.x >= 0.0:
		return true
	if _locked() or get_viewport().gui_get_hovered_control() != null:
		return false
	return true


func _locked() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED



func _hint_on() -> bool:
	if not hint_enabled or main == null or not main.online or main.player == null or main.player.dead or main.ground == null or not _locked():
		return false
	if main.director != null and main.director.mode != 0:
		return false
	return main.current_page == "" and not main.looking and main.player.lock_key == null


var _test_point: = Vector2(-1, -1)


func _aim_point() -> Vector2:
	if _test_point.x >= 0.0:
		return _test_point
	if _locked():
		return get_viewport_rect().size * 0.5
	return get_viewport().get_mouse_position()



func is_far() -> bool:
	return bool(target.get("far", false))



func pick() -> bool:
	if target.is_empty():
		return false
	var op: Array = target["ops"][sel]
	(op[1] as Callable).call()
	return true


func pad_options_open() -> bool:
	return is_instance_valid(_box) and _box.visible and not _locked() and not target.is_empty()


func pad_step(step: int) -> void :
	if pad_options_open():
		sel = posmod(sel + step, target["ops"].size())
		_box.queue_redraw()



func _on_loot() -> bool:
	if target.is_empty() or not _box.visible or not target.has("sprites") or _locked() or get_viewport().gui_get_hovered_control() != null:
		return false
	var cam: = get_viewport().get_camera_3d()
	return cam != null and _sprite_dist(cam, _aim_point(), target["sprites"]) >= 0.0



func _row_at(at: Vector2) -> int:
	if target.is_empty() or not _box.visible or _locked():
		return -1
	var p: = (at - _box.position) / US.s
	var i: = floori((p.y - 2.0) / ROW) - 1
	return i if p.x >= 0.0 and p.x < _box.size.x and i >= 0 and i < (target["ops"] as Array).size() else -1


func _input(event: InputEvent) -> void :
	if event is InputEventMouseMotion:


		return
	if not (event is InputEventMouseButton):
		return
	var mb: = event as InputEventMouseButton
	if mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and ( not main.player_mode or (main.player != null and main.player.fly_mode)):
		return
	if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var row: = _row_at(get_viewport().get_mouse_position())
		if row >= 0:
			sel = row
		if row >= 0 or _on_loot():
			pick()
			get_viewport().set_input_as_handled()
		return
	if not mb.pressed or target.is_empty() or _locked():
		return
	var n: int = (target["ops"] as Array).size()
	match mb.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			sel = (sel - 1 + n) % n
			_box.queue_redraw()
		MOUSE_BUTTON_WHEEL_DOWN:
			sel = (sel + 1) % n
			_box.queue_redraw()
		_:
			return
	get_viewport().set_input_as_handled()





func _in_reach() -> Array:
	var out: Array = []
	var me: Vector2 = main.player.pos
	var lv: int = main.player.level
	if main.world_act.use_slot >= 0:
		return _use_targets(me, lv)
	if main.side != null and main.side.armed_target_spell() >= 0:
		return _spell_targets(me, lv)
	var seen: = {}
	var part_at: = Time.get_ticks_usec()
	out.append_array(_ground_piles(me))
	ChunkAudit.add("aim piles", part_at)
	part_at = Time.get_ticks_usec()
	var targets: Array = main.interact.targets(me, lv)
	ChunkAudit.add("aim targets", part_at)
	part_at = Time.get_ticks_usec()

	var loc_dirs: = {}
	for t in targets:
		if t["kind"] == "npc":
			continue
		for op in t["ops"]:
			var o: = String(op[1])
			var tk: = "%d,%d" % [int(t["x"]), int(t["z"])]
			var d: Array = loc_dirs.get(tk, [false, false])
			if o == "Climb" or o == "Climb-up":
				d[0] = true
			if o == "Climb" or o == "Climb-down":
				d[1] = true
			loc_dirs[tk] = d
	for c in main.world_act.climbs_in_reach():
		var info: Dictionary = c
		var kp: = String(info["key"]).split(",")
		var ld: Array = loc_dirs.get("%s,%s" % [kp[0], kp[1]], [false, false])
		if (ld[0] and not info["up"]) or (ld[1] and not info["down"]):
			continue
		var cd: Dictionary = main.climbs[info["key"]]
		var ops: Array = []
		for ch in main.world_act.climb_choices(info):
			var dir: int = int(ch[1])
			ops.append([_climb_label(dir, lv), func(): main.world_act.do_climb(info, dir)])
		if _linking():
			for ch in main.world_act.climb_choices(info):
				var op: String = LinkMode.climb_op(int(ch[1]))
				ops.append(["Link: " + op, func(): main.link_mode.pick(int(kp[0]), int(kp[1]), lv, op)])
				if main.link_mode.is_set(int(kp[0]), int(kp[1]), lv, op):
					ops.append(["Unlink: " + op, func(): main.link_mode.remove_added(int(kp[0]), int(kp[1]), lv, op)])
				else:
					ops.append_array(main.link_mode.guess_rows(int(kp[0]), int(kp[1]), lv, op))
		seen["%s,%s" % [kp[0], kp[1]]] = true
		out.append({"id": "c%s" % info["key"], "name": info["name"], "colour": CYAN, "ops": ops, 
			"box": _tile_box(int(kp[0]), int(kp[1]), int(cd["w"]), int(cd["l"]), 2.5), 
			"shape": [int(kp[0]), int(kp[1]), lv, int(cd["w"]), int(cd["l"]), int(cd.get("id", -1))], 
			"swap_key": "loc:%d" % int(cd["id"]) if int(cd.get("id", -1)) >= 0 else ""})
	for b in main.banks:
		if int(b["level"]) != lv:
			continue
		var bx: = int(b["x"])
		var bz: = int(b["z"])
		if Vector2(bx + float(b["w"]) / 2.0, - (bz + float(b["l"]) / 2.0)).distance_to(me) > WI.BANK_REACH or not main.interact.open_way(me, bx, bz, int(b["w"]), int(b["l"])):
			continue
		seen["%d,%d" % [bx, bz]] = true
		out.append({"id": "b%d,%d" % [bx, bz], "name": b["n"], "colour": CYAN, "ops": [["Bank", func(): main.net.send_line("bank open")]], 
			"box": _tile_box(bx, bz, int(b["w"]), int(b["l"])), "shape": [bx, bz, lv, int(b["w"]), int(b["l"]), -1]})
	ChunkAudit.add("aim climbs, banks", part_at)
	part_at = Time.get_ticks_usec()
	for k in main.doors:
		if main.loc_gone.has("door:" + String(k)):
			continue
		var kp: = String(k).split(",")
		if int(kp[2]) != lv:
			continue
		var d: Dictionary = main.doors[k]
		var p: Vector2 = d["pos"]
		if Vector2(p.x, - p.y).distance_to(me) > float(WI.DOOR_REACH_AT.get(String(k), WI.DOOR_REACH)) or not main.world_act.door_open_way(String(k), me):
			continue
		var dx: = int(kp[0])
		var dz: = int(kp[1])
		seen["%d,%d" % [dx, dz]] = true
		out.append(_door_entry(String(k), d, targets, lv))
	ChunkAudit.add("aim doors", part_at)
	part_at = Time.get_ticks_usec()
	if lv == 0:
		for k in main.world_act.resource_keys_near(me):
			var r: Dictionary = main.resources[k]
			if r["depleted"] or r.get("gone", false) or not main.world_act.resource_in_reach(String(k), me):
				continue
			var rp: = String(k).split(",")
			var line: = "gather %d %d %d" % [int(rp[0]), int(rp[1]), int(rp[2])]
			seen["%s,%s" % [rp[0], rp[1]]] = true
			out.append({"id": "t%s" % k, "name": "Prison rocks" if main.net.jailed else r["name"], "colour": CYAN, "meshes": r["a"], "box": _mesh_box(r["a"]), 
				"ops": [[r["verb"], func(): main.net.send_line(line)]]})
		for k in main.ranges:
			var rp: = String(k).split(",")
			var rx: = int(rp[0])
			var rz: = int(rp[1])
			if Vector2(rx + 0.5, - (rz + 0.5)).distance_to(me) > WI.RANGE_REACH or not main.interact.open_way(me, rx, rz):
				continue
			var line: = "cook %d %d %d" % [rx, rz, int(rp[2])]
			seen["%d,%d" % [rx, rz]] = true
			out.append({"id": "r%s" % k, "name": main.ranges[k], "colour": CYAN, "ops": [["Cook", func(): main.net.send_line(line)]], 
				"box": _tile_box(rx, rz, 1, 1, 1.5), "shape": [rx, rz, 0, 1, 1, -1]})
	ChunkAudit.add("aim trees, ranges", part_at)
	var cave: String = main.world_act.cave_door()
	if cave != "":
		var at: Vector2 = WI.CAVE_DOOR if cave == "Enter" else WI.CAVE_EXIT
		var cl: = "cave enter" if cave == "Enter" else "cave exit"
		out.append({"id": "cave", "name": "Cave entrance", "colour": CYAN, "ops": [[cave, func(): main.net.send_line(cl)]], 
			"box": _tile_box(int(at.x) - 1, int(at.y) - 1, 3, 3, 3.0)})
	for t in targets:
		if t["kind"] == "npc":
			if not t.get("attackable", true) and int(t["type"]) != MUTTADILE_TREE:
				var npc_e: = _npc_entry(t)
				if not npc_e.is_empty():
					out.append(npc_e)
			continue
		if seen.has("%d,%d" % [int(t["x"]), int(t["z"])]):
			continue
		var ops: Array = []
		for op in t["ops"]:
			var line: String = main.interact.command(t, int(op[0]))
			ops.append([String(op[1]), func(): main.net.send_line(line)])
		if _linking():
			var lx: = int(t["x"])
			var lz: = int(t["z"])
			for op in t["ops"]:
				var op_name: = String(op[1])
				ops.append(["Link: " + op_name, func(): main.link_mode.pick(lx, lz, lv, op_name)])
				if main.link_mode.is_set(lx, lz, lv, op_name) and String(t.get("added", "")) != op_name:
					ops.append(["Unlink: " + op_name, func(): main.link_mode.remove_added(lx, lz, lv, op_name)])
				elif not main.link_mode.is_set(lx, lz, lv, op_name):
					ops.append_array(main.link_mode.guess_rows(lx, lz, lv, op_name))
		if _linking() and t.has("added"):
			var gone_op: = String(t["added"])
			ops.append(["Remove interaction", func(): main.link_mode.remove_added(int(t["x"]), int(t["z"]), lv, gone_op)])
		var e: = {"id": "l%d,%d,%d" % [int(t["x"]), int(t["z"]), int(t["id"])], "name": t["name"], "colour": CYAN, "ops": ops, 
			"swap_key": "loc:%d" % int(t["id"]) if not t.has("added") else "", 
			"box": _tile_box(int(t["x"]), int(t["z"]), int(t["w"]), int(t["l"])), 
			"shape": [int(t["x"]), int(t["z"]), lv, int(t["w"]), int(t["l"]), int(t.get("model_id", t["id"]))]}
		if t.has("hubseat") and main.hub != null:
			var meshes: Array = main.hub.seat_meshes(main.hub_map, String(t["hubseat"]))
			if not meshes.is_empty():
				e["meshes"] = meshes
				e["box"] = _mesh_box(meshes)
		var fk: = "%d,%d" % [int(t["x"]), int(t["z"])]
		if main.world_act != null and main.world_act.farm.has(fk):
			e["farm"] = main.world_act.farm[fk]
		if String(t["name"]).to_lower().contains("stone"):

			var sb: AABB = e["box"]
			sb.position.y -= 0.9
			sb.size.y += 0.9

			sb.position.x -= 0.55
			sb.position.z -= 0.55
			sb.size.x += 1.1
			sb.size.z += 1.1
			e["box"] = sb
		var dk: = "%d,%d,%d,%d" % [int(t["x"]), int(t["z"]), lv, int(t["id"])]
		if main.dynlocs.has(dk) and not main.loc_gone.has(dk):
			e["meshes"] = main.dynlocs[dk]["m"]
			e["box"] = _mesh_box(e["meshes"])
		if String(t["name"]) == "Helm":
			e["box"] = (e["box"] as AABB).grow(1.2)
		out.append(e)
	out.append_array(_players(me))
	out.append_array(_house_floor(me, lv, targets))
	return out




func _house_floor(me: Vector2, lv: int, targets: Array) -> Array:
	var out: Array = []
	var st: RefCounted = main.side.settings_tab if main.side != null else null
	var house: Dictionary = st.house if st != null else {}
	if lv != 0 or not bool(house.get("inside", false)) or not bool(house.get("owner", false)) or not bool(house.get("building", false)):
		return out
	var taken: = {}
	for t in targets:
		if t["kind"] == "npc":
			continue
		for dx in int(t.get("w", 1)):
			for dz in int(t.get("l", 1)):
				taken["%d,%d" % [int(t["x"]) + dx, int(t["z"]) + dz]] = true
	var px: = int(floor(me.x))
	var pz: = int(floor( - me.y))
	for x in range(px - 3, px + 4):
		for z in range(pz - 3, pz + 4):
			if x < 6656 or x > 6783 or z < 6656 or z > 6911 or taken.has("%d,%d" % [x, z]):
				continue
			if Vector2(x + 0.5, - (z + 0.5)).distance_to(me) > 3.5:
				continue
			var line: = "housebuild t %d %d" % [x, z]
			out.append({"id": "hb%d,%d" % [x, z], "name": "Floor", "colour": CYAN, "ops": [["Build", func(): main.net.send_line(line)]], 
				"box": _tile_box(x, z, 1, 1, 0.08), "shape": [x, z, lv, 1, 1, -1]})
	return out




func on_player_ops(msg: Dictionary) -> void :
	player_ops = msg.get("ops", {})


func _players(me: Vector2) -> Array:
	var out: Array = []
	for slot in main.npcs.others:
		var o: Dictionary = main.npcs.others[slot]
		var node = o.get("node")
		if node == null or not is_instance_valid(node) or main.npcs.off_floor(o) or main.npcs.hidden(o):
			continue
		var nm: = str(main.npcs.player_info.get(slot, {}).get("name", ""))
		if nm == "":
			continue
		var at: Vector3 = (node as Node3D).global_position
		var spell: int = main.side.armed_player_spell()
		var distance: = Vector2(at.x, at.z).distance_to(me)
		if distance > (10.0 if spell >= 0 else PLAYER_REACH):
			continue
		var ops: Array = [["Trade with", func(): main.net.send_line("trade req " + nm)]] if distance <= PLAYER_REACH else []
		if main.player_card != null:
			ops.append(["Lookup", func(): main.player_card.lookup(nm)])
		for extra in player_ops.get(str(int(slot)), []):
			if distance <= PLAYER_REACH:
				ops.append([str(extra[0]), Callable(main.net, "send_line").bind("say " + str(extra[1]))])
		if spell >= 0:
			var spell_name: String = main.side._util_row(spell)[1]
			ops.push_front(["Cast " + spell_name, Callable(main.side, "cast_player").bind(int(slot), spell)])
		out.append({"id": "p%d" % int(slot), "name": nm, "colour": Color(1, 1, 1), "body": o.get("visual"), 
			"ops": ops, 
			"box": AABB(at + Vector3(-1.5, -0.5, -1.5), Vector3(3.0, 4.0, 3.0))})
	return out




func _ground_piles(me: Vector2) -> Array:
	var tiles: = {}
	for gid in main.ground.sorted_gids():
		var it: Dictionary = main.ground.items[gid]
		if Vector2(it["x"], - it["y"]).distance_to(me) > Ground.PICKUP_RANGE or not main.ground.within_height(it) or not main.interact.open_way(me, floori(it["x"]), floori(it["y"])):
			continue
		if Time.get_ticks_msec() - int(main.world_act.take_sent.get(gid, -10000)) < TAKE_HIDE_MS:
			continue
		var k: = "%d,%d" % [floori(it["x"]), floori(it["y"])]
		if not tiles.has(k):
			tiles[k] = []
		tiles[k].append(gid)
	var out: Array = []
	for k in tiles:
		var kp: = String(k).split(",")
		var kinds: = {}
		var sprites: Array = []
		for gid in tiles[k]:
			var it: Dictionary = main.ground.items[gid]
			var kind: = "%d,%d" % [int(it["item"]), int(it["count"])]
			if not kinds.has(kind):
				kinds[kind] = []
			kinds[kind].append(gid)
			if not sprites.has(it["sprite"]):
				sprites.append(it["sprite"])
		var ops: Array = []
		var picks: Array = []
		var setups = main.loot_tracker.get("setups") if main.loot_tracker != null else null

		var order: Array = kinds.keys()
		var states: = {}
		var gi = main.ground.labels
		for kind in order:
			states[kind] = gi.menu_state(main.ground.items[kinds[kind][0]], (kinds[kind] as Array).size()) if gi != null else {}
		order = order.filter( func(kd): return not bool(states[kd].get("hidden", false)))
		if not order.is_empty() and bool(states[order[0]].get("sort", false)):
			order.sort_custom( func(a, b): return int(states[a]["value"]) > int(states[b]["value"]))
		for kind in order:
			if ops.size() >= GROUND_ROWS:
				break
			var same: Array = kinds[kind]
			var first: int = same[0]
			var nm: String = main.ground.describe(first)
			if same.size() > 1:
				nm += " (x%d)" % same.size()
			if states[kind].get("col") != null:
				nm = "<col=%s>%s</col>" % [(states[kind]["col"] as Color).to_html(false), nm]
			var verb: String = str(main.items_ui.meta.get(int(main.ground.items[first]["item"]), {}).get("g", "Take"))
			ops.append([verb, func(): _take(first), nm])
			picks.append(setups.ground_pick(int(main.ground.items[first]["item"])) if setups != null else 0)
		if ops.is_empty():
			continue
		var colour: = ORANGE
		if picks.max() > 0:
			colour = setups.ground_colour()
			if picks.max() == 2:
				var first_ops: Array = []
				var rest: Array = []
				for i in ops.size():
					(first_ops if int(picks[i]) == 2 else rest).append(ops[i])
				ops = first_ops + rest
		out.append({"id": "g%s" % k, "name": ops[0][2], "colour": colour, "sprites": sprites, "ops": ops, 
			"box": _tile_box(int(kp[0]), int(kp[1]), 1, 1, 0.9)})
	return out



func _door_entry(key: String, door: Dictionary, targets: Array, level: int) -> Dictionary:
	var coords: = key.split(",")
	var x: = int(coords[0])
	var z: = int(coords[1])
	var meshes: Array = door["o"] if door["open"] else door["c"]
	var title: = "Door"
	var swap_key: = ""
	var ops: Array = [["Close" if door["open"] else "Open", func(): main.net.send_door(x, z, level)]]
	for t in targets:
		if t["kind"] != "loc" or t.has("added") or int(t["x"]) != x or int(t["z"]) != z or int(t["level"]) != level:
			continue
		title = String(t["name"])
		swap_key = "loc:%d" % int(t["id"])
		if door["open"]:
			break
		for op in t["ops"]:
			if String(op[1]) in ["Open", "Close"]:
				continue
			var line: String = main.interact.command(t, int(op[0]))
			ops.append([String(op[1]), func(): main.net.send_line(line)])
		break
	return {"id": "d%s,%s" % [key, door["open"]], "name": title, "colour": CYAN, "meshes": meshes, "box": _mesh_box(meshes), "ops": ops, "swap_key": swap_key}



func _linking() -> bool:
	return main.link_mode != null and main.link_mode.on



func _use_targets(me: Vector2, lv: int) -> Array:
	var out: Array = []
	var slot: int = main.world_act.use_slot
	var inventory: Array = main.items_ui.inv_items
	var use_item: = int(inventory[slot][0]) if slot >= 0 and slot < inventory.size() and inventory[slot] is Array and not inventory[slot].is_empty() else -1
	var label: = "Use %s ->" % main.world_act.use_name
	var seen: = {}
	if lv == 0:
		for k in main.ranges:
			var rp: = String(k).split(",")
			var rx: = int(rp[0])
			var rz: = int(rp[1])
			if Vector2(rx + 0.5, - (rz + 0.5)).distance_to(me) > WI.RANGE_REACH or not main.interact.open_way(me, rx, rz):
				continue
			var rline: = "locuse %d %d 0 %d" % [rx, rz, slot]
			seen["%d,%d" % [rx, rz]] = true
			out.append({"id": "ur%s" % k, "name": main.ranges[k], "colour": CYAN, "box": _tile_box(rx, rz, 1, 1, 1.5), 
				"shape": [rx, rz, 0, 1, 1, -1], "ops": [[label, func():
					main.world_act.use_slot = -1
					main.net.send_line(rline)]]})
	for t in main.interact.targets(me, lv, true, use_item):
		if t["kind"] == "loc" and seen.has("%d,%d" % [int(t["x"]), int(t["z"])]):
			continue
		var line: String = main.interact.use_command(t, slot)
		var ops: = [[label, func():
			main.world_act.use_slot = -1
			main.net.send_line(line)]]
		if t["kind"] == "npc":
			var e: = _npc_entry(t, ops)
			if not e.is_empty():
				out.append(e)
		else:
			out.append({"id": "u%d,%d,%d" % [int(t["x"]), int(t["z"]), int(t["id"])], "name": t["name"], "colour": CYAN, "ops": ops, 
				"box": _tile_box(int(t["x"]), int(t["z"]), int(t["w"]), int(t["l"])), 
				"shape": [int(t["x"]), int(t["z"]), lv, int(t["w"]), int(t["l"]), int(t["id"])]})
	for p in _players(me):
		var other: = int(String(p["id"]).substr(1))
		var pline: = "playeruse %d %d" % [slot, other]
		p["id"] = "up%d" % other
		p["ops"] = [[label, func():
			main.world_act.use_slot = -1
			main.net.send_line(pline)]]
		out.append(p)
	return out




func _spell_targets(me: Vector2, lv: int) -> Array:
	var out: Array = []
	var spell: int = main.side.armed_target_spell()
	var row: Array = main.side._util_row(spell)
	var npcs: = int(row[6]) == 3
	var label: = "Cast %s ->" % str(row[1])
	for t in main.interact.targets(me, lv, true):
		if (t["kind"] == "npc") != npcs or int(t.get("id", 0)) == main.interact.WATER_ID:
			continue
		var arg: int = int(t["key"]) if npcs else int(t["x"]) * 16384 + int(t["z"])
		var ops: = [[label, func(): main.side.cast_target(arg, spell)]]
		if npcs:
			var e: = _npc_entry(t, ops)
			if not e.is_empty():
				out.append(e)
		else:
			out.append({"id": "s%d,%d,%d" % [int(t["x"]), int(t["z"]), int(t["id"])], "name": t["name"], "colour": CYAN, "ops": ops, 
				"box": _tile_box(int(t["x"]), int(t["z"]), int(t["w"]), int(t["l"])), 
				"shape": [int(t["x"]), int(t["z"]), lv, int(t["w"]), int(t["l"]), int(t["id"])]})
	return out



func _npc_entry(t: Dictionary, given: Array = []) -> Dictionary:
	var n = main.npcs.npcs.get(int(t["key"]))
	if n == null or not is_instance_valid(n["node"]):
		return {}
	var ops: Array = given
	if ops.is_empty():
		for op in t["ops"]:
			var line: String = main.interact.command(t, int(op[0]))
			ops.append([String(op[1]), func(): main.net.send_line(line)])
	var at: Vector3 = (n["node"] as Node3D).global_position

	var width: float = main.npcs.footprint(int(n["id"]))

	var box: = AABB(at + Vector3( - width * 0.5 - 1.0, -0.5, - width * 0.5 - 1.0), Vector3(width + 2.0, 3.5 + width * 1.5, width + 2.0))
	return {"id": ("u" if not given.is_empty() else "n") + str(int(t["key"])), "name": t["name"], "colour": YELLOW, "ops": ops, "box": box, "body": n["visual"], 
		"swap_key": "npc:%d" % int(n["id"]) if given.is_empty() else ""}


func _take(gid: int) -> void :
	main.net.send_take(gid)
	main.world_act.take_sent[gid] = Time.get_ticks_msec()
	_near = _in_reach()
	_scan = SCAN


static func _climb_label(dir: int, lv: int) -> String:
	if absi(dir) == 1:
		return "Climb-up" if dir > 0 else "Climb-down"
	return "Climb to %s floor" % WI.FLOOR_NAMES[clampi(lv + dir, 0, 3)]



func _tile_box(x: int, z: int, w: int, l: int, tall: = 2.0) -> AABB:
	var h: float = main.player.height_at(x + w * 0.5, z + l * 0.5)
	return AABB(Vector3(x, h, - (z + l)), Vector3(w, tall, l))


static func _mesh_box(meshes: Array) -> AABB:
	var out: = AABB()
	var first: = true
	for m in meshes:
		if not is_instance_valid(m) or not (m as MeshInstance3D).visible:
			continue
		var b: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out





func _aimed() -> Dictionary:
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return {}
	var at: = _aim_point()
	var best: = {}
	var best_d: = INF
	var best_vol: = INF
	var best_exact: = false

	var looked: Array = []
	var bodies: Array = []
	for c in _near:
		var body: Variant = c.get("body")
		if body == null or not is_instance_valid(body):
			looked.append(c)
			continue
		var bb: AABB = c["box"]
		if bb.size == Vector3.ZERO or cam.is_position_behind(bb.get_center()) or not _ray_hits(cam, at, bb):
			continue
		bodies.append([cam.unproject_position(bb.get_center()).distance_to(at), c])
	bodies.sort_custom( func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	for k in mini(bodies.size(), BODY_PICKS):
		looked.append(bodies[k][1])
	for c in looked:
		var b: AABB = c["box"]
		if b.size == Vector3.ZERO:
			continue
		var look: = b
		if c.has("shape") and not c.has("meshes"):
			look = AABB(b.position - Vector3(1.0, 1.0, 1.0), b.size + Vector3(2.0, 6.0, 2.0))
		if not _ray_hits(cam, at, look):
			continue
		var d: = _exact_dist(cam, at, c)
		if d == -1.0:
			continue
		var exact: = d >= 0.0
		if not exact:
			if not _ray_hits(cam, at, b):
				continue
			d = cam.global_position.distance_to(b.get_center())

		var vol: = b.size.x * b.size.y * b.size.z
		var better: = d < best_d if exact and best_exact else (vol < best_vol * 0.8 or (vol < best_vol * 1.25 and d < best_d))
		if (exact and not best_exact) or (exact == best_exact and better):
			best_d = d
			best_vol = vol
			best_exact = exact
			best = c
	if main.player != null and bool(main.player.get("sailing_at_helm")) and (best.is_empty() or String(best.get("name", "")) == "Helm"):

		for c in _near:
			if String(c.get("name", "")) == "Sails" and not (c["ops"] as Array).is_empty() and String(c["ops"][0][0]) == "Trim":
				return c
	if not best.is_empty() and String(best.get("id", "")).begins_with("t"):
		var under: = _loc_on_ground(cam, at, best)
		if not under.is_empty():
			return under
	return best




func _loc_on_ground(cam: Camera3D, at: Vector2, tree: Dictionary) -> Dictionary:
	var o: = cam.project_ray_origin(at)
	var d: = cam.project_ray_normal(at)
	if absf(d.y) < 0.0001:
		return {}
	var tb: AABB = tree["box"]
	var trunk: = Vector2(tb.get_center().x, tb.get_center().z)
	for c in _near:
		if not String(c.get("id", "")).begins_with("l") or not c.has("box"):
			continue
		var b: AABB = c["box"]
		var t: = (b.position.y - o.y) / d.y
		if t <= 0.0:
			continue
		var g: = o + d * t
		if g.x < b.position.x or g.x > b.end.x or g.z < b.position.z or g.z > b.end.z:
			continue
		if Vector2(g.x, g.z).distance_to(trunk) < TRUNK_FOOT:
			continue
		return c
	return {}



func _exact_dist(cam: Camera3D, at: Vector2, c: Dictionary) -> float:
	if c.has("body"):
		return PosePick.ray(c["body"], cam.project_ray_origin(at), cam.project_ray_normal(at))
	if c.has("sprites"):
		return _sprite_dist(cam, at, c["sprites"])
	if c.has("meshes"):
		return _mesh_dist(cam, at, c["meshes"])
	if c.has("shape"):
		var d: = _drawn_dist(cam, at, c["shape"])
		var hidden: = _faces_dist(cam, at, _click_faces(c["shape"]))
		return hidden if hidden >= 0.0 and (d < 0.0 or hidden < d) else d
	return -2.0



func _drawn_dist(cam: Camera3D, at: Vector2, sh: Array) -> float:
	var posed: = _posed_dist(cam, at, sh)
	if posed != PosePick.NO_MODEL:
		return posed
	var meshes: = _spawned_meshes(sh)
	if not meshes.is_empty():
		return _mesh_dist(cam, at, meshes)
	var pick: Dictionary = _shape_pick(sh)
	if not pick.is_empty():
		return _shape_dist(cam, at, pick)
	return -2.0


var _click: = {}



func _click_faces(sh: Array) -> PackedVector3Array:
	var root: = _spawned_root(sh)
	if root != null and root.has_meta("place") and main.world_pack != null:
		return ((root as Node3D).global_transform * (root.get_meta("place") as Transform3D)) * main.world_pack.click_area_model(int(sh[5]))
	var key: = "%d,%d,%d,%d,%d,%d" % sh
	if _click.has(key):
		return _click[key]
	if _click.size() > 512:
		_click.clear()
	var out: = PackedVector3Array()
	if main.world_pack != null and int(sh[5]) >= 0:
		out = main.world_pack.click_area_faces(sh[0], sh[1], sh[2], sh[3], sh[4], sh[5])
		if out.is_empty():
			out = main.world_pack.click_area_faces(sh[0], sh[1], int(sh[2]) + 1, sh[3], sh[4], sh[5])
		var off: = Vector3(floori(int(sh[0]) / 64.0) * 64, 0, - floori(int(sh[1]) / 64.0) * 64)
		for i in out.size():
			out[i] += off
	_click[key] = out
	return out



static func _faces_dist(cam: Camera3D, at: Vector2, f: PackedVector3Array) -> float:
	var best: = -1.0
	if f.is_empty():
		return best
	for p in [Vector2.ZERO, Vector2(PAD, 0), Vector2( - PAD, 0), Vector2(0, PAD), Vector2(0, - PAD)]:
		var o: = cam.project_ray_origin(at + p)
		var d: = cam.project_ray_normal(at + p)
		for i in range(0, f.size() - 2, 3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(o, d, f[i], f[i + 1], f[i + 2])
			if hit != null:
				var dist: = o.distance_to(hit as Vector3)
				if best < 0.0 or dist < best:
					best = dist
	return best



func _spawned_root(sh: Array) -> Node:
	if main.world_act == null:
		return null
	for level in 4:
		var root: Variant = main.world_act.spawned.get("%d,%d,%d,%d" % [int(sh[0]), int(sh[1]), level, int(sh[5])])
		if root != null and is_instance_valid(root):
			return root
	return null



func _spawned_meshes(sh: Array) -> Array:
	var root: = _spawned_root(sh)
	return root.find_children("*", "MeshInstance3D", true, false) if root != null else []




func _posed_dist(cam: Camera3D, at: Vector2, sh: Array) -> float:
	var root: = _spawned_root(sh)
	if root == null:
		return PosePick.NO_MODEL
	var best: = PosePick.NO_MODEL
	for actor in root.get_children():
		if not String(actor.name).begins_with("LocAnimation"):
			continue
		for off in [Vector2.ZERO, Vector2(PAD, 0), Vector2( - PAD, 0), Vector2(0, PAD), Vector2(0, - PAD)]:
			var d: = PosePick.ray(actor, cam.project_ray_origin(at + off), cam.project_ray_normal(at + off))
			if d >= 0.0 and (best < 0.0 or d < best):
				best = d
			elif d == -1.0 and best == PosePick.NO_MODEL:
				best = -1.0
	return best


var debug_faces: = false


func _draw_faces() -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	for c in _near:
		var f: = PackedVector3Array()
		if c.has("body") and c["body"] != null and is_instance_valid(c["body"]):
			f = PosePick.faces(c["body"])
		elif c.has("shape") and not c.has("meshes"):
			var pick: Dictionary = _shape_pick(c["shape"])
			if not pick.is_empty():
				for p in (pick["tm"] as TriangleMesh).get_faces():
					f.append(p + (pick["off"] as Vector3))
		if c.has("shape"):
			f.append_array(_click_faces(c["shape"]))
		var col: = Color(1, 0, 0, 0.7) if c.has("body") else Color(0, 1, 0, 0.5)
		for i in range(0, f.size() - 2, 3):
			if cam.is_position_behind(f[i]) or cam.is_position_behind(f[i + 1]) or cam.is_position_behind(f[i + 2]):
				continue
			var a: = cam.unproject_position(f[i])
			var b: = cam.unproject_position(f[i + 1])
			var d: = cam.unproject_position(f[i + 2])
			draw_polyline(PackedVector2Array([a, b, d, a]), col, 1.0)


var _shapes: = {}


func _shape_pick(sh: Array) -> Dictionary:
	var key: = "%d,%d,%d,%d,%d,%d" % sh
	if _shapes.has(key):
		return _shapes[key]
	if _shapes.size() > 512:
		_shapes.clear()
	var out: = {}
	if main.world_pack != null and OS.has_feature("web"):
		var f: PackedVector3Array = main.world_pack.highlight_faces(sh[0], sh[1], sh[2], sh[3], sh[4], sh[5])
		if f.is_empty():
			f = main.world_pack.highlight_faces(sh[0], sh[1], int(sh[2]) + 1, sh[3], sh[4], sh[5])
		if not f.is_empty():
			var tm: = TriangleMesh.new()
			tm.create_from_faces(f)
			out = {"tm": tm, "off": Vector3(floori(int(sh[0]) / 64.0) * 64, 0, - floori(int(sh[1]) / 64.0) * 64)}
	elif main.world_pack != null:
		var mesh: ArrayMesh = main.world_pack.highlight_mesh(sh[0], sh[1], sh[2], sh[3], sh[4], sh[5])
		if mesh == null:
			mesh = main.world_pack.highlight_mesh(sh[0], sh[1], int(sh[2]) + 1, sh[3], sh[4], sh[5])
		if mesh != null:
			out = {"tm": mesh.generate_triangle_mesh(), "off": Vector3(floori(int(sh[0]) / 64.0) * 64, 0, - floori(int(sh[1]) / 64.0) * 64)}
	_shapes[key] = out
	return out


static func _shape_dist(cam: Camera3D, at: Vector2, pick: Dictionary) -> float:
	var tm: TriangleMesh = pick["tm"]
	var off: Vector3 = pick["off"]
	var best: = -1.0
	for p in [Vector2.ZERO, Vector2(PAD, 0), Vector2( - PAD, 0), Vector2(0, PAD), Vector2(0, - PAD)]:
		var o: = cam.project_ray_origin(at + p)
		var hit: = tm.intersect_ray(o - off, cam.project_ray_normal(at + p))
		if not hit.is_empty():
			var d: = o.distance_to((hit["position"] as Vector3) + off)
			if best < 0.0 or d < best:
				best = d
	return best



static func _sprite_dist(cam: Camera3D, at: Vector2, sprites: Array) -> float:
	var best: = -1.0
	var right: = cam.global_transform.basis.x
	right.y = 0.0
	right = right.normalized()
	for s in sprites:
		if not is_instance_valid(s):
			continue
		var sp: = s as Sprite3D
		var size: = sp.get_item_rect().size * sp.pixel_size * sp.global_transform.basis.get_scale().x
		var c: = sp.global_position
		if cam.is_position_behind(c):
			continue
		var a: = cam.unproject_position(c - right * size.x * 0.5 + Vector3.DOWN * size.y * 0.5)
		var b: = cam.unproject_position(c + right * size.x * 0.5 + Vector3.UP * size.y * 0.5)
		var rect: = Rect2(a, Vector2.ZERO).expand(b).grow(PAD)
		if rect.has_point(at):
			var d: = cam.global_position.distance_to(c)
			if best < 0.0 or d < best:
				best = d
	return best




static func _ray_hits(cam: Camera3D, at: Vector2, b: AABB) -> bool:
	var o: = cam.project_ray_origin(at)
	var d: = cam.project_ray_normal(at)
	var px: = cam.get_viewport().get_visible_rect().size.y / (2.0 * tan(deg_to_rad(cam.fov) * 0.5))
	var g: = b.grow(PAD * maxf(o.distance_to(b.get_center()), 1.0) / px)
	var t0: = 0.0
	var t1: = INF
	for i in 3:
		if absf(d[i]) < 1e-05:
			if o[i] < g.position[i] or o[i] > g.end[i]:
				return false
			continue
		var ta: = (g.position[i] - o[i]) / d[i]
		var tb: = (g.end[i] - o[i]) / d[i]
		t0 = maxf(t0, minf(ta, tb))
		t1 = minf(t1, maxf(ta, tb))
	return t0 <= t1


static var _tri: = {}



static func _mesh_dist(cam: Camera3D, at: Vector2, meshes: Array) -> float:
	var best: = -1.0
	for off in [Vector2.ZERO, Vector2(PAD, 0), Vector2( - PAD, 0), Vector2(0, PAD), Vector2(0, - PAD)]:
		var o: = cam.project_ray_origin(at + off)
		var d: = cam.project_ray_normal(at + off)
		for m in meshes:
			if not is_instance_valid(m) or not (m as MeshInstance3D).is_visible_in_tree() or (m as MeshInstance3D).mesh == null:
				continue
			var mi: = m as MeshInstance3D
			if not _tri.has(mi.mesh):
				if _tri.size() >= 256 and OS.has_feature("web"):
					_tri.clear()
				_tri[mi.mesh] = mi.mesh.generate_triangle_mesh()
			var tm: TriangleMesh = _tri[mi.mesh]
			if tm == null:
				continue
			var inv: = mi.global_transform.affine_inverse()
			var hit: = tm.intersect_ray(inv * o, inv.basis * d)
			if not hit.is_empty():
				var dist: = o.distance_to(mi.global_transform * (hit["position"] as Vector3))
				if best < 0.0 or dist < best:
					best = dist
	return best



static func _screen_rect(cam: Camera3D, b: AABB) -> Rect2:
	var r: = Rect2()
	for i in 8:
		var p: = b.get_endpoint(i)
		if cam.is_position_behind(p):
			return Rect2()
		var s: = cam.unproject_position(p)
		r = Rect2(s, Vector2.ZERO) if i == 0 else r.expand(s)
	return r



func dump() -> void :
	var cam: = get_viewport().get_camera_3d()
	var rows: Array = []
	for c in _near:
		rows.append("%s %s" % [c["name"], _screen_rect(cam, c["box"])])
	print("AIMDUMP active=%s aim=%s target=%s near=[%s] ops=[%s]" % [_active(), _aim_point(), target.get("name", "-"), "; ".join(rows), 
		", ".join(target.get("ops", []).map( func(o): return String(o[0])))])




func sweep() -> void :
	var cam: = get_viewport().get_camera_3d()
	var player = main.player
	var yaw0: float = player.cam_yaw
	_near = _in_reach()
	var ids: Array = _near.map( func(c): return c["id"])
	var stats: = {}
	for id in ids:
		stats[id] = {"hit": 0, "n": 0, "miss": []}
	for deg in range(0, 360, 15):
		player.cam_yaw = deg_to_rad(float(deg))
		for i in 3:
			await get_tree().process_frame
		_near = _in_reach()
		for c in _near:
			if not stats.has(c["id"]):
				continue
			var pts: Array = [(c["box"] as AABB).get_center()]
			if c.has("meshes"):
				var k: = 0
				for m in c["meshes"]:
					if not is_instance_valid(m) or not (m as MeshInstance3D).visible:
						continue
					var faces: PackedVector3Array = (m as MeshInstance3D).mesh.get_faces()
					for j in range(0, faces.size(), maxi(faces.size() / 12, 1)):
						pts.append((m as MeshInstance3D).global_transform * faces[j])
			for wp in pts:
				if cam.is_position_behind(wp):
					continue
				var sp: = cam.unproject_position(wp)
				if not get_viewport_rect().has_point(sp):
					continue
				_test_point = sp
				var st: Dictionary = stats[c["id"]]
				st["n"] += 1
				if _aimed().get("id", "") == c["id"]:
					st["hit"] += 1
				else:
					var why: = "outside" if not _ray_hits(cam, sp, c["box"]) else ("mesh" if c.has("meshes") and _mesh_dist(cam, sp, c["meshes"]) < 0.0 else "other")
					st[why] = int(st.get(why, 0)) + 1
					if not (st["miss"] as Array).has(deg):
						(st["miss"] as Array).append(deg)
	_test_point = Vector2(-1, -1)
	player.cam_yaw = yaw0
	for c in _near:
		var st2: Dictionary = stats.get(c["id"], {})
		if not st2.is_empty():
			print("AIMSWEEP %s %s: %d / %d aimed points picked (box behind camera %d, aim outside box %d, other thing nearer %d), missed at yaw %s" % [c["name"], c["id"], st2["hit"], st2["n"], int(st2.get("behind", 0)), int(st2.get("outside", 0)), int(st2.get("other", 0)), str(st2["miss"])])
	print("AIMSWEEP done")



static func _rows(t: Dictionary) -> String:
	var out: = ""
	for o in t["ops"]:
		out += "%s %s|" % [o[0], o[2] if o.size() > 2 else t["name"]]
	return out


func _set_target(t: Dictionary) -> void :
	t = _swap_target(t)
	if t.is_empty() and target.is_empty():
		return
	if not t.is_empty() and not target.is_empty() and t["id"] == target["id"]:
		var changed: = _rows(t) != _rows(target)
		if t.has("far") != target.has("far"):
			_glow(false)
			target = t
			sel = 0 if changed else mini(sel, (t["ops"] as Array).size() - 1)
			_glow(true)
			_box.queue_redraw()
			return
		target = t
		sel = 0 if changed else mini(sel, (t["ops"] as Array).size() - 1)
		if changed:
			_box.queue_redraw()
		return
	_glow(false)
	target = t
	sel = 0
	_glow(true)
	_box.queue_redraw()




func _swap_target(source: Dictionary, configure: = true) -> Dictionary:
	var key: = String(source.get("swap_key", ""))
	if key == "" or source.get("far", false):
		return source
	if not _swaps_loaded:
		_swaps_loaded = true
		var cf: = ConfigFile.new()
		if cf.load(_swap_file) == OK:
			for k in cf.get_section_keys("swaps") if cf.has_section("swaps") else []:
				_swaps[k] = str(cf.get_value("swaps", k))
	var current: = String(_swaps.get(key, ""))
	var t: = source.duplicate()
	var ops: Array = source["ops"].duplicate()

	for i in ops.size():
		if String(ops[i][0]) == current:
			var chosen = ops.pop_at(i)
			ops.push_front(chosen)
			break
	if configure and Input.is_key_pressed(KEY_SHIFT) and (ops.size() > 1 or current != "") and not _linking():
		var choices: Array = []
		for op in source["ops"]:
			var label: = String(op[0])
			if label.begins_with("Link:") or label.begins_with("Unlink:") or label == "Remove interaction":
				continue
			choices.append(["Left-click: " + label + (" (set)" if label == current else ""), func(): _save_swap(key, label)])
		if current != "":
			choices.append(["Reset left-click", func(): _save_swap(key, "")])
		t["ops"] = choices
		t["swapping"] = true
	else:
		t["ops"] = ops
	return t




func pick_saved(id: String) -> bool:
	for candidate in _in_reach():
		if String(candidate["id"]) != id:
			continue
		var prepared: = _swap_target(candidate, false)
		var key: = String(candidate.get("swap_key", ""))
		var current: = String(_swaps.get(key, ""))
		if current == "" or not candidate["ops"].any( func(op): return String(op[0]) == current):
			return false
		(prepared["ops"][0][1] as Callable).call()
		return true
	return false


func _save_swap(key: String, option: String) -> void :
	if option == "":
		_swaps.erase(key)
	else:
		_swaps[key] = option
	var cf: = ConfigFile.new()
	for k in _swaps:
		cf.set_value("swaps", k, _swaps[k])
	cf.save(_swap_file)

	_scan = 0.0




func _glow(on: bool) -> void :
	if not on:
		for g in _glow_on:
			if not is_instance_valid(g):
				continue
			if g is Sprite3D:
				(g as Sprite3D).modulate = Color(1, 1, 1)
			elif g.has_method("hint_glow"):
				g.hint_glow(0.0)
			else:
				(g as GeometryInstance3D).material_overlay = null
				preload("res://map_batch.gd").touch(g)
		_glow_on.clear()
		if _hl != null:
			_hl.queue_free()
			_hl = null
		return
	if target.is_empty():
		return
	for sp in target.get("sprites", []):
		if is_instance_valid(sp):
			(sp as Sprite3D).modulate = Color(1.6, 1.6, 1.6)
			_glow_on.append(sp)
	for m in target.get("meshes", []):
		if is_instance_valid(m):
			(m as GeometryInstance3D).material_overlay = _material()
			preload("res://map_batch.gd").touch(m)
			_glow_on.append(m)
	if _glow_on.is_empty():
		_glow_shape(target, _material())



func _glow_shape(t: Dictionary, mat: ShaderMaterial) -> void :
	var sh: Array = t.get("shape", [])
	if sh.is_empty() or main.world_pack == null:
		return
	var mesh: ArrayMesh = main.world_pack.highlight_mesh(sh[0], sh[1], sh[2], sh[3], sh[4], sh[5])
	if mesh == null:
		return
	_hl = MeshInstance3D.new()
	_hl.mesh = mesh
	_hl.material_override = mat
	_hl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hl.position = Vector3(floori(sh[0] / 64.0) * 64, 0, - floori(sh[1] / 64.0) * 64)
	main.add_child(_hl)



static func _material() -> ShaderMaterial:
	if _mat != null:
		return _mat
	var lift: = Shader.new()
	lift.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;\n"\
	+ "void vertex() { VERTEX += NORMAL * 0.004; }\n"\
	+ "void fragment() { float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0); ALBEDO = vec3(0.06 + 0.32 * rim); }\n"
	var edge: = Shader.new()
	edge.code = "shader_type spatial;\nrender_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;\n"\
	+ "void vertex() { VERTEX += NORMAL * 0.03; }\n"\
	+ "void fragment() { ALBEDO = vec3(1.0); ALPHA = 0.6; }\n"
	_mat = ShaderMaterial.new()
	_mat.shader = lift
	var e: = ShaderMaterial.new()
	e.shader = edge
	_mat.next_pass = e
	return _mat




func _set_hint(t: Dictionary) -> void :
	if t.is_empty() and _hint.is_empty():
		return
	if not t.is_empty() and not _hint.is_empty() and t["id"] == _hint["id"]:
		_hint = t
		return
	_glow(false)
	_hint = t
	_hint_t = 0.0
	if t.is_empty():
		return
	for sp in t.get("sprites", []):
		if is_instance_valid(sp):
			_glow_on.append(sp)
	for m in t.get("meshes", []):
		if is_instance_valid(m):
			(m as GeometryInstance3D).material_overlay = _hint_material()
			preload("res://map_batch.gd").touch(m)
			_glow_on.append(m)
	var body = t.get("body")
	if body != null and is_instance_valid(body) and body.has_method("hint_glow"):
		_glow_on.append(body)
	if _glow_on.is_empty():
		_glow_shape(t, _hint_material())


func _fade_hint(delta: float) -> void :
	if _hint.is_empty():
		return
	_hint_t += delta
	var f: = clampf(_hint_t / HINT_FADE, 0.0, 1.0)
	_hint_material().set_shader_parameter("fade", f)
	for g in _glow_on:
		if not is_instance_valid(g):
			continue
		if g is Sprite3D:
			(g as Sprite3D).modulate = Color(1, 1, 1) * (1.0 + HINT_ITEM * f)
		elif g.has_method("hint_glow"):
			g.hint_glow(HINT_BODY * f)



static func _hint_material() -> ShaderMaterial:
	if _hint_mat == null:
		var sh: = Shader.new()
		sh.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;\n"\
		+ "uniform float fade = 0.0;\n"\
		+ "void vertex() { VERTEX += NORMAL * 0.004; }\n"\
		+ "void fragment() { float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5); ALBEDO = vec3(0.012 + 0.11 * rim) * fade; }\n"
		_hint_mat = ShaderMaterial.new()
		_hint_mat.shader = sh
	return _hint_mat



func _draw_hint() -> void :
	if _hint.is_empty() or _hint_t < HINT_DELAY:
		return
	var a: = clampf((_hint_t - HINT_DELAY) / HINT_FADE, 0.0, 1.0) * 0.6
	var font: = UiFont.get_font("p11")
	var s: = "%s · %s" % [Binds.key_name("mouse"), _hint["ops"][0][0]]
	var w: = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var at: = get_viewport_rect().size * 0.5 + Vector2(0, 12.0 * US.s)
	var body = _hint.get("body")
	if body != null and is_instance_valid(body):
		var cam: = get_viewport().get_camera_3d()
		var head: Vector3 = (body as Node3D).global_position + Vector3(0, main.npcs.TAG_Y + 0.3, 0)
		if cam == null or cam.is_position_behind(head):
			return
		at = cam.unproject_position(head)
	draw_set_transform(at, 0.0, Vector2(US.s, US.s))
	draw_string(font, Vector2(1.0 - w * 0.5, 13), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0, 0, 0, a))
	draw_string(font, Vector2( - w * 0.5, 12), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.86, 0.83, 0.74, a))
	draw_set_transform(Vector2.ZERO)





func _draw() -> void :
	_draw_hint()
	if debug_faces:
		_draw_faces()
	if main == null or not main.online or main.player == null or main.player.dead or main.current_page != "" or not dot_on:
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or (main.director != null and main.director.mode != 0):
		return
	var c: = get_viewport_rect().size * 0.5
	draw_circle(c, 3.5, Color(0, 0, 0, 0.6))
	draw_circle(c, 2.2, Color(1, 1, 1, 0.95))



func _draw_box() -> void :
	if target.is_empty():
		return
	var font: = UiFont.get_font("b12")
	var small: = UiFont.get_font("p11")
	var ops: Array = target["ops"]
	var nm: String = target["name"]
	var title: = "Swap left-click" if target.get("swapping", false) else "Choose Option"
	var names: Array = []
	var ids: Array = ["i:use"] if (main.house_place != null and main.house_place.active()) else ["i:take", "i:use", "i:use_take"]
	for kid in ids:
		var kn: String = Binds.key_name(kid)
		if kn != "" and not names.has(kn):
			names.append(kn)
	var keys: = " / ".join(names) if not names.is_empty() else "Not set"
	var hint: = ("Scroll: change   %s: choose" % keys) if ops.size() > 1 else ("%s: choose" % keys)
	if target.get("swapping", false):
		hint = "Release Shift to use; %s: set" % keys
	var w: = maxf(font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 8.0, 
		small.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 8.0)
	for o in ops:
		w = maxf(w, font.get_string_size("%s %s" % [o[0], UiStyle.untag(o[2] if o.size() > 2 else nm)], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 10.0)
	var h: = ROW * (ops.size() + 1) + 4.0
	var farm_lines: = _farm_lines(target.get("farm", {}))
	for line in farm_lines:
		w = maxf(w, font.get_string_size(String(line), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 10.0)
	var fh: = FARM_H if not farm_lines.is_empty() else 0.0
	_box.size = Vector2(w, h + fh + 14.0)
	if fh > 0.0:
		_draw_farm(target["farm"], farm_lines, h, w)
	_box.draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0))
	_box.draw_rect(Rect2(1, 1, w - 2, h - 2), BODY)
	_box.draw_rect(Rect2(1, 1, w - 2, ROW), Color(0, 0, 0))
	_box.draw_string(font, Vector2(3, 14), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, BODY)
	for i in ops.size():
		var y: = ROW * (i + 1) + 2.0
		if i == sel:
			_box.draw_rect(Rect2(2, y, w - 4, ROW), BAND)
			_box.draw_rect(Rect2(2, y, w - 4, ROW), Color(1, 1, 1, 0.55), false, 1.0)
		var label: String = String(ops[i][0]) + " "
		var at: = Vector2(4, y + 13)
		_text(font, 16, at, label, YELLOW if i == sel else Color(1, 1, 1))

		var who: String = ops[i][2] if ops[i].size() > 2 else nm
		_text(font, 16, at + Vector2(font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, 0), UiStyle.untag(who), UiStyle.tag_colour(who, target["colour"]))
	_text(small, 12, Vector2(2, h + fh + 11), hint, Color(0.78, 0.78, 0.78))



func _farm_lines(f: Dictionary) -> Array:
	if f.is_empty():
		return []
	var now: = Time.get_unix_time_from_system()
	var nm: = String(f["name"])
	match String(f["phase"]):
		"grow":
			var left: = float(f["end"]) - now
			return ["%s: stage %d of %d" % [nm, int(f["stage"]), int(f["of"])], "Ready in " + _span(left) if left > 0.0 else "Ready soon"]
		"sick":
			var dies: = float(f["end"]) - now
			return ["%s: diseased" % nm, "Cure it, or it dies in " + _span(dies) if dies > 0.0 else "Dying"]
		"dead":
			return ["%s: dead" % nm, "Clear it with a spade"]
		_:
			var lives: = int(f["lives"])
			return ["%s: fully grown" % nm, "Ready to pick" if lives < 0 else "Ready to harvest, %d lives left" % lives]


func _farm_fill(f: Dictionary) -> Array:
	var now: = Time.get_unix_time_from_system()
	match String(f["phase"]):
		"grow":
			var span: = maxf(1.0, float(f["end"]) - float(f["start"]))
			return [clampf((now - float(f["start"])) / span, 0.0, 1.0), Color(0.25, 0.78, 0.3)]
		"sick":
			return [clampf(float(f["stage"] - 1) / maxf(1.0, float(f["of"] - 1)), 0.05, 1.0), Color(0.86, 0.22, 0.2)]
		"dead":
			return [0.0, Color(0.4, 0.4, 0.4)]
		_:
			return [1.0, Color(1.0, 0.8, 0.2)]



func _draw_farm(f: Dictionary, lines: Array, top: float, w: float) -> void :
	var font: = UiFont.get_font("b12")
	_box.draw_rect(Rect2(0, top, w, FARM_H), Color(0, 0, 0))
	_box.draw_rect(Rect2(1, top, w - 2, FARM_H - 1), BODY)
	_text(font, 16, Vector2(4, top + 13), String(lines[0]), Color(1, 1, 1))
	var fill: Array = _farm_fill(f)
	var bar: = Rect2(4, top + 18, w - 8, 8)
	_box.draw_rect(bar, Color(0, 0, 0, 0.7))
	_box.draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(fill[0]), bar.size.y)), fill[1])
	_box.draw_rect(bar, Color(0, 0, 0), false, 1.0)
	_text(font, 16, Vector2(4, top + 40), String(lines[1]), YELLOW)


static func _span(secs: float) -> String:
	var s: = int(ceil(secs))
	if s >= 3600:
		return "%d h %d min" % [s / 3600, (s % 3600) / 60]
	if s >= 60:
		return "%d min" % int(ceil(s / 60.0))
	return "%d s" % s


func _text(font: Font, size: int, at: Vector2, s: String, col: Color) -> void :
	_box.draw_string(font, at + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0))
	_box.draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
