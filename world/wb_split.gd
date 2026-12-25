@tool
extends RefCounted


















const A: = preload("res://world/wb_assets.gd")
const C: = preload("res://world/wb_coords.gd")
const M: = preload("res://world/wb_materials.gd")


const PROPS: = ["Pine_Tree_", "Autumn_Tree_", "Bush_", "Grass_Patch_", "Rock_Cluster_", "Plaza_Bench", "Plaza_Crate", "Plaza_Barrel", 
	"Plaza_Noticeboard", "Duel_Bench", "Housing_Bench", "Bank_Chest", "Bank_Coin_Pile", "Bank_Counter", "LMS_Weapon_Rack", 
	"Spawn_Guardian_Statue"]

const NEVER: = ["Brazier", "Torch", "Lantern", "Bonfire", "Fire", "Portal", "Light", "Ancient_Tree"]

const BAKERS: = {"floating_bastion.txt": "tools/extract/hub_grid.py"}
const CATEGORIES: = {"Tree": "trees", "Bush": "vegetation", "Grass": "vegetation", "Rock": "rocks", "Bench": "furniture", "Crate": "furniture", 
	"Barrel": "furniture", "Noticeboard": "decorations", "Chest": "furniture", "Coin": "decorations", "Counter": "furniture", 
	"Rack": "furniture", "Statue": "decorations"}


static func is_prop(name: String, prefixes: = PROPS) -> bool:
	for n in NEVER:
		if name.contains(n):
			return false
	for p in prefixes:
		if name.begins_with(p):
			return true
	return false



static func type_of(name: String) -> String:
	var re: = RegEx.create_from_string("(_\\d+[LR]?|_[LR])+$")
	return re.sub(name, "")



static func survey(level, prefixes: = PROPS) -> Dictionary:
	var path: = str(level.base.get("model", ""))
	if path == "":
		return {"parts": [], "kept": [], "error": "this level has no imported model"}
	var scene = A.glb_scene(path)
	if scene == null:
		return {"parts": [], "kept": [], "error": "the imported model %s is missing" % path}
	var hidden: Array = level.base.get("hide", [])
	var parts: = []
	var kept: = []
	for c in scene.get_children():
		var nm: = String(c.name)
		if not (c is MeshInstance3D) or nm in hidden or not is_prop(nm, prefixes):
			continue
		var mi: = c as MeshInstance3D
		var e: Vector3 = mi.transform.basis.get_euler()
		var s: Vector3 = mi.transform.basis.get_scale()
		if absf(e.x) > 0.01 or absf(e.z) > 0.01 or absf(s.x - s.y) > 0.002 or absf(s.x - s.z) > 0.002:
			kept.append({"name": nm, "why": "tilted or stretched"})
			continue
		var fire: = false
		for i in mi.mesh.get_surface_count():
			var m: = mi.mesh.surface_get_material(i)
			fire = fire or (m != null and String(m.resource_name).begins_with("M_Fire"))
		if fire:
			kept.append({"name": nm, "why": "has flames"})
			continue
		parts.append({"name": nm, "xf": mi.transform, "mesh": mi.mesh})
	scene.free()
	return {"parts": parts, "kept": kept, "error": ""}



static func baker_nodes(parts: Array) -> Dictionary:
	return {"nodes": parts.map( func(p): return {"name": p["name"], "x": p["xf"].origin.x, "y": - p["xf"].origin.z})}



static func rebake(level, parts: Array, work_dir: String) -> Array:
	var grid: = str(level.base.get("grid", "")).get_file()
	if not BAKERS.has(grid):
		return [{}, "this place's baker cannot leave parts out yet (%s)" % grid]
	var root: = preload("res://asset_path.gd").of("res://").trim_suffix("/").get_base_dir()
	DirAccess.make_dir_recursive_absolute(preload("res://asset_path.gd").of(work_dir))
	var nodes_file: = preload("res://asset_path.gd").of(work_dir.path_join("split_nodes.json"))
	var f: = FileAccess.open(nodes_file, FileAccess.WRITE)
	f.store_string(JSON.stringify(baker_nodes(parts)))
	f.close()
	var out: = []
	var code: = OS.execute("python", [root.path_join(BAKERS[grid]), "--split", nodes_file], out, true)
	var lines: PackedStringArray = (str(out[0]) if not out.is_empty() else "").strip_edges().split("\n")
	var j = JSON.parse_string(lines[lines.size() - 1]) if lines.size() > 0 and lines[lines.size() - 1] != "" else null
	if code != 0 or not (j is Dictionary) or not j.has("flags"):
		return [{}, "the baker failed (exit %d): %s" % [code, str(out[0]).right(400) if not out.is_empty() else ""]]
	return [j, ""]




static func plan(level, parts: Array, boxes: Dictionary, id_prefix: String) -> Dictionary:
	var k: = float(level.base.get("scale", 1.0))
	var c: Array = level.base.get("centre", [0, 0])
	var o: Vector2i = level.origin_tile()
	var base_xf: = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * k), Vector3(int(c[0]) - o.x, 0, - (int(c[1]) - o.y)))
	var by_mesh: = {}
	var order: = []
	for p in parts:
		var key: = geometry_key(p["mesh"])
		if not by_mesh.has(key):
			by_mesh[key] = []
			order.append(key)
		by_mesh[key].append(p)
	var assets: = {}
	var placements: = []
	var used: = {}
	for key in order:
		var members: Array = by_mesh[key]
		var ty: = _commonest_type(members)
		var id: = id_prefix + ty.to_snake_case()
		var n: = 2
		while used.has(id):
			id = id_prefix + ty.to_snake_case() + "_%d" % n
			n += 1
		used[id] = true
		var mesh: Mesh = members[0]["mesh"]
		var aabb: AABB = mesh.get_aabb()

		var fp: = Vector2i(maxi(1, roundi(aabb.size.x * k)), maxi(1, roundi(aabb.size.z * k)))
		var col: = {"kind": "none"}
		for mbr in members:
			var bs: Array = boxes.get(mbr["name"], [])
			bs = bs.filter( func(b): return bool(b.get("blocks", true)))
			if bs.is_empty():
				continue
			var b: Dictionary = bs[0]
			var sc: float = (mbr["xf"] as Transform3D).basis.get_scale().x
			var d: float = float(b["yaw_z"]) - (mbr["xf"] as Transform3D).basis.get_euler().y
			var bx: float = float(b["size"][0]) / sc
			var by: float = float(b["size"][1]) / sc
			if absf(sin(d)) > 0.7:
				var t: = bx
				bx = by
				by = t
			fp = Vector2i(maxi(1, ceili(bx - 0.05)), maxi(1, ceili(by - 0.05)))
			col = {"kind": "block", "tall": bool(b.get("tall", true))}
			break
		var slots: = []
		for i in mesh.get_surface_count():
			var m: = mesh.surface_get_material(i)
			if m != null and m.resource_name != "" and not (m.resource_name in slots):
				slots.append(m.resource_name)
		assets[id] = {"name": ty.replace("_", " "), "category": _category(ty), "mesh": mesh, "footprint": [fp.x, fp.y], "collision": col, 
			"bounds": AABB(aabb.position * k, aabb.size * k), "slots": slots, "parts": members.size()}
		for mbr in members:
			var w: Transform3D = base_xf * (mbr["xf"] as Transform3D)
			var east: float = w.origin.x
			var north: float = - w.origin.z
			var s: float = (mbr["xf"] as Transform3D).basis.get_scale().x
			var yaw_cw: float = - rad_to_deg((mbr["xf"] as Transform3D).basis.get_euler().y)
			var rot: int = posmod(roundi(yaw_cw / 90.0), 4)
			var rest: float = wrapf(yaw_cw - rot * 90.0, -180.0, 180.0)
			var f: Vector2i = C.footprint(fp.x, fp.y, rot)
			var tile: = Vector2i(roundi(east - f.x * 0.5), roundi(north - f.y * 0.5))
			if not level.in_bounds(tile):
				continue
			var off: = [snappedf(east - (tile.x + f.x * 0.5), 0.0001), snappedf(north - (tile.y + f.y * 0.5), 0.0001)]
			var dz: float = w.origin.y - level.height_at(tile.x + f.x * 0.5, tile.y + f.y * 0.5)
			placements.append({"asset": id, "tile": [tile.x, tile.y], "rot": rot, "yaw_deg": snappedf(rest, 0.001), "scale": snappedf(s, 0.0001), 
				"dz": snappedf(dz, 0.0001), "offset": off, "meta": {"from_base": mbr["name"]}})
	return {"assets": assets, "placements": placements}




static func geometry_key(mesh: Mesh) -> String:
	var parts: = [str(mesh.get_aabb())]
	for i in mesh.get_surface_count():
		var arr: Array = mesh.surface_get_arrays(i)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var m: = mesh.surface_get_material(i)
		parts.append("%d:%d:%s" % [vs.size(), hash(vs), m.resource_name if m != null else ""])
	return "|".join(parts)


static func _commonest_type(members: Array) -> String:
	var n: = {}
	var best: = ""
	for m in members:
		var ty: = type_of(str(m["name"]))
		n[ty] = int(n.get(ty, 0)) + 1
		if best == "" or n[ty] > n[best]:
			best = ty
	return best


static func _category(ty: String) -> String:
	for w in CATEGORIES:
		if ty.contains(w):
			return CATEGORIES[w]
	return "props"



static func texture_materials(level, mats) -> Dictionary:
	var out: = {}
	for l in level.base.get("lines", []):
		var p: = str(l).split(" ", false)
		if p.size() < 8 or p[0] != "material":
			continue
		var id: = "%s_%s" % [level.id, p[1].to_snake_case()]
		var d: Dictionary = M.default_material(p[1].replace("M_", "").replace("_", " ") + " (" + str(level.name) + ")")
		var metres: = maxf(float(p[4]), 0.1)
		d["albedo"] = "cache:%d" % int(p[3])
		d["color"] = [float(p[5]), float(p[6]), float(p[7]), 1.0]
		d["uv_scale"] = [1.0 / metres, 1.0 / metres]
		d["mapping"] = "world"
		d["cull"] = "back"
		d["provenance"] = {"origin": "osrs_cache", "licence": "", "author": "", "source_path": "cache texture %d (the place's own texture line)" % int(p[3])}
		mats.materials[id] = d
		out[p[1]] = id
	return out




static func apply(level, registry, mats, pl: Dictionary, flags: Array, models_dir: String) -> Dictionary:
	var dir: = models_dir.path_join(str(level.id))
	DirAccess.make_dir_recursive_absolute(preload("res://asset_path.gd").of(dir))
	var texmats: = texture_materials(level, mats) if mats != null else {}
	var k: = float(level.base.get("scale", 1.0))
	var written: = 0
	for id in pl["assets"]:
		var a: Dictionary = pl["assets"][id]
		var path: = dir.path_join(id + ".glb")
		var root: = Node3D.new()
		root.name = id
		var mi: = MeshInstance3D.new()
		mi.name = id
		mi.mesh = a["mesh"]
		root.add_child(mi)
		mi.owner = root
		var doc: = GLTFDocument.new()
		var st: = GLTFState.new()
		var e: = doc.append_from_scene(root, st)
		if e == OK:
			e = doc.write_to_filesystem(st, preload("res://asset_path.gd").of(path))
		root.free()
		if e != OK:
			return {"error": "could not write %s (error %d)" % [path, e]}
		written += 1
		registry.register_glb(id, str(a["name"]), str(a["category"]), path, a["bounds"], 
			{"origin": "original", "licence": "own work", "author": "Skullslayer (Blender generator)", "source_note": "split out of %s" % level.base.get("model", "")})
		var r: Dictionary = registry.assets[id]
		r["source"]["scale"] = k
		r["footprint"] = a["footprint"]
		r["collision"] = a["collision"]
		var am: = {}
		for slot in a["slots"]:
			if texmats.has(slot):
				am[slot] = texmats[slot]
		r["materials"] = am
		registry.assets[id] = r
	var names: = []
	for p in pl["placements"]:
		var q: Dictionary = (p as Dictionary).duplicate(true)
		q["uid"] = level.new_uid("p")
		level.placements.append(q)
		names.append(str(p["meta"]["from_base"]))
	var hide: Array = level.base.get("hide", [])
	for n in names:
		if not (n in hide):
			hide.append(n)
	level.base["hide"] = hide
	if not flags.is_empty():
		level.base["flags"] = flags
	level.base["split"] = {"when": Time.get_datetime_string_from_system(true), "parts": names.size(), "assets": (pl["assets"] as Dictionary).size()}
	return {"error": "", "assets": written, "placements": names.size(), "materials": texmats.size()}



static func hide_parts(scene: Node, names: Array) -> int:
	var n: = 0
	for nm in names:
		var c: = scene.get_node_or_null(NodePath(str(nm)))
		if c != null:
			scene.remove_child(c)
			c.free()
			n += 1
	return n





static func split_level(level_path: String, registry, mats, models_dir: = "res://world/models", prefix: = "") -> Dictionary:
	var L = load("res://world/wb_level.gd")
	var K = load("res://world/wb_bake.gd")
	var r: Array = L.load_file(level_path)
	var level = r[0]
	if level == null:
		return {"error": r[1]}
	var sv: Dictionary = survey(level)
	if sv["error"] != "":
		return {"error": sv["error"]}
	if sv["parts"].is_empty():
		return {"error": "nothing left to split (%d parts kept in the model)" % sv["kept"].size()}
	var work: = level_path.get_base_dir().path_join("backup")
	var rb: Array = rebake(level, sv["parts"], "user://wb_split")
	if rb[1] != "":
		return {"error": rb[1]}
	var before: = 0
	for row in level.base.get("flags", []):
		before += str(row).count(".")
	DirAccess.make_dir_recursive_absolute(preload("res://asset_path.gd").of(work))
	if not FileAccess.file_exists(work.path_join(".gdignore")):
		FileAccess.open(work.path_join(".gdignore"), FileAccess.WRITE).close()
	var e: = DirAccess.copy_absolute(preload("res://asset_path.gd").of(level_path), preload("res://asset_path.gd").of(work.path_join("level_before_split.json")))
	if e != OK:
		return {"error": "could not back the level up (error %d)" % e}
	var pl: Dictionary = plan(level, sv["parts"], rb[0]["boxes"], prefix if prefix != "" else str(level.id) + "_")
	var res: Dictionary = apply(level, registry, mats, pl, rb[0]["flags"], models_dir)
	if res["error"] != "":
		return res
	var errs: = [registry.save(), mats.save_library() if mats != null else "", level.save(level_path)]
	errs = errs.filter( func(x): return str(x) != "")
	if not errs.is_empty():
		return {"error": "; ".join(errs)}
	var be: String = K.save(level, registry, level_path.get_base_dir())
	if be != "":
		return {"error": "split, but the bake failed: " + be}
	var after: = 0
	for row in K.kinds(level, registry)[0]:
		after += str(row).count(".")
	res["kept"] = sv["kept"].size()
	res["walk_before"] = before
	res["walk_after"] = after
	return res



static func undo_split(level_path: String, registry) -> String:
	var bk: = level_path.get_base_dir().path_join("backup/level_before_split.json")
	if not FileAccess.file_exists(bk):
		return "this level was not split (no backup/level_before_split.json)"
	var e: = DirAccess.copy_absolute(preload("res://asset_path.gd").of(bk), preload("res://asset_path.gd").of(level_path))
	if e != OK:
		return "could not restore the backup (error %d)" % e
	var level = load("res://world/wb_level.gd").load_file(level_path)[0]
	if level == null:
		return "the backup could not be read"
	return load("res://world/wb_bake.gd").save(level, registry, level_path.get_base_dir())
