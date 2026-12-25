@tool
extends RefCounted

















const PATH: = "res://world/registry/assets.json"
const VERSION: = 1
const WALL_SHAPES: = [0, 1, 2, 3, 9]
const DECOR_SHAPES: = [4, 5, 6, 7, 8]

var assets: = {}
var path: = PATH
var error: = ""


static var _shared: RefCounted



static func shared() -> RefCounted:
	if _shared == null:
		_shared = open(PATH)
	return _shared


static func open(p: = PATH) -> RefCounted:
	var r = load("res://world/wb_registry.gd").new()
	r.path = p
	r.reload()
	return r


func reload() -> void :
	assets = {}
	error = ""
	if not FileAccess.file_exists(path):
		return
	var j: = JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) != OK or not (j.data is Dictionary):
		error = "%s: bad JSON at line %d" % [path, j.get_error_line()]
		return
	if int(j.data.get("version", 0)) > VERSION:
		error = "%s is from a newer World Builder" % path
		return
	assets = (j.data.get("assets", {}) as Dictionary).duplicate(true)
	var level = load("res://world/wb_level.gd")
	for k in assets:
		assets[k] = level.integral(assets[k])


func save() -> String:
	var dir: = path.get_base_dir()
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var keys: = assets.keys()
	keys.sort()
	var ordered: = {}
	for k in keys:
		ordered[k] = assets[k]
	var tmp: = path + ".tmp"
	var f: = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return "cannot write " + tmp
	f.store_string(JSON.stringify({"version": VERSION, "assets": ordered}, " ", false))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
	return "" if DirAccess.rename_absolute(tmp, path) == OK else "cannot replace " + path


func has(id: String) -> bool:
	return assets.has(id)


func get_asset(id: String) -> Dictionary:
	return assets.get(id, {})



func resolve(id: String, original: = false) -> Dictionary:
	var a: Dictionary = assets.get(id, {})
	if a.is_empty():
		return {}
	var rep = a.get("replacement")
	if not original and rep is Dictionary and not (rep as Dictionary).is_empty():
		return rep
	return a.get("source", {})



static func cache_loc_id(loc: int, shape: int) -> String:
	return "loc_%d_s%d" % [loc, shape]




static func loc_collision(shape: int, block_walk: int, height: float) -> Dictionary:
	if shape in WALL_SHAPES:
		return {"kind": "wall", "tall": true}
	if shape in DECOR_SHAPES:
		return {"kind": "none", "tall": false}
	if shape == 22:
		return {"kind": "low", "tall": false} if block_walk == 1 else {"kind": "none", "tall": false}
	if block_walk == 0:
		return {"kind": "none", "tall": false}
	return {"kind": "block", "tall": height >= 0.9}




func register_cache_loc(row: Array, shape: int, export_info: Dictionary) -> String:
	var lid: = int(row[0])
	var id: = cache_loc_id(lid, shape)
	var a: Dictionary = assets.get(id, {})
	var nm: = str(row[1]) if str(row[1]) != "" else "Unnamed loc %d" % lid
	var b: Array = export_info.get("bounds", [0, 0, 0, 0, 0, 0]) if export_info.get("bounds") != null else [0, 0, 0, 0, 0, 0]
	var height: = float(b[3]) if b.size() == 6 else 1.0
	if a.is_empty():
		a = {"name": nm, "category": str(row[2]), "materials": {}, "replacement": null, 
			"provenance": {"origin": "osrs_cache", "licence": "", "author": "Jagex (OSRS cache)", "source_note": "loc %d shape %d" % [lid, shape]}, 
			"history": [{"when": Time.get_datetime_string_from_system(true), "what": "registered from the cache"}]}
	a["source"] = {"type": "cache_loc", "loc": int(export_info.get("drawn_id", lid)), "shape": shape}
	a["footprint"] = [int(row[4]), int(row[5])]
	a["rotation"] = "quarter"
	a["loc_info"] = {"resize": export_info.get("resize", [128, 128, 128]), "offset": export_info.get("offset", [0, 0, 0]), 
		"width": int(row[4]), "length": int(row[5]), "mirror": bool(export_info.get("mirror", false)), 
		"contour": bool(export_info.get("contour", false))}
	a["bounds"] = b
	if not a.has("collision") or a.get("collision_from_cache", true):
		a["collision"] = loc_collision(shape, int(row[6]), height)
		a["collision_from_cache"] = true
	assets[id] = a
	return id



func register_glb(id: String, name_: String, category: String, path_: String, bounds: AABB, provenance: Dictionary) -> String:
	var fp: = Vector2i(maxi(1, ceili(bounds.size.x - 0.05)), maxi(1, ceili(bounds.size.z - 0.05)))
	var a: Dictionary = assets.get(id, {})
	a["name"] = name_
	a["category"] = category
	a["source"] = {"type": "glb", "path": path_, "scale": 1.0, "yaw_deg": 0.0, "offset": [0.0, 0.0, 0.0]}
	a["footprint"] = [fp.x, fp.y]
	a["rotation"] = a.get("rotation", "quarter")
	a["bounds"] = [bounds.position.x, bounds.end.x, bounds.position.y, bounds.end.y, - bounds.end.z, - bounds.position.z]
	a["materials"] = a.get("materials", {})
	a["replacement"] = a.get("replacement")
	a["collision"] = a.get("collision", {"kind": "block", "tall": bounds.size.y >= 0.9})
	a["provenance"] = provenance
	var h: Array = a.get("history", [])
	h.append({"when": Time.get_datetime_string_from_system(true), "what": "registered from " + path_})
	a["history"] = h
	assets[id] = a
	return id



func set_replacement(id: String, rep: Dictionary, rep_bounds: = []) -> Array:
	var warn: = []
	var a: Dictionary = assets.get(id, {})
	if a.is_empty():
		return ["no asset " + id]
	var old_b: Array = a.get("bounds", [])
	if rep_bounds.size() == 6 and old_b.size() == 6:
		var ow: = float(old_b[1]) - float(old_b[0])
		var ol: = float(old_b[5]) - float(old_b[4])
		var nw: = float(rep_bounds[1]) - float(rep_bounds[0])
		var nl: = float(rep_bounds[5]) - float(rep_bounds[4])
		var fp: Array = a.get("footprint", [1, 1])
		if ceili(nw - 0.05) > int(fp[0]) or ceili(nl - 0.05) > int(fp[1]):
			warn.append("the replacement (%.2f x %.2f tiles) is larger than the footprint %d x %d: it will overlap neighbouring tiles" % [nw, nl, int(fp[0]), int(fp[1])])
		if absf(nw - ow) > 0.25 or absf(nl - ol) > 0.25:
			warn.append("the replacement's size differs from the original (%.2f x %.2f vs %.2f x %.2f tiles)" % [nw, nl, ow, ol])
		var oh: = float(old_b[3]) - float(old_b[2])
		var nh: = float(rep_bounds[3]) - float(rep_bounds[2])
		if (oh >= 0.9) != (nh >= 0.9):
			warn.append("the replacement changes whether it is tall (%.2f vs %.2f m): shots and collision may differ" % [nh, oh])
	a["replacement"] = rep
	a["replacement_bounds"] = rep_bounds
	var h: Array = a.get("history", [])
	h.append({"when": Time.get_datetime_string_from_system(true), "what": "replaced by " + JSON.stringify(rep)})
	a["history"] = h
	assets[id] = a
	return warn


func restore_source(id: String) -> void :
	var a: Dictionary = assets.get(id, {})
	if a.is_empty():
		return
	a["replacement"] = null
	a.erase("replacement_bounds")
	var h: Array = a.get("history", [])
	h.append({"when": Time.get_datetime_string_from_system(true), "what": "restored its source"})
	a["history"] = h
	assets[id] = a



func rename(old_id: String, new_id: String) -> String:
	if not assets.has(old_id):
		return "no asset " + old_id
	if assets.has(new_id):
		return new_id + " already exists"
	if not new_id.is_valid_identifier():
		return "ids are letters, digits and _"
	assets[new_id] = assets[old_id]
	assets.erase(old_id)
	return ""
