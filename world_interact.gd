extends RefCounted





const FLOOR_NAMES: = ["ground", "first", "second", "third"]
const CLIMB_REACH: = 2.8
const BANK_REACH: = 2.8
const DOOR_REACH: = 2.6


const DOOR_REACH_AT: = {"3262,3294,0": 4.5, "3263,3294,0": 4.5}
const RANGE_REACH: = 3.0
const RESOURCE_ORIGIN_REACH: = 8.0
const WorldFx: = preload("res://world_fx.gd")
const Interact: = preload("res://interact.gd")
const Inst: = preload("res://instanced.gd")
const CAVE_DOOR: = Vector2(2438.5, 5168.5)
const CAVE_EXIT: = Vector2(2413.5, 5117.5)

var main: Node3D


var agility_next: Array = []

var use_slot: = -1:
	set(v):
		use_slot = v
		if main != null and main.items_ui != null:
			main.items_ui.set_armed(v)
var use_name: = ""
var take_sent: = {}
var studio_fast_boot: = false
var _pending_spawned: = {}
var _warned_no_model: = {}
var _pending_climb: = {}
var _pending_dirs: Array = []




const SPAWNED_RANGES: = ["range", "cooking range", "stove", "cooking stove", "simple stove", "oven", "clay oven"]
const SPAWN_DEFS: = {31858: ["Altar of the Occult", ["Choose spellbook", null, null, null, null], 2, 2], 
	39651: ["Pool of Refreshment", ["Drink", null, null, null, null], 2, 2], 
	20673: ["Ladder", ["Climb-up", null, null, null, null], 1, 1], 
	6: ["Dwarf multicannon", ["Fire", "Pick-up", "Empty", null, null], 3, 3], 7: ["Cannon base", ["Pick-up", null, null, null, null], 3, 3], 
	8: ["Cannon stand", ["Pick-up", null, null, null, null], 3, 3], 9: ["Cannon barrels", ["Pick-up", null, null, null, null], 3, 3], 
	5: ["Broken multicannon", ["Repair", "Pick-up", "Empty", null, null], 3, 3], 43028: ["Broken multicannon", ["Repair", "Pick-up", "Empty", null, null], 3, 3], 
	43027: ["Dwarf multicannon", ["Fire", "Pick-up", "Empty", null, null], 3, 3], 43029: ["Cannon base", ["Pick-up", null, null, null, null], 3, 3], 
	43030: ["Cannon stand", ["Pick-up", null, null, null, null], 3, 3], 43031: ["Cannon barrels", ["Pick-up", null, null, null, null], 3, 3]}


const MOTHERLODE_VEINS: = {26661: true, 26662: true, 26663: true, 26664: true}


const PLAYER_FIRES: = {49927: true, 49928: true, 49929: true, 49930: true, 49931: true, 49932: true}

const VEIN_OUT: = [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 0, -1)]
var _veins: = {}
var _veins_down: = {}


const STUMPS: = {"Tree": 1342, "Dead tree": 1347, "Dying tree": 3649, "Oak tree": 1356, "Willow tree": 9711, "Yew tree": 9714, 
	"Maple tree": 9712, "Magic tree": 9713, "Evergreen tree": 1342, "Teak tree": 9037, "Mahogany tree": 9035, "Burnt tree": 30855}

const TreeStumps: = preload("res://tree_stumps.gd")
var spawned: = {}
var spawned_solids: = {}


var farm: = {}


func _init(game: Node3D) -> void :
	main = game



func take_nearest(items: = true) -> void :
	if not main.online or main.ground == null:
		return
	if use_slot >= 0:
		use_on_nearest()
		return
	var gid: int = main.ground.nearest(main.player.pos) if items else -1
	if gid >= 0:
		main.net.send_take(gid)
		take_sent[gid] = Time.get_ticks_msec()
		return
	var course_next: = next_obstacle()
	if not course_next.is_empty():
		if _pick_saved_loc(course_next):
			return
		main.net.send_line(main.interact.command(course_next, int(course_next["ops"][0][0])))
		return
	match closest_kind():
		"climb":
			var climb: = nearest_climb()
			if main.aim == null or not main.aim.pick_saved("c" + String(climb["key"])):
				climb_interact(climb)
		"bank":
			main.net.send_line("bank open")
		"npc":
			var gnpc: = generic_npc()
			if main.aim == null or not main.aim.pick_saved("n%d" % int(gnpc["key"])):
				main.net.send_line(main.interact.command(gnpc, int(gnpc["ops"][0][0])))
		"door":
			var key: = nearest_door()
			if main.aim == null or not main.aim.pick_saved("d%s,%s" % [key, main.doors[key]["open"]]):
				var p: = key.split(",")
				main.net.send_door(int(p[0]), int(p[1]), int(p[2]))
		"resource":
			var rp: = nearest_resource().split(",")
			main.net.send_line("gather %d %d %d" % [int(rp[0]), int(rp[1]), int(rp[2])])
		"fish":
			var spot: Dictionary = main.npcs.nearest_named(main.player.pos, main.RESOURCE_REACH, "ishing spot")
			main.net.send_line("fish %d" % int(spot["key"]))
		"range":
			var cp: = nearest_range().split(",")
			main.net.send_line("cook %d %d %d" % [int(cp[0]), int(cp[1]), int(cp[2])])
		"cave":
			main.net.send_line("cave enter" if cave_door() == "Enter" else "cave exit")
		"loc":
			var gloc: = generic_loc()
			if not _pick_saved_loc(gloc):
				main.net.send_line(main.interact.command(gloc, int(gloc["ops"][0][0])))


func _pick_saved_loc(loc: Dictionary) -> bool:
	return main.aim != null and main.aim.pick_saved("l%d,%d,%d" % [int(loc["x"]), int(loc["z"]), int(loc["id"])])




func next_obstacle() -> Dictionary:
	if agility_next.is_empty() or main.interact == null:
		return {}
	var frame: = Engine.get_process_frames()
	if frame == _next_frame:
		return _next_cache
	_next_frame = frame
	_next_cache = {}
	var me: Vector2 = main.player.pos
	if not agility_next.any( func(a): return int(a[2]) == main.player.level and Vector2(float(a[0]), - float(a[1])).distance_to(me) < 12.0):
		return _next_cache
	for t in main.interact.targets(me, main.player.level):
		if t["kind"] == "loc" and agility_next.has([int(t["x"]), int(t["z"]), int(t["level"])]):
			_next_cache = t
			break
	return _next_cache


var _next_frame: = -1
var _next_cache: = {}


var _closest_frame: = -1
var _closest_cache: = ""




func closest_kind() -> String:
	var frame: = Engine.get_process_frames()
	if frame == _closest_frame:
		return _closest_cache
	_closest_frame = frame
	_closest_cache = _closest_kind_now()
	return _closest_cache


func _closest_kind_now() -> String:
	var me: Vector2 = main.player.pos
	var rows: Array = []
	var cl: = nearest_climb()
	if not cl.is_empty():
		rows.append(["climb", float(cl["dist"])])
	var bank: = nearest_bank()
	if not bank.is_empty():
		rows.append(["bank", float(bank["dist"])])
	var gnpc: = generic_npc()


	if not gnpc.is_empty() and (bank.is_empty() or not String(gnpc["name"]).contains("Banker")):
		rows.append(["npc", float(gnpc["dist"])])
	var dk: = nearest_door()
	if dk != "":
		var dp: Vector2 = main.doors[dk]["pos"]
		rows.append(["door", Vector2(dp.x, - dp.y).distance_to(me)])
	var rk: = nearest_resource()
	if rk != "":
		var rp: Vector2 = main.resources[rk]["pos"]
		rows.append(["resource", Vector2(rp.x, - rp.y).distance_to(me)])
	var spot: Dictionary = main.npcs.nearest_named(me, main.RESOURCE_REACH, "ishing spot")
	if not spot.is_empty():
		rows.append(["fish", float(spot["dist"])])
	var ck: = nearest_range()
	if ck != "":
		var rc: = ck.split(",")
		rows.append(["range", Vector2(float(rc[0]) + 0.5, - (float(rc[1]) + 0.5)).distance_to(me)])
	var cave: = cave_door()
	if cave != "":
		rows.append(["cave", Vector2(me.x, - me.y).distance_to(CAVE_DOOR if cave == "Enter" else CAVE_EXIT)])
	var gloc: = generic_loc()
	if not gloc.is_empty():

		var centre: = Vector2(float(gloc["x"]) + float(gloc["w"]) * 0.5, - (float(gloc["z"]) + float(gloc["l"]) * 0.5))
		rows.append(["loc", centre.distance_to(me)])
	var best: = ""
	var best_d: = INF
	for r in rows:
		if float(r[1]) < best_d:
			best_d = float(r[1])
			best = r[0]
	return best



func generic_nearest() -> Dictionary:
	if use_slot >= 0 or main.interact == null:
		return {}
	var frame: = Engine.get_process_frames()
	if frame == _generic_frame:
		return _generic_cache
	_generic_frame = frame
	_generic_cache = {}
	var all: Array = main.interact.targets(main.player.pos, main.player.level)
	var stone: = _jump_stone(all)
	if not stone.is_empty():
		_generic_cache = stone
		return _generic_cache
	for t in all:
		if String(t["name"]).contains("ishing spot"):
			continue
		var door_key: = "%d,%d,%d" % [int(t.get("x", 0)), int(t.get("z", 0)), int(t.get("level", 0))]
		if t["kind"] == "loc" and main.doors.has(door_key) and not main.loc_gone.has("door:" + door_key):
			continue
		_generic_cache = t
		break
	return _generic_cache


const JUMP_STONE: = 56246




func _jump_stone(all: Array) -> Dictionary:
	var me: Vector2 = main.player.pos
	var look: = Vector2(sin(main.player.facing), - cos(main.player.facing))
	var best: = {}
	var best_dot: = - INF
	for t in all:
		if t["kind"] != "loc" or int(t.get("id", -1)) != JUMP_STONE:
			continue
		if not main.interact.stone_jumpable(me, int(t["x"]), int(t["z"])):
			continue
		var dir: = Vector2(int(t["x"]) + 0.5 - me.x, int(t["z"]) + 0.5 + me.y).normalized()
		var dot: = dir.dot(look)
		if dot > best_dot:
			best_dot = dot
			best = t
	return best


var _generic_frame: = -1
var _generic_cache: = {}
var _resource_frame: = -1
var _resource_cache: = ""


func generic_npc() -> Dictionary:
	var t: = generic_nearest()
	return t if not t.is_empty() and t["kind"] == "npc" else {}



func generic_loc() -> Dictionary:
	var t: = generic_nearest()
	return t if not t.is_empty() and t["kind"] == "loc" else {}



func arm_use(slot: int) -> void :
	if slot < 0:
		use_slot = -1
		return
	use_slot = slot
	use_name = main.items_ui.item_name(int(main.items_ui.inv_items[slot][0]))




func use_on_item(slot: int) -> bool:
	if main.side != null and main.side.cast_armed(slot):
		return true
	if use_slot < 0:
		return false
	var from: = use_slot
	use_slot = -1
	if from != slot:
		main.net.send_line("useinv %d %d" % [from, slot])
	return true


func use_on_nearest() -> void :
	var slot: = use_slot
	use_slot = -1
	var ts: Array = main.interact.targets(main.player.pos, main.player.level, true)
	if ts.is_empty():
		main.chat.add_message("Nothing interesting happens.")
		return
	main.net.send_line(main.interact.use_command(ts[0], slot))



func nearest_climb() -> Dictionary:
	var all: = climbs_in_reach()
	return all[0] if not all.is_empty() else {}


var _key_ints_cache: = {}
static var resource_spatial_queries: = true
var _resource_cells: = {}
var _resource_cells_revision: = -1
var _resource_cells_count: = -1



func resource_keys_near(me: Vector2) -> Array:
	if not resource_spatial_queries: return main.resources.keys()
	if _resource_cells_revision != main.resources_revision or _resource_cells_count != main.resources.size():
		_resource_cells_revision = main.resources_revision
		_resource_cells_count = main.resources.size()
		_resource_cells.clear()
		var ordinal: = 0
		for key in main.resources:
			var coords: = _key_ints(key)
			var cell: = Vector2i(coords[0] >> 4, coords[1] >> 4)
			if not _resource_cells.has(cell): _resource_cells[cell] = []
			_resource_cells[cell].append([ordinal, key])
			ordinal += 1
	var candidates: = []
	for x in range(floori((me.x - RESOURCE_ORIGIN_REACH) / 16.0), floori((me.x + RESOURCE_ORIGIN_REACH) / 16.0) + 1):
		for z in range(floori(( - me.y - RESOURCE_ORIGIN_REACH) / 16.0), floori(( - me.y + RESOURCE_ORIGIN_REACH) / 16.0) + 1):
			candidates.append_array(_resource_cells.get(Vector2i(x, z), []))
	candidates.sort_custom( func(a, b): return a[0] < b[0])
	var result: = []
	for candidate in candidates: result.append(candidate[1])
	return result


func _key_ints(key) -> PackedInt32Array:
	var v = _key_ints_cache.get(key)
	if v == null:
		var kp: = String(key).split(",")
		v = PackedInt32Array([int(kp[0]), int(kp[1]), int(kp[2]) if kp.size() > 2 else 0])
		_key_ints_cache[key] = v
	return v


var _climb_cells: = {}
var _climb_cells_n: = -1



func _climb_keys_near(me: Vector2, lv: int) -> Array:
	if _climb_cells_n != main.climbs.size():
		_climb_cells_n = main.climbs.size()
		_climb_cells.clear()
		for k in main.climbs:
			var kp: = _key_ints(k)
			var cell: = Vector3i(kp[0] >> 4, kp[1] >> 4, kp[2])
			if not _climb_cells.has(cell):
				_climb_cells[cell] = []
			(_climb_cells[cell] as Array).append(k)
	var out: Array = []
	var cx: = floori(me.x) >> 4
	var cz: = floori( - me.y) >> 4
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var list = _climb_cells.get(Vector3i(cx + dx, cz + dz, lv))
			if list != null:
				out.append_array(list)
	return out



func climbs_in_reach() -> Array:
	var out: Array = []
	var me: Vector2 = main.player.pos
	var lv: int = main.player.level
	for k in _climb_keys_near(me, lv):
		var kp: = _key_ints(k)
		if kp[2] != lv:
			continue
		var c: Dictionary = main.climbs[k]
		var cx: = float(kp[0]) + float(c["w"]) / 2.0
		var cz: = float(kp[1]) + float(c["l"]) / 2.0
		var dist: = Vector2(cx, - cz).distance_to(me)
		if dist > CLIMB_REACH or not main.interact.open_way(me, kp[0], kp[1], int(c["w"]), int(c["l"]), int(c.get("id", -1))):
			continue
		var info: = climb_info(k)
		if info.is_empty():
			continue
		info["dist"] = dist
		out.append(info)
	out.sort_custom( func(a, b): return float(a["dist"]) < float(b["dist"]))
	return out



func climb_info(k: String) -> Dictionary:
	var lv: int = main.player.level
	var c: Dictionary = main.climbs[k]
	var link: bool = bool(c.get("link", false)) and not (main.link_mode != null and main.link_mode.off.has(k))
	var any: bool = link or (main.link_mode != null and (main.link_mode.on or main.link_mode.hand.has(k)))
	var up: bool = bool(c["up"]) and (any or lv < 3)
	var down: bool = bool(c["down"]) and (any or lv > 0)
	var top: bool = bool(c["top"]) and not link and lv <= 1
	var bottom: bool = bool(c["bottom"]) and not link and lv >= 2
	if not (up or down):
		return {}
	return {"key": k, "name": c["n"], "up": up, "down": down, "top": top, "bottom": bottom}





static func level_banks(defs: Dictionary) -> Array:
	var out: Array = []
	for dir in DirAccess.get_directories_at("res://levels"):
		var path: = "res://levels/%s/level.json" % dir
		var lv = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		if not lv is Dictionary or not lv.get("grid") is Dictionary:
			continue
		var origin: Array = lv["grid"].get("origin_square", [0, 0])
		for p in lv.get("placements", []):
			var asset: = String(p.get("asset", ""))
			if not asset.begins_with("loc_"):
				continue
			var def = defs.get(asset.get_slice("_", 1))
			if def == null or not (def[1] as Array).has("Bank") or String(def[0]) == "Grand Exchange booth":
				continue
			var tile: Array = p.get("tile", [0, 0])
			out.append({"x": int(origin[0]) * 64 + int(tile[0]), "z": int(origin[1]) * 64 + int(tile[1]), "level": int(p.get("level", 0)), 
				"w": 1, "l": 1, "n": String(def[0])})
	return out



func nearest_bank() -> Dictionary:
	var me: Vector2 = main.player.pos
	var best: = {}
	var best_d: = BANK_REACH
	for b in main.banks:
		if int(b["level"]) != main.player.level:
			continue
		var c: = Vector2(float(b["x"]) + float(b["w"]) / 2.0, - (float(b["z"]) + float(b["l"]) / 2.0))
		var d: = c.distance_to(me)
		if d <= best_d and main.interact.open_way(me, int(b["x"]), int(b["z"]), int(b["w"]), int(b["l"])):
			best_d = d
			best = {"name": b["n"], "dist": d}
	var banker: Dictionary = main.npcs.nearest_named(me, BANK_REACH, "Banker")
	if not banker.is_empty() and float(banker["dist"]) <= best_d:
		best = {"name": "Banker", "dist": float(banker["dist"])}
	return best



func climb_choices(info: Dictionary) -> Array:
	var out: Array = []
	var lv: int = main.player.level
	var wanted: = []
	if info["top"]: wanted.append(2)
	if info["up"]: wanted.append(1)
	if info["down"]: wanted.append(-1)
	if info["bottom"]: wanted.append(-2)
	for d in wanted:
		var target: int = clampi(lv + int(d), 0, 3)
		var label: = "Go %s to the %s floor." % ["up" if d > 0 else "down", FLOOR_NAMES[target]]
		if wanted.size() == 1:
			label = "Climb up." if d > 0 else "Climb down."
		out.append([label, d])
	return out


func climb_interact(info: Dictionary) -> void :
	var choices: = climb_choices(info)
	if choices.size() == 1:
		do_climb(info, int(choices[0][1]))
	elif choices.size() > 1 and main.choice != null:
		_pending_climb = info
		_pending_dirs = choices.map( func(c): return int(c[1]))
		main.choice.open(main.chat, "Which floor?", choices.map( func(c): return String(c[0])))


func on_climb_chosen(i: int) -> void :
	if i >= 0 and i < _pending_dirs.size() and not _pending_climb.is_empty():
		do_climb(_pending_climb, int(_pending_dirs[i]))
	_pending_climb = {}


func do_climb(info: Dictionary, dir: int) -> void :
	var kp: = String(info["key"]).split(",")
	main.net.send_line("climb %s %s %s %d" % [kp[0], kp[1], kp[2], dir])



func cave_door() -> String:
	var me: Vector2 = main.player.pos
	var north: = Vector2(me.x, - me.y)
	if main.cave_look.cave_wave == 0 and north.distance_to(CAVE_DOOR) <= 4.5:
		return "Enter"
	if main.CAVE_BOX.has_point(north) and north.distance_to(CAVE_EXIT) <= 4.5:
		return "Escape"
	return ""



func resource_in_reach(key: String, me: Vector2) -> bool:
	var kp: = _key_ints(key)
	var x: = kp[0]
	var z: = kp[1]
	if absf(me.x - x) > RESOURCE_ORIGIN_REACH or absf( - me.y - z) > RESOURCE_ORIGIN_REACH:
		return false
	var fp: Vector2i = main.interact.footprint(x, z, kp[2])
	return Interact.edge_dist(me, x, z, fp.x, fp.y) <= Interact.GATHER_REACH and main.interact.open_way(me, x, z, fp.x, fp.y)



func nearest_resource() -> String:
	var frame: = Engine.get_process_frames()
	if frame == _resource_frame:
		return _resource_cache
	_resource_frame = frame
	_resource_cache = _nearest_resource()
	return _resource_cache


func _nearest_resource() -> String:
	var best: = ""
	var best_d: = INF
	var me: Vector2 = main.player.pos
	if main.player.level != 0:
		return ""
	for k in resource_keys_near(me):
		var r: Dictionary = main.resources[k]
		if r["depleted"] or r.get("gone", false) or not resource_in_reach(String(k), me):
			continue
		var p: Vector2 = r["pos"]
		var dist: = Vector2(p.x, - p.y).distance_to(me)
		if dist <= best_d:
			best_d = dist
			best = k
	return best



func nearest_range() -> String:
	var best: = ""
	var best_d: = RANGE_REACH
	var me: Vector2 = main.player.pos
	if main.player.level != 0:
		return ""
	for k in main.ranges:
		var p: = String(k).split(",")
		var dist: = Vector2(float(p[0]) + 0.5, - (float(p[1]) + 0.5)).distance_to(me)
		if dist <= best_d and main.interact.open_way(me, int(p[0]), int(p[1])):
			best_d = dist
			best = k
	return best


func on_res(msg: Dictionary) -> void :
	for e in msg["list"]:
		var r = main.resources.get(str(e[0]))
		if r == null:

			var tile: = "%s,%s" % [str(e[0]).get_slice(",", 0), str(e[0]).get_slice(",", 1)]
			if bool(e[1]): _veins_down.erase(tile)
			else: _veins_down[tile] = true
			var vein = _veins.get(tile)
			if vein != null and is_instance_valid(vein):
				(vein as Node3D).visible = bool(e[1])
			continue
		var alive: bool = bool(e[1])
		if not alive and (e as Array).size() > 2 and not r["depleted"] and r["verb"] == "Chop down":
			main.tree_chop.on_fall(str(e[0]))
		r["depleted"] = not alive
		if r["verb"] == "Chop down" and main.player != null:
			TreeStumps.set_down(main.player, str(e[0]), str(r["name"]), not alive)
		_resource_show(r)



func _resource_gone(r: Dictionary, gone: bool) -> void :
	r["gone"] = gone
	_resource_show(r)


func _resource_show(r: Dictionary) -> void :
	var gone: bool = r.get("gone", false)
	var alive: bool = not r["depleted"]
	for mi in r["a"]:
		(mi as MeshInstance3D).visible = alive and not gone
	for mi in r["d"]:
		if not alive and not gone and not (mi as Node).is_inside_tree() and (mi as Node).has_meta("stump_parent"):
			var parent = (mi as Node).get_meta("stump_parent")
			if is_instance_valid(parent):
				(parent as Node).add_child(mi)
		(mi as MeshInstance3D).visible = not alive and not gone



func nearest_door() -> String:
	var best: = ""
	var best_d: = DOOR_REACH
	var me: Vector2 = main.player.pos
	for k in main.doors:
		if main.loc_gone.has("door:" + String(k)):
			continue
		if int(String(k).get_slice(",", 2)) != main.player.level:
			continue
		var d: Dictionary = main.doors[k]
		var p: Vector2 = d["pos"]

		var dist: = Vector2(p.x, - p.y).distance_to(me) - (float(DOOR_REACH_AT.get(String(k), DOOR_REACH)) - DOOR_REACH)
		if dist <= best_d and door_open_way(String(k), me):
			best_d = dist
			best = k
	return best



func door_open_way(key: String, me: Vector2) -> bool:
	var kp: = _key_ints(key)
	return main.interact.open_way(me, kp[0], kp[1], 1, 1, Interact.WallReach.ANY)



var _loc_animations: = {}



static func turn_free(root: Node3D, x: int, z: int, w: int, l: int, yaw: int) -> void :
	if yaw == 0:
		return
	var pivot: = Vector3(x + w / 2.0, 0.0, - (z + l / 2.0))
	root.transform = Transform3D(Basis(), pivot) * Transform3D(Basis(Vector3.UP, - deg_to_rad(yaw)), Vector3.ZERO) * Transform3D(Basis(), - pivot) * root.transform




const ONE_SHOT: = {30017: 7506, 23132: 497, 14402: 497, 3566: 497, 3580: 1107, 3582: 1111, 41238: 8871, 41239: 8871, 41240: 8872, 41241: 8872, 
	55243: 11687, 55246: 11688, 55206: [11700, 11706], 31684: 7748}
var _chambers_sequences: = {}
var _chambers_sequences_loaded: = false


func one_shot_sequences(loc: int) -> Variant:
	if loc in [34568, 34569, 34570]:
		return 8279
	if ONE_SHOT.has(loc):
		return ONE_SHOT[loc]
	if not _chambers_sequences_loaded:
		_chambers_sequences_loaded = true
		var path: = "res://assets/chambers/olm_art.json"
		if FileAccess.file_exists(path):
			var data = JSON.parse_string(FileAccess.get_file_as_string(path))
			if data is Dictionary:
				for key: String in data.get("locAnimations", {}):
					var sequences: Array[int] = []
					for sequence in data["locAnimations"][key]: sequences.append(int(sequence))
					_chambers_sequences[key] = sequences
	return _chambers_sequences.get(str(loc), -1)


func animate_once(row: Array) -> void :
	var allowed = one_shot_sequences(int(row[3]))
	if row.size() < 7 or not (int(row[4]) in allowed if allowed is Array else int(allowed) == int(row[4])):
		return
	var key: = "%d,%d,%d,%d" % [row[0], row[1], row[2], row[3]]
	if main.world_pack == null or not main.world_pack.ok:
		return
	var standing = _loc_animations.get(key)
	if int(row[3]) in OLM_LOCS and is_instance_valid(standing) and standing.has_node("LocAnimation"):
		_play_on(standing.get_node("LocAnimation"), "s%d" % int(row[4]), row.size() > 9 and bool(row[9]))
		return
	var model: Node3D = main.world_pack.spawn_loc(int(row[3]), int(row[6]), int(row[5]), int(row[0]), int(row[1]), int(row[2]))
	if model == null:
		return
	model.position = Vector3(floori(float(row[0]) / 64) * 64, 0, - floori(float(row[1]) / 64) * 64)
	animate(model, int(row[3]), int(row[5]), 10, false)
	var actor: = model.get_node_or_null("LocAnimation")
	if actor == null:
		model.free()
		return
	if int(row[3]) == 23132:
		actor.rotation.y += PI
	var previous = _loc_animations.get(key)
	if is_instance_valid(previous):
		previous.queue_free()
	_loc_animations[key] = model
	var original = main.dynlocs.get(key)
	if original != null:
		show_dyn(original, false)
	if spawned.has(key): spawned[key].visible = false
	main.add_child(model)
	var label: String = "s%d" % int(row[4]) if actor.has_anim("s%d" % int(row[4])) else ("oneshot" if actor.has_anim("oneshot") else String(actor.get_meta("idle", "ready")))
	var duration: float = maxf(0.1, float(row[7])) if row.size() > 7 else maxf(0.1, actor.anim_length(label))
	if row.size() > 9 and bool(row[9]):
		actor.release()
		actor.play(label, 1.0)
		return
	if row.size() > 8 and bool(row[8]):
		actor.play_hold(label, 1.0)
		return
	actor.play_once(label, actor.anim_length(label) / duration)
	await main.get_tree().create_timer(duration).timeout
	if _loc_animations.get(key) != model:
		return
	_loc_animations.erase(key)
	model.queue_free()
	original = main.dynlocs.get(key)
	if original != null:
		show_dyn(original, not main.loc_gone.has(key))
	if spawned.has(key): spawned[key].visible = true


func _play_on(actor: Node3D, clip: String, loop: bool) -> void :
	if not loop:
		actor.play_hold(clip, 1.0)
		return
	var was_once: bool = actor.once
	actor.release()
	actor.play(clip, 1.0)
	actor.prev_once = was_once


func on_loc(msg: Dictionary) -> void :
	if msg.has("chambers_scene") and main.world_pack != null:
		_forget_raid_locs(msg["chambers_scene"])
		scene_waiting = msg["chambers_scene"]


		if not scene_waiting.is_empty() or main.world_pack.chambers_scene != null:
			main.raid_cover( not scene_waiting.is_empty())
		_apply_chambers_scene()
	if msg.has("anim"):
		animate_once(msg["anim"])
	if (msg.has("house_rooms") or msg.has("house_kitchen")) and main.world_pack != null:
		_house_msg = msg
		_apply_house_template()
	for e in msg.get("list", []):
		_loc_row(e)

	if main.interact != null:

		main.interact.gone = main.loc_gone.duplicate()
		for key in spawned:
			main.interact.gone.erase(key)


var scene_waiting = null
var _raid_base: = Vector2i(-1, -1)




func _forget_raid_locs(scene: Dictionary) -> void :
	if scene.has("base"):
		_raid_base = Vector2i(int(scene["base"][0]), int(scene["base"][1]))
	if _raid_base.x < 0:
		return
	var raid: = Rect2i(_raid_base, Vector2i(128, 128))
	var keys: = {}
	for source: Dictionary in [spawned, _pending_spawned, _loc_animations, main.loc_gone]:
		for key in source:
			var p: = String(key).split(",")
			if p.size() == 4 and p[0].is_valid_int() and raid.has_point(Vector2i(int(p[0]), int(p[1]))):
				keys[key] = true
	for key in keys:
		var p: = String(key).split(",")
		var animation = _loc_animations.get(key)
		if is_instance_valid(animation):
			animation.queue_free()
		_loc_animations.erase(key)
		_spawned_loc([int(p[0]), int(p[1]), int(p[2]), int(p[3])], key, false)
		main.loc_gone.erase(key)




func _apply_chambers_scene() -> void :
	if scene_waiting == null or main.world_pack == null:
		return
	for job in main._stream_jobs.keys():
		var running: Thread = main._stream_jobs[job]
		if running != null and running.is_alive():
			if not main.get_tree().process_frame.is_connected(_apply_chambers_scene):
				main.get_tree().process_frame.connect(_apply_chambers_scene, CONNECT_ONE_SHOT)
			return
	var scene: Dictionary = scene_waiting
	scene_waiting = null
	if scene.is_empty() and main.world_pack.chambers_scene != null:
		main.raid_cover(false)
	var candidate = preload("res://chambers_scene.gd").new()
	if not scene.is_empty() and not candidate.configure(scene): return
	var keys: Array = candidate.keys.duplicate()
	if main.world_pack.chambers_scene != null:
		keys.append_array(main.world_pack.chambers_scene.keys)


	for job in main._stream_jobs.keys():
		var thread: Thread = main._stream_jobs[job]
		if thread != null and thread.is_started():
			thread.wait_to_finish()
			main._stream_jobs[job] = null
	for queued: Array in main._pack_queue:
		for node in (queued[1] as Dictionary).values(): (node as Node).queue_free()
		main._stream_jobs.erase(str(queued[3]))
	main._pack_queue.clear()
	var loaded: = {}
	for key in keys:
		if main.region_nodes.has(key):
			loaded[key] = true
			main._unload_region(key)
	if main.world_pack.set_chambers_scene(scene):
		if main.player != null:
			main.player.cam_walls = not scene.is_empty()
		if main.interact != null:
			main.interact.set_scene(scene.get("ops", []), scene.get("names", {}))
		for key in loaded:
			if main.world_pack.has(key):
				main._pack_done(key, main.world_pack.build_square(key), main.world_pack.collision(key))
		if not scene.is_empty():
			main.start_scene_squares()


var _house_msg = null






func _apply_house_template() -> void :
	if _house_msg == null or main.world_pack == null:
		return
	for job in main._stream_jobs.keys():
		var running: Thread = main._stream_jobs[job]
		if running != null and running.is_alive():
			if not main.get_tree().process_frame.is_connected(_apply_house_template):
				main.get_tree().process_frame.connect(_apply_house_template, CONNECT_ONE_SHOT)
			return
	var msg: Dictionary = _house_msg
	_house_msg = null
	var keys: Array[Vector2i] = [Vector2i(104, 104), Vector2i(104, 105), Vector2i(105, 104), Vector2i(105, 105), Vector2i(104, 106), Vector2i(104, 107), Vector2i(105, 106), Vector2i(105, 107)]
	var pending: = {}

	for job in main._stream_jobs.keys():
		for key in keys:
			if String(job).contains("%d_%d" % [key.x, key.y]):
				pending[key] = true
		var thread: Thread = main._stream_jobs[job]
		if thread != null and thread.is_started():
			thread.wait_to_finish()
			main._stream_jobs[job] = null
	var changed: bool = main.world_pack.set_house_rooms(msg["house_rooms"]) if msg.has("house_rooms") else main.world_pack.set_house_kitchen(bool(msg["house_kitchen"]))
	if changed:
		for key in keys:
			if main.region_nodes.has(key) or pending.has(key):
				if main.region_nodes.has(key):
					main._unload_region(key)
				main._pack_done(key, main.world_pack.build_square(key), main.world_pack.collision(key))



func _loc_row(e: Array) -> void :
	var key: = "%d,%d,%d,%d" % [int(e[0]), int(e[1]), int(e[2]), int(e[3])]
	var visible_now: bool = int(e[4]) != 0
	if not visible_now and _loc_animations.has(key):
		var animation = _loc_animations[key]
		if is_instance_valid(animation): animation.queue_free()
		_loc_animations.erase(key)
	if (e as Array).size() >= 7 or spawned.has(key) or _pending_spawned.has(key):
		_spawned_loc(e, key, visible_now)
		return

	var keys: Array[String] = [key]
	if int(e[2]) == 0:
		keys.append("%d,%d,1,%d" % [int(e[0]), int(e[1]), int(e[3])])
	for k in keys:
		if visible_now:
			main.loc_gone.erase(k)
		else:
			main.loc_gone[k] = true
		var d = main.dynlocs.get(k)
		if d != null:
			show_dyn(d, visible_now)

	var r = main.resources.get("%d,%d,%d" % [int(e[0]), int(e[1]), int(e[2])])
	if r != null and int(r.get("id", -1)) == int(e[3]):
		_resource_gone(r, not visible_now)





func reset() -> void :
	_pending_spawned.clear()
	if main.player != null:
		main.player.door_overrides.clear()
	for key in _loc_animations:
		var model = _loc_animations[key]
		if is_instance_valid(model):
			model.queue_free()
		var original = main.dynlocs.get(key)
		if original != null:
			show_dyn(original, not main.loc_gone.has(key))
	_loc_animations.clear()
	for key in spawned.keys():
		var p: = String(key).split(",")
		_spawned_loc([int(p[0]), int(p[1]), int(p[2]), int(p[3])], key, false)
	for key in main.loc_gone.keys():
		if String(key).begins_with("door:"):
			var door = main.doors.get(String(key).trim_prefix("door:"))
			if door != null:
				for mi in door["c"]:
					(mi as MeshInstance3D).visible = not bool(door["open"])
				for mi in door["o"]:
					(mi as MeshInstance3D).visible = bool(door["open"])
		var d = main.dynlocs.get(key)
		if d != null:
			show_dyn(d, true)
	main.loc_gone.clear()
	for k in main.resources:
		if main.resources[k].get("gone", false):
			_resource_gone(main.resources[k], false)
	if main.interact != null:
		main.interact.gone = main.loc_gone
	farm.clear()



func on_farm(msg: Dictionary) -> void :
	var off: float = Time.get_unix_time_from_system() - float(msg.get("now", 0))
	for e in msg["list"]:
		var tiles: Array = e[8]
		var d: = {"name": String(e[1]), "stage": int(e[2]), "of": int(e[3]), "phase": String(e[4]), "start": float(e[5]) + off, 
			"end": float(e[6]) + off, "lives": int(e[7])}
		for i in range(0, tiles.size() - 1, 2):
			var key: = "%d,%d" % [int(tiles[i]), int(tiles[i + 1])]
			if d["phase"] == "empty":
				farm.erase(key)
			else:
				farm[key] = d




const WEB_PATCHES: = [47084, 47085, 47086]


func _spawned_loc(e: Array, key: String, on: bool) -> void :
	_pending_spawned.erase(key)
	var x: = int(e[0])
	var z: = int(e[1])
	if on:
		Interact.WallReach.spawned(int(e[3]), x, z, int(e[2]), int(e[5]), int(e[6]))
	var range_key: = "%d,%d,0" % [x, z]
	if not on:
		if spawned_solids.has(key):
			main.player.extra_solids.erase(spawned_solids[key])
			spawned_solids.erase(key)
		var old = spawned.get(key)
		spawned.erase(key)
		main.ranges.erase(range_key)
		_unlist_spawned(int(e[3]), x, z)
		_unlist_resource(e)
		if old != null:
			main.lights.remove_region(old)
			(old as Node).queue_free()
		return
	_spawned_solid(e, key)
	if spawned.has(key):
		_spawn_animation(spawned[key], e)
		return
	if main.world_pack == null or not main.world_pack.ok or not _ground_ready(e):
		_pending_spawned[key] = e.duplicate(true)
		return

	var size: = Vector2i.ZERO
	if e.size() >= 11:
		size = Vector2i(int(e[10]), int(e[9])) if int(e[6]) & 1 == 1 else Vector2i(int(e[9]), int(e[10]))

	var root: Node3D = null if int(e[3]) == 54452 else main.world_pack.spawn_loc(int(e[3]), int(e[5]), int(e[6]), x, z, int(e[2]), size)
	if root == null:
		var miss: = "%d:%d" % [int(e[3]), int(e[5])]

		if not _warned_no_model.has(miss) and not Inst.pack_has(main.world_pack.lib, int(e[3]), int(e[5])):
			_warned_no_model[miss] = true
			push_warning("spawned loc %s has no model in the world pack (an open passage is meant to; anything else: python tools/extract/worldpack.py --add-locs=%s)" % [miss, miss])
		if e.size() < 11:
			return

		_list_spawned(int(e[3]), x, z, int(e[14]) if e.size() >= 15 else int(e[2]), [String(e[7]), e[8]], int(e[9]), int(e[10]))
		var stub: = Node3D.new()
		main.add_child(stub)
		spawned[key] = stub
		return
	root.position = Vector3(floori(x / 64.0) * 64, 0, - floori(z / 64.0) * 64)
	if e.size() >= 17 and int(e[16]) != 0:
		turn_free(root, x, z, int(e[9]), int(e[10]), int(e[16]))
	if e.size() >= 19:
		root.position += Vector3(int(e[17]) / 8.0, 0.0, - int(e[18]) / 8.0)
	if e.size() >= 21 and float(e[20]) > 0.0 and absf(float(e[20]) - 1.0) > 0.001:

		var s: = float(e[20])
		var mid: = Vector2(x + int(e[9]) / 2.0, - (z + int(e[10]) / 2.0))
		root.scale = Vector3(s, 1.0, s)
		root.position.x = mid.x - s * (mid.x - root.position.x)
		root.position.z = mid.y - s * (mid.y - root.position.z)
	if SPAWN_DEFS.has(int(e[3])) and main.player != null:
		var def: Array = SPAWN_DEFS[int(e[3])]


		var cx: float = x + def[2] / 2.0
		var cz: float = z + def[3] / 2.0
		root.position.y = main.player.height_at(cx, cz, int(e[2])) - main.world_pack.bilinear(cx, cz, int(e[2]))
		_turn_spawned(root, e, def)
		_list_spawned(int(e[3]), x, z, int(e[2]), [def[0], def[1]], def[2], def[3])
	elif _gatherable(int(e[3])) and int(e[2]) == 0 and main.player != null:

		var fp: = _loc_size(int(e[3]), int(e[6]))
		var cx: float = x + fp.x / 2.0
		var cz: float = z + fp.y / 2.0
		root.position.y = main.player.height_at(cx, cz, 0) - main.world_pack.bilinear(cx, cz, 0)
	elif e.size() >= 11:
		_list_spawned(int(e[3]), x, z, int(e[14]) if e.size() >= 15 else int(e[2]), [String(e[7]), e[8]], int(e[9]), int(e[10]))
	var hub_loc: = _hub_loc(e) if not SPAWN_DEFS.has(int(e[3])) and main.player != null else {}
	if not hub_loc.is_empty():


		var cx: float = x + int(hub_loc["w"]) / 2.0
		var cz: float = z + int(hub_loc["l"]) / 2.0
		root.position.y = main.player.height_at(cx, cz, int(e[2])) - main.world_pack.bilinear(cx, cz, int(e[2]))
		_turn_spawned(root, e, [null, null, int(hub_loc["w"]), int(hub_loc["l"])])
	elif (e.size() < 11 or PLAYER_FIRES.has(int(e[3]))) and int(e[2]) == 0 and main.player != null and not SPAWN_DEFS.has(int(e[3])) and not _gatherable(int(e[3])):


		var fs: = _loc_size(int(e[3]), int(e[6]))
		var fx: float = x + fs.x / 2.0
		var fz: float = z + fs.y / 2.0


		var stand: float = main.world_pack.item_height(fx, fz, 0, main.player.height_at(fx, fz, 0), true)
		root.position.y = stand - main.world_pack.bilinear(fx, fz, 0)
	if MOTHERLODE_VEINS.has(int(e[3])):


		root.position += VEIN_OUT[int(e[6]) & 3] * 0.02
		_veins["%d,%d" % [x, z]] = root
		root.visible = not _veins_down.has("%d,%d" % [x, z])
	_dress(root)
	if int(e[3]) in WEB_PATCHES:


		for mi in root.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = WorldFx.object_material()
	preload("res://magic_tree_fx.gd").dress(root)
	animate(root, int(e[3]), int(e[6]), int(e[5]))
	_spawn_animation(root, e)
	if e.size() >= 12 and String(e[11]) != "":

		var glow: = OmniLight3D.new()
		glow.light_color = Color(String(e[11]))
		glow.light_energy = 3.0
		glow.omni_range = 5.0
		glow.shadow_enabled = false
		glow.position = (root.get_meta("origin", Vector3.ZERO) as Vector3) + Vector3(0, 1.2, 0)
		root.add_child(glow)
	main.add_child(root)
	if root.has_meta("lights"):
		main.lights.add_region(root, root.get_meta("lights"))
	spawned[key] = root
	if _gatherable(int(e[3])) and int(e[2]) == 0 and not _decor(e):
		_list_resource(root, e)

	var cross_only: bool = e.size() >= 9 and e[8] is Array and "Cross" in e[8] and not "Cook" in e[8]
	if not cross_only and e.size() >= 8 and (String(e[7]) == "Fire" or String(e[7]).to_lower() in SPAWNED_RANGES):
		main.ranges[range_key] = String(e[7])



func _spawned_solid(row: Array, key: String) -> void :
	if main.player == null or row.size() < 14: return
	if spawned_solids.has(key):
		main.player.extra_solids.erase(spawned_solids[key])
		spawned_solids.erase(key)
	if row.size() >= 14 and bool(row[13]) and (int(row[14]) if row.size() >= 15 else int(row[2])) == main.player.level:
		var box: = [float(row[0]), float(row[1]), float(int(row[0]) + int(row[9])), float(int(row[1]) + int(row[10]))]
		if row.size() >= 20:
			box.append(float(row[19]))
		spawned_solids[key] = box
		main.player.extra_solids.append(box)



func _dress(root: Node3D) -> void :
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var nm: = String(mi.name)
		var last: = nm.get_slice("_", nm.get_slice_count("_") - 1)
		var tid: = int(last.substr(1)) if last.begins_with("t") else 0
		var mat: Material = WorldFx.object_material()
		if last.begins_with("t"):
			if tid == -4001:
				mat = preload("res://lava.gd").make_surface()
			elif tid < -2000:
				mat = preload("res://lava.gd").make_smoke( - tid - 2000)
			elif tid < -1000:
				mat = preload("res://lava.gd").make_glow( - tid - 1000)
			elif tid < 0:
				mat = WorldFx.translucent_material( - tid)
			else:
				mat = main._texture_material(tid)
		(mi as MeshInstance3D).material_override = mat




func _gatherable(id: int) -> bool:
	return main.world_pack != null and str((main.world_pack.res.get(str(id), {}) as Dictionary).get("v", "")) == "Chop down" and STUMPS.has(str((main.world_pack.res[str(id)] as Dictionary).get("n", "")))




func _decor(e: Array) -> bool:
	return e.size() >= 11 and e[8] is Array and (e[8] as Array).all( func(o): return o == null)



func _loc_size(id: int, angle: int) -> Vector2i:
	var def = main.world_pack._defs.get(id)
	if def == null:
		return Vector2i.ONE
	var s: = Vector2i(int(def[0]), int(def[1]))
	return Vector2i(s.y, s.x) if angle & 1 == 1 else s




func _list_resource(root: Node3D, e: Array) -> void :
	var x: = int(e[0])
	var z: = int(e[1])
	var id: = int(e[3])
	var meta: Dictionary = main.world_pack.res[str(id)]
	var fp: = _loc_size(id, int(e[6]))
	var rkey: = "%d,%d,0" % [x, z]
	var r: = {"a": root.find_children("*", "MeshInstance3D", true, false), "d": [], "pos": Vector2(x + 0.5, z + 0.5), 
		"name": str(meta["n"]), "verb": str(meta["v"]), "depleted": false, "stump": null}
	var stump: Node3D = main.world_pack.spawn_loc(int(STUMPS[str(meta["n"])]), int(e[5]), int(e[6]), x, z, 0, fp)
	if stump != null:
		stump.position = root.position
		_dress(stump)
		main.add_child(stump)
		r["stump"] = stump
		r["d"] = stump.find_children("*", "MeshInstance3D", true, false)
		for mi in r["d"]:
			(mi as MeshInstance3D).visible = false
	var was = main.resources.get(rkey)
	if was != null and was.get("stump") != null:
		(was["stump"] as Node).queue_free()
	main.resources[rkey] = r
	main.resources_revision += 1
	var rows: Array = main.interact._region(floori(x / 64.0), floori(z / 64.0)) if main.interact != null else []
	rows.append([x, z, 0, id, fp.x, fp.y])


func _unlist_resource(e: Array) -> void :
	var rkey: = "%d,%d,0" % [int(e[0]), int(e[1])]
	var r = main.resources.get(rkey)
	if r == null or r.get("stump") == null:
		return
	(r["stump"] as Node).queue_free()
	main.resources.erase(rkey)
	main.resources_revision += 1




func _turn_spawned(root: Node3D, e: Array, def: Array) -> void :
	if main.hub == null:
		return
	for h in main.hub.locs:
		if int(h["id"]) != int(e[3]) or int(h["x"]) != int(e[0]) or int(h["y"]) != int(e[1]):
			continue
		var snapped_bearing: int = [270, 0, 90, 180][int(e[6]) & 3]
		var turn: = deg_to_rad(wrapf(float(snapped_bearing - int(h["bearing"])), -180.0, 180.0))
		var pivot: = Vector3(int(e[0]) - floori(int(e[0]) / 64.0) * 64 + def[2] / 2.0, 0.0, - (int(e[1]) - floori(int(e[1]) / 64.0) * 64 + def[3] / 2.0))
		var rot: = Basis(Vector3.UP, turn)
		root.transform = Transform3D(rot, root.position + pivot - rot * pivot)
		return



func _hub_loc(e: Array) -> Dictionary:
	if main.hub == null:
		return {}
	for h in main.hub.locs:
		if int(h["id"]) == int(e[3]) and int(h["x"]) == int(e[0]) and int(h["y"]) == int(e[1]):
			return h
	return {}




func _list_spawned(id: int, x: int, z: int, level: int, def: Array, w: int, l: int) -> void :
	if main.interact == null:
		return
	main.interact.defs[str(id)] = def
	var rows: Array = main.interact._region(floori(x / 64.0), floori(z / 64.0))
	rows.append([x, z, level, id, w, l])


func _unlist_spawned(id: int, x: int, z: int) -> void :
	if main.interact == null:
		return
	var rows: Array = main.interact._region(floori(x / 64.0), floori(z / 64.0))
	for i in range(rows.size() - 1, -1, -1):
		if int(rows[i][0]) == x and int(rows[i][1]) == z and int(rows[i][3]) == id:
			rows.remove_at(i)




func animate(root: Node3D, loc: int, angle: int, shape: = 10, baked: = true) -> void :

	var native: = FileAccess.file_exists(preload("res://asset_path.gd").of("res://assets/gfx/%d.json" % (500000 + loc)))
	var sources: Array = root.get_meta("lights", [])
	if native:

		root.set_meta("lights", sources.map( func(source): return (source as Array).slice(0, 4)))
	else:
		for source in sources:
			if source.size() > 4: return
	if baked and not native and main.world_pack != null and main.world_pack.animate_spawned(root, loc, shape):
		return
	var c: = loc_actor(loc)
	if c == null:
		return

	if baked and not c.has_anim(String(c.get_meta("idle", "ready"))):
		c.free()
		return
	c.position = root.get_meta("origin", Vector3.ZERO)
	c.rotation.y = - angle * PI / 2.0
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).visible = false
	root.add_child(c)





func animate_static(mi: MeshInstance3D, loc: int) -> bool:
	if mi.get_parent() == null:
		return false
	var c: = loc_actor(loc)
	if c == null:
		return false
	c.position = mi.get_meta("loc_origin")
	c.rotation.y = - int(mi.get_meta("loc_angle")) * PI / 2.0
	c.visible = mi.visible
	mi.get_parent().add_child(c)
	mi.set_meta("anim_node", c)
	mi.visible = false
	return true




const LOC_GFX: = 500000
func loc_actor(loc: int) -> Node3D:
	var path: = preload("res://asset_path.gd").of("res://assets/gfx/%d.json" % (LOC_GFX + loc))
	var c: = preload("res://character.gd").new()
	if FileAccess.file_exists(path):
		if not c.load_from(path):
			c.free()
			return null
		c.set_meta("idle", "loop")
		if loc in OLM_LOCS:
			c.tree_entered.connect(_as_scenery.bind(c), CONNECT_ONE_SHOT)
	else:
		if main.npcs == null:
			c.free()
			return null
		if main.npcs.npc_pack == null:
			main.npcs.npc_pack = preload("res://npc_pack.gd").new()
			main.npcs.npc_pack.load_pack()
		var built: Array = main.npcs.npc_pack.build_loc(loc) if main.npcs.npc_pack.has_loc(loc) else []
		if built.is_empty() or not c.load_from_data("loc:%d" % loc, built[0], built[1]):
			c.free()
			return null
		c.set_meta("idle", "ready")
	c.play(String(c.get_meta("idle")))
	c.name = "LocAnimation"
	return c





const OLM_LOCS: = [29880, 29881, 29883, 29884, 29886, 29887]
func _as_scenery(c: Node3D) -> void :
	if not is_instance_valid(c):
		return
	c._process(0.0)
	for source in c._pose_mats.keys():
		c._pose_mats[source] = preload("res://sea_scenery.gd")._scenery_material(c._pose_mats[source])
	for surface in c.mi.mesh.get_surface_count():
		c.mi.set_surface_override_material(surface, c._pose_mats[c.mi.mesh.surface_get_material(surface)])



func show_dyn(d: Dictionary, on: bool) -> void :
	for mi in d["m"]:
		if not is_instance_valid(mi):
			continue
		var stand_in = mi.get_meta("anim_node") if mi.has_meta("anim_node") else null
		if stand_in != null and is_instance_valid(stand_in):
			stand_in.visible = on
			mi.visible = false
		else:
			mi.visible = on






func gate_far(px: float, pn: float, reach: float, view: = INF) -> void :
	if main.world_pack != null and main.world_pack.ok:


		for key in _pending_spawned.keys():
			var e: Array = _pending_spawned[key]
			if maxf(absf(float(e[0]) - px), absf(float(e[1]) - pn)) <= reach:
				_spawned_loc(e, key, true)
	for key in spawned:
		var root: Node3D = spawned[key]
		if not is_instance_valid(root):
			continue
		var p: = String(key).split(",")
		var d: = maxf(absf(float(p[0]) - px), absf(float(p[1]) - pn))
		var tag = root.get_node_or_null("LocLabel")
		if tag != null:
			(tag as Node3D).visible = d <= view
		var far: = d > reach
		if far != bool(root.get_meta("far", false)):
			root.set_meta("far", far)
			root.process_mode = Node.PROCESS_MODE_DISABLED if far else Node.PROCESS_MODE_INHERIT




func _ground_ready(e: Array) -> bool:
	if main.player == null:
		return true
	var id: = int(e[3])
	var plane: = int(e[2])
	var rk: = Vector3i(floori(int(e[0]) / 64.0), floori(int(e[1]) / 64.0), plane)
	if main.player.regions.has(rk) or main.player.regions.has(Vector3i(rk.x, rk.y, 0)):
		return true
	if OS.has_feature("web") or studio_fast_boot:



		return false
	return not (SPAWN_DEFS.has(id) or (plane == 0 and (_gatherable(id) or e.size() < 11)) or not _hub_loc(e).is_empty())



func _spawn_animation(root: Node3D, row: Array) -> void :
	_spawn_label(root, String(row[15]) if row.size() >= 16 else "")
	if row.size() < 13:
		return
	var actor: = root.get_node_or_null("LocAnimation")
	if actor != null:
		actor.set_process(bool(row[12]))
		for part in root.get_children():
			if String(part.name).begins_with("LocAnimationPart"):
				part.set_process(bool(row[12]))
		if actor.has_anim("fire0"):
			actor.speed = CANNON_TURN_PACE
		if actor.has_anim("fire0") and root.get_node_or_null("TurnSfx") == null and main != null:
			var turn = preload("res://loc_turn_sfx.gd").new()
			turn.name = "TurnSfx"
			turn.actor = actor
			turn.sfx = main.sfx
			turn.sound = CANNON_TURN_SOUND
			turn.starts = CANNON_TURN_START_OR if int(row[3]) == 43027 else CANNON_TURN_START
			root.set_meta("turn_starts", turn.starts)
			root.add_child(turn)



func _spawn_label(root: Node3D, text: String) -> void :
	var tag: Sprite3D = root.get_node_or_null("LocLabel")
	if text == "":
		if tag != null:
			tag.queue_free()
		return
	if tag == null:
		tag = preload("res://name_tag.gd").make()
		tag.name = "LocLabel"
		tag.position = (root.get_meta("origin", Vector3.ZERO) as Vector3) + Vector3(0, 1.6, 0)
		root.add_child(tag)
	if tag.get_meta("text", "") != text:
		tag.set_meta("text", text)
		preload("res://name_tag.gd").draw_runs(tag, [[text, Color("ff0000") if text == "0" else Color("ffff00")]])




const CANNON_TURN_START: = [0, 23, 48, 73, 98, 123, 148, 171, 194]
const CANNON_TURN_START_OR: = [0, 36, 72, 108, 144, 180, 216, 252, 288]
const CANNON_TURN_PACE: = 0.808
const CANNON_TURN_SOUND: = 2877



func loc_fire(key: String, dir: int) -> void :
	var root = spawned.get(key)
	if not is_instance_valid(root):
		return
	var actor = root.get_node_or_null("LocAnimation")
	if actor == null or not actor.has_anim("fire%d" % dir):
		return
	var label: = "fire%d" % dir
	actor.play_once(label, 1.0, 0.05)
	var until: = Time.get_ticks_msec() + 2000
	while is_instance_valid(actor) and actor.once and actor.current == label and Time.get_ticks_msec() < until:
		await main.get_tree().process_frame
	if not is_instance_valid(actor) or actor.once or actor.current != "ready":
		return
	var next: = (dir + 1) % 8
	var starts: Array = root.get_meta("turn_starts", CANNON_TURN_START)
	actor.time = actor.anim_length("ready") * starts[next] / float(starts[8])
	actor.fade = 1.0
	actor.speed = CANNON_TURN_PACE


func on_door(msg: Dictionary) -> void :
	if msg.has("instclear"):
		main.player.clear_instance_tiles()
	for e in msg["doors"]:
		var door_key: = str(e[0])
		var visible_now: bool = bool(e[2]) if e.size() > 2 else true
		if visible_now:
			main.loc_gone.erase("door:" + door_key)
		else:
			main.loc_gone["door:" + door_key] = true

		if bool(e[1]):
			main.door_open[door_key] = true
		else:
			main.door_open.erase(door_key)
		var d = main.doors.get(door_key)
		if d == null:
			continue
		var is_open: bool = bool(e[1])
		var changed: bool = bool(d.get("open", false)) != is_open
		d["open"] = is_open
		if changed:
			var dp: Vector2 = d["pos"]
			main.sfx.play_at(main.sfx.id_of("door_open" if is_open else "door_close"), Vector3(dp.x, 1.0, - dp.y), -2.0)
		for mi in d["c"]:
			(mi as MeshInstance3D).visible = visible_now and not is_open
		for mi in d["o"]:
			(mi as MeshInstance3D).visible = visible_now and is_open
	main.player.apply_door_flags(msg["flags"])
	if msg.has("tiles"):
		main.player.set_tiles(msg["tiles"], msg.has("inst"), msg.has("freed"))
	if msg.has("unfree"):
		main.player.unfree_tiles(msg["unfree"])
	if msg.has("snd") and msg.has("at"):
		var at: Array = msg["at"]
		main.sfx.play_at(main.sfx.id_of(String(msg["snd"])), Vector3(float(at[0]) + 0.5, 1.0, - (float(at[1]) + 0.5)), -2.0)
	if msg.has("camthrough"):
		main.player.add_cam_through(msg["camthrough"])
