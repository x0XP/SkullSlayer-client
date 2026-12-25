@tool
extends RefCounted





const C: = preload("res://world/wb_coords.gd")
const DIR: = "res://world/prefabs"
const KEEP: = ["asset", "rot", "dz", "yaw_deg", "scale", "materials", "meta", "kit", "kit_piece", "kit_lock"]

var dir: = DIR



static func from_placements(name_: String, placements: Array, registry) -> Dictionary:
	if placements.is_empty():
		return {}
	var lo: = Vector2i(1 << 30, 1 << 30)
	var hi: = Vector2i( - (1 << 30), - (1 << 30))
	for p in placements:
		for t in load("res://world/wb_edit.gd").placement_tiles(p, registry):
			lo = Vector2i(mini(lo.x, t.x), mini(lo.y, t.y))
			hi = Vector2i(maxi(hi.x, t.x), maxi(hi.y, t.y))
	var items: = []
	for p in placements:
		var it: = {"rel": [int(p["tile"][0]) - lo.x, int(p["tile"][1]) - lo.y]}
		for k in KEEP:
			if p.has(k):
				it[k] = p[k]
		items.append(it)
	return {"version": 1, "name": name_, "size": [hi.x - lo.x + 1, hi.y - lo.y + 1], "items": items}



static func turned(prefab: Dictionary, rot: int, registry) -> Array:
	var size: = Vector2i(int(prefab["size"][0]), int(prefab["size"][1]))
	var items: Array = (prefab["items"] as Array).duplicate(true)
	for i in wrapi(rot, 0, 4):
		var out: = []
		for it in items:
			var fp: Array = registry.get_asset(str(it["asset"])).get("footprint", [1, 1]) if registry != null else [1, 1]
			var f: = C.footprint(int(fp[0]), int(fp[1]), int(it.get("rot", 0)))
			var x: = int(it["rel"][0])
			var y: = int(it["rel"][1])

			var n: Dictionary = it.duplicate(true)
			n["rel"] = [y, size.x - x - f.x]
			n["rot"] = wrapi(int(it.get("rot", 0)) + 1, 0, 4)
			out.append(n)
		items = out
		size = Vector2i(size.y, size.x)
	return [items, size]



static func place(level, prefab_id: String, prefab: Dictionary, at: Vector2i, rot: int, registry) -> Dictionary:
	var r: = turned(prefab, rot, registry)
	var inst: String = level.new_uid("pf")
	var out: = {}
	for it in r[0]:
		var uid: String = level.new_uid("p")
		var p: Dictionary = (it as Dictionary).duplicate(true)
		p.erase("rel")
		p["uid"] = uid
		p["tile"] = [at.x + int(it["rel"][0]), at.y + int(it["rel"][1])]
		p["prefab"] = {"id": prefab_id, "instance": inst}
		out[uid] = p
	return out


func save(id: String, prefab: Dictionary) -> String:
	if not id.is_valid_identifier():
		return "prefab ids are letters, digits and _"
	DirAccess.make_dir_recursive_absolute(preload("res://asset_path.gd").of(dir))
	var f: = FileAccess.open(dir.path_join(id + ".json"), FileAccess.WRITE)
	if f == null:
		return "cannot write the prefab"
	f.store_string(JSON.stringify(prefab, " ", false))
	return ""


func load_all() -> Dictionary:
	var out: = {}
	var d: = DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".json"):
			var p = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(f)))
			if p is Dictionary and p.has("items"):
				out[f.get_basename()] = load("res://world/wb_level.gd").integral(p)
	return out


func remove(id: String) -> void :
	var p: = dir.path_join(id + ".json")
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(preload("res://asset_path.gd").of(p))
