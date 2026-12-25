extends RefCounted






const Ground: = preload("res://ground.gd")
const Interact: = preload("res://interact.gd")
const WI: = preload("res://world_interact.gd")
const LOOK: = 0.2
const TOO_FAR: = "You need to be closer to do that!"
const REACH: = 64.0
const ROW_TALL: = 2.0
const ITEM_TALL: = 0.9
const WALL_TALL: = 2.6
const WALL_SLACK: = 0.05
const INSET: = 0.2
const WIDE: = 16.0
const GROUND_SLACK: = 0.6

var main: Node3D
var _wait: = 0.0
var _found: = {}
var _index: = {}
var _indexed: = false
var _keys: = {}
var _banks: = {}
var _banks_n: = -1
var _piles: = {}
var _piles_of: Variant = null



func look(delta: float, at: Vector2, near: Array) -> Dictionary:
	_wait -= delta
	if _wait <= 0.0:
		_wait = LOOK
		_found = pick(at, near)
	return _found


func clear() -> void :
	_found = {}


func pick(at: Vector2, near: Array) -> Dictionary:
	var cam: Camera3D = main.get_viewport().get_camera_3d()
	if cam == null:
		return {}
	return pick_ray(cam, at, cam.project_ray_origin(at), cam.project_ray_normal(at), near)



func pick_ray(cam: Camera3D, at: Vector2, o: Vector3, d: Vector3, near: Array) -> Dictionary:
	_indexed = false
	var skip: = {}
	for c in near:
		skip[c["id"]] = true
	var mode: = _mode()
	var lv: int = main.player.level
	var best: = {"d": INF}
	if mode["npc"]:
		_npcs(o, d, mode, skip, best)
	if mode["player"]:
		_players(o, d, mode, skip, best)
	_march(cam, at, o, d, lv, mode, skip, best)
	if not best.has("make"):
		return {}
	return (best["make"] as Callable).call()


func too_far() -> void :
	if main.chat != null:
		main.chat.add_message(TOO_FAR)



func _mode() -> Dictionary:
	if main.world_act.use_slot >= 0:
		return {"label": "Use %s ->" % main.world_act.use_name, "id": "u", "npc": true, "player": true, "loc": true, "item": false}
	var spell: int = main.side.armed_target_spell() if main.side != null else -1
	if spell >= 0:
		var row: Array = main.side._util_row(spell)
		var on_npcs: = int(row[6]) == 3
		return {"label": "Cast %s ->" % str(row[1]), "id": "s", "npc": on_npcs, "player": false, "loc": not on_npcs, "item": false}
	return {"label": "", "id": "", "npc": true, "player": true, "loc": true, "item": true}


func _entry(id: String, name: String, colour: Color, labels: Array, box: AABB, extra: = {}) -> Dictionary:
	var ops: Array = []
	for l in labels:
		ops.append([l[0], too_far, l[1]] if l is Array else [String(l), too_far])
	var e: = {"id": id, "name": name, "colour": colour, "ops": ops, "box": box, "far": true}
	e.merge(extra)
	return e


func _offer(best: Dictionary, dist: float, make: Callable) -> void :
	if dist < float(best["d"]):
		best["d"] = dist
		best["make"] = make



static func _enter(o: Vector3, d: Vector3, b: AABB) -> float:
	var t0: = 0.0
	var t1: = INF
	for i in 3:
		if absf(d[i]) < 1e-05:
			if o[i] < b.position[i] or o[i] > b.end[i]:
				return -1.0
			continue
		var ta: = (b.position[i] - o[i]) / d[i]
		var tb: = (b.end[i] - o[i]) / d[i]
		t0 = maxf(t0, minf(ta, tb))
		t1 = minf(t1, maxf(ta, tb))
	return t0 if t0 <= t1 else -1.0




func _npcs(o: Vector3, d: Vector3, mode: Dictionary, skip: Dictionary, best: Dictionary) -> void :
	var npcs = main.npcs
	for key in npcs.npcs:
		var n: Dictionary = npcs.npcs[key]
		var node = n.get("node")
		if node == null or not is_instance_valid(node):
			continue
		var v: Vector3 = (node as Node3D).global_position - o
		var ahead: = v.dot(d)
		if ahead < 0.0:
			continue
		var off: = (v - d * ahead).length_squared()
		if off > WIDE * WIDE:
			continue
		var w: = maxf(1.0, float(npcs.footprint(int(n["id"]))))
		if off > (w * 1.7 + 2.0) * (w * 1.7 + 2.0):
			continue
		var at: = v + o
		var box: = AABB(at - Vector3(w * 0.5, 0.0, w * 0.5), Vector3(w, 1.0 + w, w))
		var t: = _enter(o, d, box)
		if t < 0.0 or t >= float(best["d"]) or npcs.is_pet(int(key)) or npcs.off_floor(n) or npcs.hidden(n) or bool(n.get("lying", false)):
			continue
		var id: = ("n" if mode["id"] == "" else "u") + str(int(key))
		if skip.has(id):
			continue
		var raw = npcs.ops.get(str(int(n["id"])))
		var labels: Array = [mode["label"]]
		if mode["label"] == "":
			if raw == null or main.interact._first_op(raw) in ["Attack", "Charge"]:
				continue
			labels = main.interact._ops_of(raw).map( func(op): return op[1])
			if labels.is_empty():
				continue
		var nm: = String(npcs.names.get(int(n["id"]), "?"))
		_offer(best, t, func(): return _entry(id, nm, Color(1, 1, 0), labels, box))


func _players(o: Vector3, d: Vector3, mode: Dictionary, skip: Dictionary, best: Dictionary) -> void :
	for slot in main.npcs.others:
		var p: Dictionary = main.npcs.others[slot]
		var node = p.get("node")
		if node == null or not is_instance_valid(node):
			continue
		var at: Vector3 = (node as Node3D).global_position
		var ahead: = (at - o).dot(d)
		if ahead < 0.0 or (at - o - d * ahead).length_squared() > 9.0:
			continue
		var box: = AABB(at - Vector3(0.5, 0.0, 0.5), Vector3(1.0, 2.0, 1.0))
		var t: = _enter(o, d, box)
		var id: = ("p" if mode["id"] == "" else "up") + str(int(slot))
		if t < 0.0 or t >= float(best["d"]) or skip.has(id) or main.npcs.off_floor(p) or main.npcs.hidden(p):
			continue
		var nm: = str(main.npcs.player_info.get(slot, {}).get("name", ""))
		if nm == "":
			continue
		var labels: Array = [mode["label"]]
		if mode["label"] == "":
			labels = ["Trade with"]
			if main.player_card != null:
				labels.append("Lookup")
			for extra in main.aim.player_ops.get(str(int(slot)), []) if main.aim != null else []:
				labels.append(str(extra[0]))
			var spell: int = main.side.armed_player_spell() if main.side != null else -1
			if spell >= 0:
				labels.push_front("Cast " + str(main.side._util_row(spell)[1]))
		_offer(best, t, func(): return _entry(id, nm, Color(1, 1, 1), labels, box))




func _march(cam: Camera3D, at: Vector2, o: Vector3, d: Vector3, lv: int, mode: Dictionary, skip: Dictionary, best: Dictionary) -> void :
	var player = main.player
	if mode["item"]:
		_read_piles()
	_read_banks()
	var reach: float = minf(main._object_range(), REACH)
	if mode["label"] == "":
		_others(o, d, lv, reach, skip, best)
	var from: = maxf(0.0, Vector2(o.x, o.z).distance_to(player.pos) - 0.5)
	var flat: = Vector2(d.x, d.z).length()
	if flat < 0.001:
		return
	var tx: = floori(o.x)
	var tz: = floori( - o.z)
	var sx: = 1 if d.x > 0.0 else -1
	var sz: = 1 if d.z < 0.0 else -1
	var ddx: = absf(1.0 / d.x) if absf(d.x) > 1e-05 else INF
	var ddz: = absf(1.0 / d.z) if absf(d.z) > 1e-05 else INF
	var mx: = (float(tx + 1) - o.x if sx > 0 else o.x - float(tx)) * ddx
	var mz: = (float(tz + 1) + o.z if sz > 0 else - o.z - float(tz)) * ddz
	var t: = 0.0
	var ends: = INF
	var steps: = 0
	var square: = Vector2i(1 << 20, 0)
	var rows: = {}
	var flags: = PackedInt32Array()
	while t * flat < reach + from and t <= ends and t < float(best["d"]):
		if (tx >> 6) != square.x or (tz >> 6) != square.y:
			square = Vector2i(tx >> 6, tz >> 6)
			rows = _square_rows(square) if mode["loc"] else {}
			flags = player.regions.get(Vector3i(square.x, square.y, lv), {}).get("flags", PackedInt32Array())
		_tile(cam, at, o, d, Vector3i(tx, tz, lv), rows, mode, skip, best)
		steps += 1
		if t * flat >= from:
			if steps % 3 == 0:
				var g: float = player.height_at(o.x + d.x * t, - (o.z + d.z * t))
				if o.y + d.y * t < g:
					ends = minf(ends, t + GROUND_SLACK)
		var nx: = tx
		var nz: = tz
		var nt: = 0.0
		if mx < mz:
			nt = mx
			mx += ddx
			nx += sx
		else:
			nt = mz
			mz += ddz
			nz += sz
		var f: int = flags[((tx & 63) << 6) + (tz & 63)] if not flags.is_empty() else 0
		if f & 15 != 0 and nt * flat >= from and _wall(f, tx, tz, nx, nz):
			var h: float = o.y + d.y * nt - player.height_at(o.x + d.x * nt, - (o.z + d.z * nt))
			if h < _wall_top(tx, tz, nx, nz, lv):
				ends = minf(ends, nt + WALL_SLACK)
		t = nt
		tx = nx
		tz = nz
	if float(best["d"]) > ends:
		best.erase("make")



func _wall(f: int, ax: int, az: int, bx: int, bz: int) -> bool:
	if main.player.cam_through.has(Vector2i(ax, az)) or main.player.cam_through.has(Vector2i(bx, bz)):
		return false
	return (bx > ax and f & 2 != 0) or (bx < ax and f & 8 != 0) or (bz > az and f & 1 != 0) or (bz < az and f & 4 != 0)


func _wall_top(ax: int, az: int, bx: int, bz: int, lv: int) -> float:
	var low = main.player.low_tops
	var top: = minf(float(low.at((ax * 16384 + az) * 4 + lv, 9999)), float(low.at((bx * 16384 + bz) * 4 + lv, 9999))) / 64.0
	return minf(top, WALL_TALL)




func _tile(cam: Camera3D, at: Vector2, o: Vector3, d: Vector3, tile: Vector3i, rows: Dictionary, mode: Dictionary, skip: Dictionary, best: Dictionary) -> void :
	if mode["item"] and not _piles.is_empty():
		var pile = _piles.get(Vector2i(tile.x, tile.y))
		if pile != null:
			_pile(cam, at, o, d, tile, pile, skip, best)
	if not mode["loc"]:
		return
	var here: Array = rows.get(tile, [])
	for row in here:
		_row(o, d, tile.z, row, mode, skip, best)

	if _banks.has(tile) and not mode["label"]:
		_bank(o, d, _banks[tile], skip, best)
	var key = _keys.get(tile)
	if key == null:
		if _keys.size() > 20000:
			_keys.clear()
		key = "%d,%d,%d" % [tile.x, tile.y, tile.z]
		_keys[tile] = key
	if main.doors.has(key):
		_door(o, d, key, mode, skip, best)
	elif main.resources.has(key) and tile.z == 0:
		_resource(o, d, key, mode, skip, best)
	elif tile.z == 0 and main.ranges.has(key):
		_range(o, d, tile, key, mode, skip, best)
	elif main.climbs.has(key) and mode["label"] == "":
		if here.is_empty():
			_bare_climb(o, d, tile, key, skip, best)


func _tile_box(x: int, z: int, w: int, l: int, tall: float) -> AABB:
	return AABB(Vector3(x, main.player.height_at(x + w * 0.5, z + l * 0.5), - (z + l)), Vector3(w, tall, l))



func _row(o: Vector3, d: Vector3, lv: int, row: Array, mode: Dictionary, skip: Dictionary, best: Dictionary) -> void :
	var x: = int(row[0])
	var z: = int(row[1])
	var w: = int(row[4])
	var l: = int(row[5])
	var full: = _tile_box(x, z, w, l, ROW_TALL)
	var grow: = _margin(row)
	if grow > 0.0:
		grow += INSET

		var h: Callable = main.player.height_at
		var low: = minf(minf(h.call(x - grow, z - grow), h.call(x + w + grow, z - grow)), minf(h.call(x - grow, z + l + grow), h.call(x + w + grow, z + l + grow)))
		low = minf(low, full.position.y)
		full = AABB(Vector3(full.position.x - grow, low, full.position.z - grow), full.size + Vector3(grow * 2.0, full.position.y - low, grow * 2.0))
	if _enter(o, d, full) < 0.0:
		return
	var key: = "%d,%d,%d" % [x, z, lv]
	var inner: = full
	if not main.doors.has(key):
		inner = AABB(full.position + Vector3(INSET, 0.0, INSET), full.size - Vector3(INSET * 2.0, 0.0, INSET * 2.0))
	var t: = _enter(o, d, inner)
	if t < 0.0 or t >= float(best["d"]):
		return
	if not main.player.regions.has(Vector3i(floori(x / 64.0), floori(z / 64.0), lv)) and not main.player.regions.has(Vector3i(floori(x / 64.0), floori(z / 64.0), 0)):
		return
	var it = main.interact
	if it.gone.has("%d,%d,%d,%d" % [x, z, lv, int(row[3])]):
		return
	if main.doors.has(key) or (main.resources.has(key) and lv == 0) or _banks.has(Vector3i(x, z, lv)) or (main.ranges.has(key) and lv == 0):
		if mode["label"] == "":
			return
	var def = it.defs.get(str(int(row[3])))
	if def == null:
		return
	var labels: Array = [mode["label"]]
	var id: = "l%d,%d,%d" % [x, z, int(row[3])]
	if mode["label"] != "":
		id = ("u" if mode["id"] == "u" else "s") + id.substr(1)
	var name: = String(def[0])
	var extra: = {}
	if mode["label"] == "":
		var ops: Array = it.row_ops(row, def)
		if ops.is_empty():
			return
		labels = ops.map( func(op): return op[1])
		var climb: Dictionary = _climb(key, labels)
		if not climb.is_empty():
			id = "c" + key
			name = climb["name"]
			labels = climb["labels"]
		else:
			var fk: = "%d,%d" % [x, z]
			if main.world_act.farm.has(fk):
				extra["farm"] = main.world_act.farm[fk]
	if skip.has(id):
		return
	_offer(best, t, func(): return _entry(id, name, Color(0, 1, 1), labels, full, extra))



func _margin(row: Array) -> float:
	return main.world_pack.click_area_margin(int(row[3])) if main.world_pack != null else 0.0



func _climb(key: String, labels: Array) -> Dictionary:
	if not main.climbs.has(key):
		return {}
	var info: Dictionary = main.world_act.climb_info(key)
	if info.is_empty():
		return {}
	var up: = labels.has("Climb") or labels.has("Climb-up")
	var down: = labels.has("Climb") or labels.has("Climb-down")
	if (up and not info["up"]) or (down and not info["down"]):
		return {}
	return {"name": info["name"], "labels": main.world_act.climb_choices(info).map( func(c): return main.aim._climb_label(int(c[1]), main.player.level))}



func _bare_climb(o: Vector3, d: Vector3, tile: Vector3i, key: String, skip: Dictionary, best: Dictionary) -> void :
	if skip.has("c" + key):
		return
	var c: Dictionary = main.climbs[key]
	var info: Dictionary = main.world_act.climb_info(key)
	if info.is_empty():
		return
	var box: = _tile_box(tile.x, tile.y, int(c["w"]), int(c["l"]), 2.5)
	var t: = _enter(o, d, box)
	if t < 0.0:
		return
	var labels: Array = main.world_act.climb_choices(info).map( func(ch): return main.aim._climb_label(int(ch[1]), main.player.level))
	_offer(best, t, func(): return _entry("c" + key, info["name"], Color(0, 1, 1), labels, box))



func _others(o: Vector3, d: Vector3, lv: int, reach: float, skip: Dictionary, best: Dictionary) -> void :
	var me: Vector2 = main.player.pos
	if not skip.has("cave"):
		for way in [["Enter", WI.CAVE_DOOR], ["Escape", WI.CAVE_EXIT]]:
			var label: String = way[0]
			var at: Vector2 = way[1]
			var open: bool = main.cave_look.cave_wave == 0 if label == "Enter" else main.CAVE_BOX.has_point(Vector2(me.x, - me.y))
			if not open or Vector2(at.x, - at.y).distance_to(me) > reach:
				continue
			var box: = _tile_box(int(at.x) - 1, int(at.y) - 1, 3, 3, 3.0)
			var t: = _enter(o, d, box)
			if t >= 0.0:
				_offer(best, t, func(): return _entry("cave", "Cave entrance", Color(0, 1, 1), [label], box))
	for k in main.interact.added:
		var a: Dictionary = main.interact.added[k]
		var id: = "l%d,%d,-1" % [int(a["x"]), int(a["z"])]
		if int(a["level"]) != lv or skip.has(id) or Vector2(float(a["x"]), - float(a["z"])).distance_to(me) > reach:
			continue
		var box: = _tile_box(int(a["x"]), int(a["z"]), 1, 1, ROW_TALL)
		var t: = _enter(o, d, box)
		if t >= 0.0:
			_offer(best, t, func(): return _entry(id, a["name"], Color(0, 1, 1), [a["op"]], box))


func _bank(o: Vector3, d: Vector3, b: Dictionary, skip: Dictionary, best: Dictionary) -> void :
	var box: = _tile_box(int(b["x"]), int(b["z"]), int(b["w"]), int(b["l"]), ROW_TALL)
	var t: = _enter(o, d, box)
	var id: = "b%d,%d" % [int(b["x"]), int(b["z"])]
	if t >= 0.0 and not skip.has(id):
		_offer(best, t, func(): return _entry(id, b["n"], Color(0, 1, 1), ["Bank"], box))


func _door(o: Vector3, d: Vector3, key: String, mode: Dictionary, skip: Dictionary, best: Dictionary) -> void :
	if main.loc_gone.has("door:" + key) or mode["label"] != "":
		return
	var door: Dictionary = main.doors[key]
	var ms: Array = door["o"] if door["open"] else door["c"]
	var box: AABB = main.aim._mesh_box(ms)
	var t: = _enter(o, d, box) if box.size != Vector3.ZERO else -1.0
	var id: = "d%s,%s" % [key, door["open"]]
	if t >= 0.0 and not skip.has(id):
		_offer(best, t, func(): return _entry(id, "Door", Color(0, 1, 1), ["Close" if door["open"] else "Open"], box, {"meshes": ms}))


func _resource(o: Vector3, d: Vector3, key: String, mode: Dictionary, skip: Dictionary, best: Dictionary) -> void :
	var r: Dictionary = main.resources[key]
	if mode["label"] != "" or r["depleted"] or r.get("gone", false):
		return
	var box: AABB = main.aim._mesh_box(r["a"])
	var t: = _enter(o, d, box) if box.size != Vector3.ZERO else -1.0
	if t >= 0.0 and not skip.has("t" + key):
		_offer(best, t, func(): return _entry("t" + key, r["name"], Color(0, 1, 1), [r["verb"]], box, {"meshes": r["a"]}))


func _range(o: Vector3, d: Vector3, tile: Vector3i, key: String, mode: Dictionary, skip: Dictionary, best: Dictionary) -> void :
	var box: = _tile_box(tile.x, tile.y, 1, 1, 1.5)
	var t: = _enter(o, d, box)
	var id: = ("ur" if mode["id"] == "u" else "r") + key
	if t >= 0.0 and not skip.has(id) and mode["id"] != "s":
		_offer(best, t, func(): return _entry(id, main.ranges[key], Color(0, 1, 1), [mode["label"] if mode["label"] != "" else "Cook"], box))


func _pile(cam: Camera3D, at: Vector2, o: Vector3, d: Vector3, tile: Vector3i, gids: Array, skip: Dictionary, best: Dictionary) -> void :
	var id: = "g%d,%d" % [tile.x, tile.y]
	var box: = _tile_box(tile.x, tile.y, 1, 1, ITEM_TALL).grow(0.1)
	if skip.has(id) or _enter(o, d, box) < 0.0:
		return
	var kinds: = {}
	var sprites: Array = []
	for gid in gids:
		var it = main.ground.items.get(gid)
		if it == null or Time.get_ticks_msec() - int(main.world_act.take_sent.get(gid, -10000)) < main.aim.TAKE_HIDE_MS:
			continue
		if not sprites.has(it["sprite"]):
			sprites.append(it["sprite"])
		var kind: = "%d,%d" % [int(it["item"]), int(it["count"])]
		if not kinds.has(kind):
			kinds[kind] = []
		kinds[kind].append(gid)
	if kinds.is_empty() or cam == null:
		return
	var t: float = main.aim._sprite_dist(cam, at, sprites)
	if t < 0.0 or cam.global_position.distance_to((sprites[0] as Node3D).global_position) > Ground.ICON_RANGE:
		return
	var labels: Array = []
	for kind in kinds:
		if labels.size() >= main.aim.GROUND_ROWS:
			break
		var nm: String = main.ground.describe(kinds[kind][0])
		if kinds[kind].size() > 1:
			nm += " (x%d)" % kinds[kind].size()
		labels.append([str(main.items_ui.meta.get(int(main.ground.items[kinds[kind][0]]["item"]), {}).get("g", "Take")), nm])
	var colour: = Color(1, 0.565, 0.251)
	var setups = main.loot_tracker.get("setups") if main.loot_tracker != null else null
	if setups != null:
		for kind in kinds:
			if setups.ground_pick(int(main.ground.items[kinds[kind][0]]["item"])) > 0:
				colour = setups.ground_colour()
				break
	_offer(best, t, func(): return _entry(id, labels[0][1], colour, labels, box, {"sprites": sprites}))






func _square_rows(sq: Vector2i) -> Dictionary:
	var ix = _index.get(sq)
	if ix == null and _indexed:
		return {}
	var rows: Array = main.interact._region(sq.x, sq.y)
	if ix != null and int(ix["n"]) == rows.size() and (rows.is_empty() or is_same(ix["last"], rows[-1])):
		return ix["tiles"]
	if _indexed:
		return ix["tiles"] if ix != null else {}
	_indexed = true
	var tiles: = {}
	for row in rows:
		var m: = ceili(_margin(row) - 0.05)
		for dx in range( - m, int(row[4]) + m):
			for dz in range( - m, int(row[5]) + m):
				var k: = Vector3i(int(row[0]) + dx, int(row[1]) + dz, int(row[2]))
				if not tiles.has(k):
					tiles[k] = []
				(tiles[k] as Array).append(row)
	if _index.size() > 64:
		_index.clear()
	_index[sq] = {"n": rows.size(), "last": rows[-1] if not rows.is_empty() else null, "tiles": tiles}
	return tiles


func _read_banks() -> void :
	if _banks_n == main.banks.size():
		return
	_banks_n = main.banks.size()
	_banks.clear()
	for b in main.banks:
		for dx in int(b["w"]):
			for dz in int(b["l"]):
				_banks[Vector3i(int(b["x"]) + dx, int(b["z"]) + dz, int(b["level"]))] = b


func _read_piles() -> void :
	var gids: Array = main.ground.sorted_gids()
	if is_same(gids, _piles_of):
		return
	_piles_of = gids
	_piles.clear()
	for gid in gids:
		var it: Dictionary = main.ground.items[gid]
		var k: = Vector2i(floori(it["x"]), floori(it["y"]))
		if not _piles.has(k):
			_piles[k] = []
		(_piles[k] as Array).append(gid)
