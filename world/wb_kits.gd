@tool
extends RefCounted











const PATH: = "res://world/registry/kits.json"
const PIECES: = ["straight", "corner", "end", "tee", "cross", "post", "door", "window"]
const N: = 1
const E: = 2
const S: = 4
const W: = 8

const JOINS: = {"straight": 5, "corner": 3, "end": 1, "tee": 7, "cross": 15, "post": 0}

var kits: = {}
var path: = PATH


static func open(p: = PATH) -> RefCounted:
	var k = load("res://world/wb_kits.gd").new()
	k.path = p
	if FileAccess.file_exists(p):
		var d = JSON.parse_string(FileAccess.get_file_as_string(p))
		if d is Dictionary:
			k.kits = load("res://world/wb_level.gd").integral(d.get("kits", {}))
	return k


func save() -> String:
	DirAccess.make_dir_recursive_absolute(preload("res://asset_path.gd").of(path.get_base_dir()))
	var f: = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return "cannot write " + path
	f.store_string(JSON.stringify({"version": 1, "kits": kits}, " ", false))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
	return "" if DirAccess.rename_absolute(path + ".tmp", path) == OK else "cannot replace " + path



static func turn(mask: int, r: int) -> int:
	var m: = mask
	for i in wrapi(r, 0, 4):
		m = ((m << 1) | (m >> 3)) & 15
	return m



static func piece_for(mask: int) -> Array:
	for piece in ["cross", "tee", "straight", "corner", "end", "post"]:
		for r in 4:
			if turn(JOINS[piece], r) == mask:
				return [piece, r]
	return ["post", 0]



static func kit_cells(level, kit_id: String) -> Dictionary:
	var out: = {}
	for p in level.placements:
		if str(p.get("kit", "")) == kit_id:
			out[Vector2i(int(p["tile"][0]), int(p["tile"][1]))] = str(p["uid"])
	return out




static func retile(level, kit_id: String, kit: Dictionary, tiles: Array, cells = null) -> Dictionary:
	if cells == null:
		cells = kit_cells(level, kit_id)
	var touched: = {}
	for t in tiles:
		touched[t] = true
		for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]:
			touched[t + d] = true
	var out: = {}
	for t in touched:
		if not cells.has(t):
			continue
		var uid: String = cells[t]
		var i: int = level.find_placement(uid)
		if i < 0:
			continue
		var p: Dictionary = level.placements[i]
		if p.get("kit_lock", false):
			continue
		var mask: = 0
		for b in [[Vector2i(0, 1), N], [Vector2i(1, 0), E], [Vector2i(0, -1), S], [Vector2i(-1, 0), W]]:
			if cells.has(t + b[0]):
				mask |= int(b[1])
		var pr: = piece_for(mask)
		var piece: String = pr[0]
		var keep: = str(p.get("kit_piece", ""))
		if keep in ["door", "window"] and piece == "straight":
			piece = keep
		var asset: = str(kit.get("pieces", {}).get(piece, kit.get("pieces", {}).get("straight", "")))
		var rot: = wrapi(int(pr[1]) + int(kit.get("turn", {}).get(piece, 0)), 0, 4)
		if str(p.get("asset", "")) == asset and int(p.get("rot", 0)) == rot and str(p.get("kit_piece", "")) == piece:
			continue
		var np: = p.duplicate(true)
		np["asset"] = asset
		np["rot"] = rot
		np["kit_piece"] = piece
		out[uid] = np
	return out




static func paint_op(level, kit_id: String, kit: Dictionary, new_tiles: Array) -> Dictionary:
	var cells: = kit_cells(level, kit_id)
	var added: = {}
	var ps: = {}
	for t in new_tiles:
		if cells.has(t) or not level.in_bounds(t):
			continue
		var uid: String = level.new_uid("p")
		var p: = {"uid": uid, "asset": str(kit.get("pieces", {}).get("post", "")), "tile": [t.x, t.y], "rot": 0, "kit": kit_id, "kit_piece": "post"}
		ps[uid] = p
		added[uid] = p
		cells[t] = uid

	var tmp = level.duplicate_for_edit() if level.has_method("duplicate_for_edit") else null
	if tmp == null:
		tmp = load("res://world/wb_level.gd").new()
		tmp.from_dict(level.to_dict())
	load("res://world/wb_edit.gd").apply(tmp, {"placements": added})
	var fixed: = retile(tmp, kit_id, kit, new_tiles, cells)
	for uid in fixed:
		ps[uid] = fixed[uid]
	return {"placements": ps}



static func erase_op(level, kit_id: String, kit: Dictionary, uids: Array) -> Dictionary:
	var cells: = kit_cells(level, kit_id)
	var tiles: = []
	var ps: = {}
	for uid in uids:
		var i: int = level.find_placement(uid)
		if i < 0:
			continue
		var t: = Vector2i(int(level.placements[i]["tile"][0]), int(level.placements[i]["tile"][1]))
		tiles.append(t)
		cells.erase(t)
		ps[uid] = null
	var fixed: = retile(level, kit_id, kit, tiles, cells)
	for uid in fixed:
		ps[uid] = fixed[uid]
	return {"placements": ps}
