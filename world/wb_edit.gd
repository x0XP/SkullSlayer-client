@tool
extends RefCounted















const C: = preload("res://world/wb_coords.gd")


static func inverse(level, op: Dictionary) -> Dictionary:
	var inv: = {}
	if op.has("placements"):
		var m: = {}
		for uid in op["placements"]:
			var i: int = level.find_placement(uid)
			m[uid] = level.placements[i].duplicate(true) if i >= 0 else null
		inv["placements"] = m
	if op.has("markers"):
		var m: = {}
		for uid in op["markers"]:
			var i: = _find_marker(level, uid)
			m[uid] = level.markers[i].duplicate(true) if i >= 0 else null
		inv["markers"] = m
	if op.has("corners"):
		var cs: = []
		for c in op["corners"]:
			cs.append([c[0], c[1], level.corner_h(int(c[0]), int(c[1]))])
		inv["corners"] = cs
	if op.has("ground"):
		var gs: = []
		for g in op["ground"]:
			gs.append([g[0], g[1], level.ground_at(Vector2i(int(g[0]), int(g[1])))])
		inv["ground"] = gs
	if op.has("ground_types"):
		inv["ground_types"] = level.ground_types.duplicate()
	if op.has("materials"):
		var m: = {}
		for k in op["materials"]:
			m[k] = level.materials[k].duplicate(true) if level.materials.has(k) else null
		inv["materials"] = m
	if op.has("theme"):
		inv["theme"] = level.theme
	if op.has("settings"):
		var st: = {}
		for k in op["settings"]:
			st[k] = level.settings[k] if level.settings.has(k) else null
		inv["settings"] = st
	return inv


static func apply(level, op: Dictionary) -> Dictionary:
	var tiles: = {}
	var uids: = []
	if op.has("ground_types"):
		level.ground_types = (op["ground_types"] as Array).duplicate()
	if op.has("materials"):
		for k in op["materials"]:
			if op["materials"][k] == null:
				level.materials.erase(k)
			else:
				level.materials[k] = (op["materials"][k] as Dictionary).duplicate(true)
	if op.has("theme"):
		level.theme = str(op["theme"])
	if op.has("settings"):
		for k in op["settings"]:
			if op["settings"][k] == null:
				level.settings.erase(k)
			else:
				level.settings[k] = op["settings"][k]
	if op.has("placements"):
		for uid in op["placements"]:
			var p = op["placements"][uid]
			var i: int = level.find_placement(uid)
			if i >= 0:
				_touch(tiles, level.placements[i])
			if p == null:
				if i >= 0:
					level.placements.remove_at(i)
			else:
				var np: Dictionary = (p as Dictionary).duplicate(true)
				np["uid"] = uid
				if i >= 0:
					level.placements[i] = np
				else:
					level.placements.append(np)
				_touch(tiles, np)
			uids.append(uid)
	if op.has("markers"):
		for uid in op["markers"]:
			var m = op["markers"][uid]
			var i: = _find_marker(level, uid)
			if m == null:
				if i >= 0:
					level.markers.remove_at(i)
			else:
				var nm: Dictionary = (m as Dictionary).duplicate(true)
				nm["uid"] = uid
				if i >= 0:
					level.markers[i] = nm
				else:
					level.markers.append(nm)
			uids.append(uid)
	if op.has("corners"):
		for c in op["corners"]:
			var cx: = int(c[0])
			var cy: = int(c[1])
			level.set_corner_h(cx, cy, float(c[2]))
			for d in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
				tiles[Vector2i(cx, cy) + d] = true
	if op.has("ground"):
		for g in op["ground"]:
			var t: = Vector2i(int(g[0]), int(g[1]))
			level.set_ground(t, int(g[2]))
			tiles[t] = true
	return {"tiles": tiles.keys().filter( func(t): return level.in_bounds(t)), "uids": uids}


static func _find_marker(level, uid: String) -> int:
	for i in level.markers.size():
		if level.markers[i].get("uid", "") == uid:
			return i
	return -1


static func _touch(tiles: Dictionary, p: Dictionary) -> void :
	var t: Array = p.get("tile", [0, 0])
	tiles[Vector2i(int(t[0]), int(t[1]))] = true





static func occupancy(level, registry) -> Dictionary:
	var occ: = {}
	for p in level.placements:
		for t in placement_tiles(p, registry):
			if not occ.has(t):
				occ[t] = []
			occ[t].append(p["uid"])
	return occ


static func placement_tiles(p: Dictionary, registry) -> Array:
	var fp: Array = registry.get_asset(str(p.get("asset", ""))).get("footprint", [1, 1]) if registry != null else [1, 1]
	var t: Array = p.get("tile", [0, 0])
	return C.occupied(int(t[0]), int(t[1]), int(fp[0]), int(fp[1]), int(p.get("rot", 0)))




static func placement_problem(level, registry, asset: String, tile: Vector2i, rot: int, ignore_uids: = [], occ = null) -> String:
	var a: Dictionary = registry.get_asset(asset)
	if a.is_empty():
		return "unknown asset " + asset
	var fp: Array = a.get("footprint", [1, 1])
	var kind: = str(a.get("collision", {}).get("kind", "block"))
	if occ == null:
		occ = occupancy(level, registry)
	for t in C.occupied(tile.x, tile.y, int(fp[0]), int(fp[1]), rot):
		if not level.in_bounds(t):
			return "outside the level at %d,%d" % [t.x, t.y]
		if level.ground_at(t) < 0:
			return "over a hole at %d,%d" % [t.x, t.y]
		if kind == "none":
			continue
		for uid in occ.get(t, []):
			if uid in ignore_uids:
				continue
			var i: int = level.find_placement(uid)
			var other: = str(registry.get_asset(str(level.placements[i].get("asset", ""))).get("collision", {}).get("kind", "block")) if i >= 0 else "none"
			if other == "block" or (other == "wall" and kind != "wall"):
				return "tile %d,%d is taken by %s" % [t.x, t.y, uid]
	return ""





static func line_tiles(a: Vector2i, b: Vector2i) -> Array:
	var out: = []
	var dx: = absi(b.x - a.x)
	var dy: = - absi(b.y - a.y)
	var sx: = 1 if a.x < b.x else -1
	var sy: = 1 if a.y < b.y else -1
	var err: = dx + dy
	var p: = a
	while true:
		out.append(p)
		if p == b:
			break
		var e2: = 2 * err
		if e2 >= dy:
			err += dy
			p.x += sx
		if e2 <= dx:
			err += dx
			p.y += sy
	return out


static func rect_tiles(a: Vector2i, b: Vector2i) -> Array:
	var out: = []
	for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			out.append(Vector2i(x, y))
	return out



static func stepped(tiles: Array, fp: Vector2i) -> Array:
	var out: = []
	var taken: = {}
	for t in tiles:
		var ok: = true
		for dx in fp.x:
			for dy in fp.y:
				if taken.has(Vector2i(t.x + dx, t.y + dy)):
					ok = false
		if not ok:
			continue
		for dx in fp.x:
			for dy in fp.y:
				taken[Vector2i(t.x + dx, t.y + dy)] = true
		out.append(t)
	return out
