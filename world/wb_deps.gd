@tool
extends RefCounted








const L: = preload("res://world/wb_level.gd")
const A: = preload("res://world/wb_assets.gd")
const KINDS: = ["cache", "original", "licensed", "unknown", "missing"]



static func asset_kind(registry, id: String) -> Dictionary:
	if registry == null or not registry.has(id):
		return {"kind": "missing", "type": "", "provenance": {}, "replaced": false}
	var a: Dictionary = registry.get_asset(id)
	var src: Dictionary = registry.resolve(id)
	var prov: Dictionary = a.get("provenance", {})
	if src.has("from_asset") and registry.has(str(src["from_asset"])):
		prov = registry.get_asset(str(src["from_asset"])).get("provenance", {})
	var ty: = str(src.get("type", ""))
	var kind: = "missing"
	if ty == "cache_loc":
		kind = "cache"
	elif ty == "glb" or ty == "scene":
		kind = {"osrs_cache": "cache", "original": "original", "licensed": "licensed"}.get(str(prov.get("origin", "unknown")), "unknown")
	var rep = a.get("replacement")
	return {"kind": kind, "type": ty, "provenance": prov, "replaced": rep is Dictionary and not (rep as Dictionary).is_empty()}



static func file_problem(registry, id: String) -> String:
	if registry == null or not registry.has(id):
		return "not in the registry"
	var src: Dictionary = registry.resolve(id)
	match str(src.get("type", "")):
		"cache_loc":
			if not A.has_loc(int(src.get("loc", -1)), int(src.get("shape", 10))):
				return "cache model not exported yet (loc %d shape %d)" % [int(src.get("loc", -1)), int(src.get("shape", 10))]
		"glb":
			if not FileAccess.file_exists(str(src.get("path", ""))):
				return "model file missing: " + str(src.get("path", ""))
		"scene":
			if not ResourceLoader.exists(str(src.get("path", ""))):
				return "scene missing: " + str(src.get("path", ""))
		_:
			return "no source"
	return ""



static func material_ids(level, registry, mats) -> Dictionary:
	var out: = {}
	var add: = func(v) -> void :
		if str(v) != "":
			out[str(v)] = true
	for k in level.materials:
		var d = level.materials[k]
		if d is Dictionary:
			for s in d:
				add.call(d[s])
	if mats != null:
		for k in mats.global:
			add.call(mats.global[k])
		for k in (mats.themes.get(str(level.theme), {}).get("roles", {}) as Dictionary).values():
			add.call(k)
	if registry != null:
		var seen: = {}
		for p in level.placements:
			var aid: = str(p.get("asset", ""))
			if not seen.has(aid):
				seen[aid] = true
				for v in (registry.get_asset(aid).get("materials", {}) as Dictionary).values():
					add.call(v)
			for v in (p.get("materials", {}) as Dictionary).values():
				add.call(v)
	return out





static func report(level, registry, mats) -> Dictionary:
	var counts: = {}
	for k in KINDS:
		counts[k] = 0
	var per: = {}
	for p in level.placements:
		var aid: = str(p.get("asset", ""))
		per[aid] = int(per.get(aid, 0)) + 1
	var assets: = []
	var missing: = []
	for aid in per:
		var k: = asset_kind(registry, aid)
		counts[k["kind"]] += int(per[aid])
		var fp: = file_problem(registry, aid)
		var a: Dictionary = registry.get_asset(aid) if registry != null else {}
		assets.append({"id": aid, "name": str(a.get("name", aid)), "count": per[aid], "kind": k["kind"], "type": k["type"], 
			"origin": str(k["provenance"].get("origin", "unknown")), "licence": str(k["provenance"].get("licence", "")), 
			"author": str(k["provenance"].get("author", "")), "replaced": k["replaced"], "file": fp})
		if k["kind"] == "missing":
			missing.append("asset %s (used %d times) is not in the registry" % [aid, per[aid]])
		elif fp != "" and not fp.begins_with("cache model not exported"):
			missing.append("asset %s: %s" % [aid, fp])
	assets.sort_custom( func(x, y): return int(x["count"]) > int(y["count"]) or int(x["count"]) == int(y["count"]) and str(x["id"]) < str(y["id"]))
	var n: int = level.placements.size()
	var percent: = {}
	for k in KINDS:
		percent[k] = snappedf(100.0 * counts[k] / n, 0.1) if n > 0 else 0.0

	var tex: = {}
	var mat_rows: = []
	for mid in material_ids(level, registry, mats):
		var d: Dictionary = mats.materials.get(mid, {}) if mats != null else {}
		var problem: = ""
		if d.is_empty():
			problem = "not in the material library"
			missing.append("material %s is not in the library" % mid)
		for key in ["albedo", "normal"]:
			var ref: = str(d.get(key, ""))
			if ref.begins_with("cache:"):
				var tid: = int(ref.get_slice(":", 1))
				if not tex.has(tid):
					tex[tid] = []
				tex[tid].append("material " + mid)
			elif ref != "" and not FileAccess.file_exists(ref):
				problem = "texture file missing: " + ref
				missing.append("material %s: texture file missing (%s)" % [mid, ref])
		mat_rows.append({"id": mid, "origin": str(d.get("provenance", {}).get("origin", "unknown")), "problem": problem})

	var base: = {}
	if str(level.base.get("model", "")) != "":
		var bm: = str(level.base["model"])
		base = {"model": bm, "found": FileAccess.file_exists(bm), "cache_textures": 0}
		if not base["found"]:
			missing.append("the imported model %s is missing" % bm)
		for l in level.base.get("lines", []):
			var p: = str(l).split(" ", false)
			if p.size() >= 4 and p[0] == "material":
				for tid in [int(p[2]), int(p[3])]:
					if tid >= 0:
						if not tex.has(tid):
							tex[tid] = []
						tex[tid].append("imported texture line " + p[1])
						base["cache_textures"] += 1
	var tex_rows: = []
	var tids: = tex.keys()
	tids.sort()
	for tid in tids:
		tex_rows.append({"id": tid, "used_by": tex[tid]})
	return {"level": level.id, "type": level.type, "objects": n, "counts": counts, "percent": percent, "assets": assets, 
		"cache_textures": tex_rows, "materials": mat_rows, "base": base, "missing": missing}




static func release_check(rep: Dictionary, problems: = []) -> Dictionary:
	var blockers: = []
	var warnings: = []
	var cache_assets: Array = rep["assets"].filter( func(a): return a["kind"] == "cache")
	if not cache_assets.is_empty():
		var n: = 0
		for a in cache_assets:
			n += int(a["count"])
		blockers.append("%d objects (%d assets) still draw cache models: %s" % [n, cache_assets.size(), 
			", ".join(cache_assets.slice(0, 5).map( func(a): return str(a["id"]))) + (" ..." if cache_assets.size() > 5 else "")])
	for a in rep["assets"]:
		if a["kind"] == "unknown":
			blockers.append("asset %s: nobody said where its model comes from (provenance)" % a["id"])
		elif a["kind"] == "licensed" and str(a["licence"]).strip_edges() == "":
			blockers.append("asset %s is licensed but has no licence written down" % a["id"])
		elif a["kind"] in ["original", "licensed"] and str(a["author"]).strip_edges() == "":
			warnings.append("asset %s has no author" % a["id"])
	if not rep["cache_textures"].is_empty():
		blockers.append("%d cache textures are still used (%s)" % [rep["cache_textures"].size(), 
			", ".join(rep["cache_textures"].slice(0, 6).map( func(t): return str(t["id"])))])
	for m in rep["missing"]:
		blockers.append(m)
	for p in problems:
		if p["level"] == "error":
			blockers.append("level check: " + str(p["text"]))
	return {"ready": blockers.is_empty(), "blockers": blockers, "warnings": warnings}



static func all_levels(registry, mats, dir: = "res://levels") -> Array:
	var out: = []
	var d: = DirAccess.open(dir)
	if d == null:
		return out
	var subs: = d.get_directories()
	subs.sort()
	for sub in subs:
		var p: = dir.path_join(sub).path_join("level.json")
		if not FileAccess.file_exists(p):
			continue
		var r: Array = L.load_file(p)
		if r[0] == null:
			out.append({"id": sub, "error": r[1]})
		else:
			out.append({"id": sub, "report": report(r[0], registry, mats)})
	return out



static func totals(rows: Array) -> Dictionary:
	var counts: = {}
	for k in KINDS:
		counts[k] = 0
	var n: = 0
	for row in rows:
		if row.has("report"):
			n += int(row["report"]["objects"])
			for k in KINDS:
				counts[k] += int(row["report"]["counts"][k])
	var percent: = {}
	for k in KINDS:
		percent[k] = snappedf(100.0 * counts[k] / n, 0.1) if n > 0 else 0.0
	return {"objects": n, "counts": counts, "percent": percent}
