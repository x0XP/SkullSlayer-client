extends Node







const WallReach: = preload("res://wall_reach.gd")

var added: = {}
const LOC_REACH: = 2.1


const LOC_REACH_ID: = {10087: 10.0, 10088: 10.0, 10089: 10.0, 47593: 4.0, 60760: 4.5, 60763: 4.5, 30282: 5.0, 14894: 3.5, 14937: 2.6, 62257: 5.6, 56246: 3.0, -73004: 4.0, 61117: 4.5}

const YAMA_STONES: = [Vector2i(1477, 10085), Vector2i(1477, 10088), Vector2i(1478, 10082), Vector2i(1478, 10091), Vector2i(1479, 10079), Vector2i(1479, 10085), 
	Vector2i(1479, 10088), Vector2i(1479, 10094), Vector2i(1480, 10082), Vector2i(1480, 10091), Vector2i(1481, 10085), Vector2i(1481, 10088)]




static func stone_under(me: Vector2) -> Vector2i:
	var best: = Vector2i(floori(me.x), floori( - me.y))
	var best_d: = 1.2
	for st in YAMA_STONES:
		var d: = Vector2(me.x, - me.y).distance_to(Vector2(st.x + 0.5, st.y + 0.5))
		if d <= best_d:
			best_d = d
			best = st
	return best



static func stone_jumpable(me: Vector2, x: int, z: int) -> bool:
	var from: = stone_under(me)
	if z == from.y and absi(x - from.x) == 2:
		return true
	var aside: = 1 if YAMA_STONES.has(from) else 3
	return z - from.y >= 1 and z - from.y <= 3 and absi(x - from.x) <= aside


const GATHER_REACH: = 1.2
const NPC_REACH: = 1.8
const USE_REACH: = {1996: 9.0, 10087: 10.0, 10088: 10.0, 10089: 10.0}
const GANG_REACH: = 14.0


const GANGWAYS: = [59719, 62397, 62398]
static var aboard: = false
const LOC_ATTACK: = ["Tunnel"]

const LOC_ATTACK_IDS: = [41652]
const SKIP_OPS: = ["Examine", "Attack", "Report", "hidden", "Hidden"]

var npcs: Node3D
var defs: = {}
var locs: = {}
var _tried: = {}
var gone: = {}


func load_assets() -> void :
	var f: = FileAccess.open("res://assets/locdefs.json", FileAccess.READ)
	if f != null:
		defs = JSON.parse_string(f.get_as_text())



func _region(rx: int, ry: int) -> Array:
	var key: = "%d,%d" % [rx, ry]
	if locs.has(key):
		return locs[key]
	if _tried.has(key):
		return []
	_tried[key] = true
	var path: = "res://assets/locops/%d_%d.json" % [rx, ry]
	var rows: Array = []
	if FileAccess.file_exists(path):
		var f: = FileAccess.open(path, FileAccess.READ)
		if f != null:
			rows = JSON.parse_string(f.get_as_text())
	locs[key] = rows
	WallReach.know(rows)
	return rows


var _scene_keys: = []
var _scene_defs: = {}




func set_scene(rows: Array, names: Dictionary) -> void :
	for key in _scene_keys:
		locs.erase(key)
		_tried.erase(key)
	for id in _scene_defs:
		if _scene_defs[id] == null:
			defs.erase(id)
		else:
			defs[id] = _scene_defs[id]
	_scene_keys.clear()
	_scene_defs.clear()
	for row in rows:
		var key: = "%d,%d" % [floori(float(row[0]) / 64.0), floori(float(row[1]) / 64.0)]
		if not _scene_keys.has(key):
			_scene_keys.append(key)
			_tried[key] = true
			locs[key] = []
		locs[key].append(row)
	for id in names:
		_scene_defs[id] = defs.get(id)
		defs[id] = names[id]





func targets(pos: Vector2, level: int, for_use: = false, use_item: = -1) -> Array:
	var out: Array = []
	var north: = - pos.y
	var rx: = floori(pos.x / 64.0)
	var ry: = floori(north / 64.0)
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			for row in _region(rx + dx, ry + dy):
				if int(row[2]) != level:
					continue
				var x: = float(row[0])
				var z: = float(row[1])
				var w: = float(row[4])
				var l: = float(row[5])
				var cx: = clampf(pos.x, x, x + w)
				var cz: = clampf(north, z, z + l)
				var d: = Vector2(pos.x, north).distance_to(Vector2(cx, cz))
				var gang: = aboard and is_gangway(int(row[3]))


				var royal_exit: = not for_use and int(row[3]) == 55987 and Rect2(2909, 9561, 5, 13).has_point(Vector2(pos.x, north))
				if not royal_exit and d > (GANG_REACH if gang else float(USE_REACH.get(int(row[3]), LOC_REACH)) if for_use else float(LOC_REACH_ID.get(int(row[3]), LOC_REACH))):
					continue
				if int(row[3]) == 56246 and not for_use and not stone_jumpable(pos, int(row[0]), int(row[1])):
					continue
				if not gone.is_empty() and gone.has("%d,%d,%d,%d" % [int(row[0]), int(row[1]), int(row[2]), int(row[3])]):
					continue
				var def = defs.get(str(int(row[3])))
				if def == null:
					continue
				var ops: = row_ops(row, def)
				if ops.is_empty() and not for_use:
					continue
				if not royal_exit and not open_way(pos, int(x), int(z), int(w), int(l), int(row[3])):
					continue
				if not for_use and d > GATHER_REACH and is_gather(ops):
					continue
				out.append({"kind": "loc", "name": String(def[0]), "ops": ops, "dist": d, "x": int(row[0]), "z": int(row[1]), "level": level, 
					"w": int(w), "l": int(l), "id": int(row[3]), "model_id": int(def[2]) if def.size() > 2 else int(row[3])})
				if row.size() > 6:
					out[-1]["send"] = row[6]
	for k in added:
		var a: Dictionary = added[k]
		if int(a["level"]) != level:
			continue
		var nx: = clampf(pos.x, float(a["x"]), float(a["x"]) + 1.0)
		var nz: = clampf(north, float(a["z"]), float(a["z"]) + 1.0)
		var ad: = Vector2(pos.x, north).distance_to(Vector2(nx, nz))
		if ad <= LOC_REACH and open_way(pos, int(a["x"]), int(a["z"])):
			out.append({"kind": "loc", "name": a["name"], "ops": [[1, a["op"]]], "dist": ad, "x": int(a["x"]), "z": int(a["z"]), "level": level, 
				"w": 1, "l": 1, "id": -1, "added": a["op"]})
	if npcs != null:
		for key in npcs.npcs:
			if npcs.is_pet(int(key)):
				continue
			var n: Dictionary = npcs.npcs[key]
			if npcs.off_floor(n) or npcs.hidden(n) or bool(n.get("lying", false)):
				continue
			var p3: Vector3 = (n["node"] as Node3D).position
			var half: float = npcs.footprint(int(n["id"])) * 0.5
			var closest: = Vector2(clampf(pos.x, p3.x - half, p3.x + half), clampf(pos.y, p3.z - half, p3.z + half))
			var d: = closest.distance_to(pos)



			var reach: = 18.0 if int(n["id"]) in range(15153, 15160) else 16.0 if int(n["id"]) in [15096, 15100, 15107] else 4.0 if int(n["id"]) == 124 else 10.0 if int(n["id"]) in [493, 496, 5534] else 7.0 if int(n["id"]) == 15741 else NPC_REACH

			if for_use and use_item == 23907 and int(n["id"]) in [9049, 9051]:
				reach = 10.0
				d = maxf(0.0, maxf(absf(pos.x - p3.x) - half, absf(pos.y - p3.z) - half))
			if d > reach:
				continue
			var raw = ["Hand in rocks", "Check sentence"] if int(key) == 6999951 else npcs.ops.get(str(int(n["id"])))
			if raw == null:
				if not for_use:
					continue
				raw = []
			var ops: = _ops_of(raw)
			if ops.is_empty() and not for_use:
				continue
			out.append({"kind": "npc", "name": String(npcs.names.get(int(n["id"]), "?")), "ops": ops, "dist": d, "key": int(key), "type": int(n["id"]), 
				"attackable": _first_op(raw) in ["Attack", "Charge"]})
	if not for_use:
		_hub_seats(out, pos, level)
	_water(out, pos, level)
	out.sort_custom( func(a, b): return float(a["dist"]) < float(b["dist"]))
	return out



func open_way(pos: Vector2, x: int, z: int, w: = 1, l: = 1, id: = -1) -> bool:
	return aboard or not is_inside_tree() or WallReach.clear(get_parent().get("player"), pos, x, z, w, l, id)



func _hub_seats(out: Array, pos: Vector2, level: int) -> void :
	if level != 0 or not is_inside_tree():
		return
	var hub = get_parent().get("hub")
	if hub == null:
		return
	for key in hub.seats:
		var spots: Array = hub.seats[key]
		var near: = INF
		var low: = Vector2(INF, INF)
		var high: = Vector2( - INF, - INF)
		for spot in spots:
			var at: = Vector2(spot.x, spot.y)
			near = minf(near, at.distance_to(Vector2(pos.x, - pos.y)))
			low = low.min(at - Vector2(0.5, 0.5))
			high = high.max(at + Vector2(0.5, 0.5))
		if near > LOC_REACH or not spots.any( func(s): return open_way(pos, floori(s.x), floori(s.y))):
			continue
		out.append({"kind": "loc", "name": "Bench", "ops": [[1, "Sit-on"]], "dist": near, "hubseat": key, 
			"x": floori(low.x), "z": floori(low.y), "level": 0, "w": ceili(high.x) - floori(low.x), "l": ceili(high.y) - floori(low.y), "id": -73003})




const WATER_ID: = -73002
const WATER_REACH: = 2.6

func _water(out: Array, pos: Vector2, level: int) -> void :
	if level != 0 or aboard:
		return
	for t in out:
		if String(t["name"]).to_lower().contains("fishing spot"):
			return
	var wp = get_parent().get("world_pack") if is_inside_tree() else null
	if wp == null:
		return

	var w: = Vector2i(-1, -1)
	var pl = get_parent().get("player")
	if pl != null:
		var look: = Vector2(sin(float(pl.facing)), - cos(float(pl.facing)))
		var d: = 1.0
		while w.x < 0 and d <= WATER_REACH:
			w = wp.nearest_water(pos.x + look.x * d, - pos.y + look.y * d, 0, 0.5)
			d += 0.5
	if w.x < 0:
		w = wp.nearest_water(pos.x, - pos.y, 0, WATER_REACH)
	if w.x < 0:
		return

	out.append({"kind": "loc", "name": "Water", "ops": [[1, "Fish"]], "dist": Vector2(pos.x, - pos.y).distance_to(Vector2(w.x + 0.5, w.y + 0.5)) + 0.5, 
		"x": w.x, "z": w.y, "level": 0, "w": 1, "l": 1, "id": WATER_ID})



func row_ops(row: Array, def: Array) -> Array:
	if aboard and is_gangway(int(row[3])):
		return [[1, "Disembark"]]
	var ops: = _ops_of(def[1], String(def[0]), int(row[3]))

	if int(row[3]) in [37339, 37337, 36079, 35982]:
		for i in ops.size():
			if ops[i][1] == "Quick-pass":
				ops.push_front(ops.pop_at(i))
				break
	return ops


static func is_gangway(id: int) -> bool:
	return (id >= 59835 and id <= 59893) or GANGWAYS.has(id)



static func is_gather(ops: Array) -> bool:
	for op in ops:
		var o: = String(op[1])
		if o.begins_with("Chop") or o == "Mine":
			return true
	return false




var _footprints: = {}


func footprint(x: int, z: int, level: int) -> Vector2i:
	var key: = Vector3i(x, z, level)
	if _footprints.has(key):
		return _footprints[key]
	var rows: = _region(floori(x / 64.0), floori(z / 64.0))
	var fp: = Vector2i(1, 1)
	for row in rows:
		if int(row[0]) == x and int(row[1]) == z and int(row[2]) == level:
			fp = Vector2i(int(row[4]), int(row[5]))
			break
	if not rows.is_empty() or _tried.has("%d,%d" % [floori(x / 64.0), floori(z / 64.0)]):
		_footprints[key] = fp
	return fp



static func edge_dist(pos: Vector2, x: int, z: int, w: int, l: int) -> float:
	var north: = - pos.y
	return Vector2(pos.x, north).distance_to(Vector2(clampf(pos.x, x, x + w), clampf(north, z, z + l)))



func _first_op(raw: Array) -> String:
	for o in raw:
		if o != null:
			return String(o)
	return ""


func _ops_of(raw: Array, loc_name: = "", loc_id: = -1) -> Array:
	var ops: Array = []
	for i in raw.size():
		if raw[i] != null and ( not SKIP_OPS.has(String(raw[i])) or (raw[i] == "Attack" and (LOC_ATTACK.has(loc_name) or LOC_ATTACK_IDS.has(loc_id)))):
			ops.append([i + 1, String(raw[i])])
	return ops



static func command(t: Dictionary, slot: int) -> String:
	if t.has("hubseat"):
		return "hubseat " + String(t["hubseat"])
	if t.has("added"):
		return "linkuse %d %d %d %s" % [int(t["x"]), int(t["z"]), int(t["level"]), String(t["added"])]
	if int(t.get("id", 0)) == -73001 and slot == 1:
		return "say /sail fish"
	if int(t.get("id", 0)) == -73004 and slot == 1:
		return "say /sail getin"
	if int(t.get("id", 0)) == WATER_ID:
		return "fish w %d %d" % [int(t["x"]), int(t["z"])]
	if t["kind"] == "npc" and String(t.get("name", "")) == "Banker":


		for op in t.get("ops", []):
			if slot == 1 and op is Array and int(op[0]) == 1 and String(op[1]) == "Talk-to":
				return "bank talk %d" % int(t.get("type", -1))
		return "bank open"
	if t["kind"] == "npc" and String(t.get("name", "")).contains("ishing spot"):
		return "fish %d %d" % [int(t["key"]), slot]
	if t["kind"] == "npc":
		return "npcop %d %d" % [int(t["key"]), slot]
	if t.has("send"):
		return "locop %d %d %d %d" % [int(t["send"][0]), int(t["send"][1]), int(t["level"]), slot]

	return "locop %d %d %d %d %d" % [int(t["x"]), int(t["z"]), int(t["level"]), slot, int(t.get("id", -1))]



static func use_command(t: Dictionary, inv_slot: int) -> String:
	if t["kind"] == "npc":
		return "npcuse %d %d" % [int(t["key"]), inv_slot]
	if int(t.get("id", 0)) == WATER_ID:
		return "fish w %d %d %d" % [int(t["x"]), int(t["z"]), inv_slot]
	return "locuse %d %d %d %d" % [int(t["x"]), int(t["z"]), int(t["level"]), inv_slot]
