@tool
extends RefCounted














const C: = preload("res://world/wb_coords.gd")
const E: = preload("res://world/wb_edit.gd")
const MK: = preload("res://world/wb_markers.gd")
const STEP: = 0.6
const LEDGE: = 0.8
const OVERHEAD: = 1.5


const RING_SQUARES_X: = 10
const RING_SQUARES_Y: = [10, 41]





static func kinds(level, registry) -> Array:
	var t: Vector2i = level.tiles()
	var k: = []
	k.resize(t.y)
	var centre: = PackedFloat32Array()
	centre.resize(t.x * t.y)
	var base_flags: Array = level.base.get("flags", [])
	var imported: bool = base_flags.size() == t.y
	for y in (t.y if imported else 0):
		var row: = (str(base_flags[y]) + ".".repeat(t.x)).left(t.x).to_ascii_buffer()
		for x in t.x:
			if row[x] != 46 and row[x] != 126:
				row[x] = 35
			if level.ground_at(Vector2i(x, y)) < 0:
				row[x] = 126 if row[x] == 46 else row[x]
		k[y] = row
	for y in (0 if imported else t.y):
		var row: = PackedByteArray()
		row.resize(t.x)
		row.fill(46)
		for x in t.x:
			var hs: = [level.corner_h(x, y), level.corner_h(x + 1, y), level.corner_h(x, y + 1), level.corner_h(x + 1, y + 1)]
			centre[y * t.x + x] = level.height_at(x + 0.5, y + 0.5)
			if level.ground_at(Vector2i(x, y)) < 0 or hs.max() - hs.min() > STEP:
				row[x] = 126
		k[y] = row

	var ledges: = []
	for y in (0 if imported else t.y):
		for x in t.x:
			if k[y][x] != 46:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = Vector2i(x, y) + d
				if n.x < 0 or n.y < 0 or n.x >= t.x or n.y >= t.y or k[n.y][n.x] == 126 and level.ground_at(n) < 0:
					continue
				if centre[y * t.x + x] - centre[n.y * t.x + n.x] > LEDGE:
					ledges.append(Vector2i(x, y))
					break
	for v in ledges:
		k[v.y][v.x] = 126

	for p in level.placements:
		var a: Dictionary = registry.get_asset(str(p.get("asset", ""))) if registry != null else {}
		var col: Dictionary = a.get("collision", {"kind": "block", "tall": true})
		var kind: = str(col.get("kind", "block"))
		if kind == "none" or float(p.get("dz", 0.0)) >= OVERHEAD:
			continue
		var ch: = 35 if kind == "wall" or (kind == "block" and bool(col.get("tall", true))) else 126
		for tt in E.placement_tiles(p, registry):
			if tt.x >= 0 and tt.y >= 0 and tt.x < t.x and tt.y < t.y and (ch == 35 or k[tt.y][tt.x] == 46):
				k[tt.y][tt.x] = ch

	for m in level.markers:
		if str(m.get("type", "")) == "nav_blocker":
			for tt in MK.tiles(m):
				if tt.x >= 0 and tt.y >= 0 and tt.x < t.x and tt.y < t.y:
					k[tt.y][tt.x] = 35
	var rows: = []
	var counts: = {"walk": 0, "low": 0, "tall": 0}
	for y in t.y:
		var s: String = (k[y] as PackedByteArray).get_string_from_ascii()
		rows.append(s)
		counts["walk"] += s.count(".")
		counts["low"] += s.count("~")
		counts["tall"] += s.count("#")
	return [rows, counts]



static func grid_text(level, registry) -> String:
	var r: = kinds(level, registry)
	var rows: Array = r[0]
	var t: Vector2i = level.tiles()
	var o: Vector2i = level.origin_tile()
	var imported: bool = level.base.has("replaces")
	var bc: Array = level.base.get("centre", [o.x, o.y])
	var c: = Vector2i(int(bc[0]), int(bc[1]))
	var lines: = PackedStringArray([
		"# World Builder level %s (baked from levels/%s/level.json by the World Builder: rebake it there, do not edit)." % [level.id, level.id], 
		"# Local coordinates are tiles from `centre`: x east, y north, z up.", 
		"level %s" % level.id, 
		"type %s" % level.type, 
		"squares %d %d %d %d" % [level.origin_square.x, level.origin_square.y, level.squares.x, level.squares.y], 
		"centre %d %d" % [c.x, c.y], 
		"level_file res://levels/%s/level.json" % level.id, 
	])
	if imported:
		lines.append("replaces %s" % str(level.base["replaces"]))
		for l in level.base.get("lines", []):
			lines.append(str(l))
		for h in level.base.get("hide", []):
			lines.append("hide %s" % str(h))
	else:
		lines.append("show %d" % int(maxi(t.x, t.y) + 160))
		lines.append("ground none")
	for m in level.markers:
		var mt: Array = m.get("tile", [0, 0])
		var pos: Array = m.get("pos", [])
		var mx: float
		var my: float
		var mz: float
		if pos.size() == 3:
			mx = float(pos[0])
			my = float(pos[1])
			mz = float(pos[2])
		else:
			var mc: Vector2 = Vector2(MK.size_of(m)) * 0.5 if MK.is_area(str(m.get("type", ""))) else Vector2(0.5, 0.5)
			mx = o.x - c.x + int(mt[0]) + mc.x
			my = o.y - c.y + int(mt[1]) + mc.y
			mz = level.height_at(int(mt[0]) + mc.x, int(mt[1]) + mc.y)
		var mname: = "%s.%s" % [str(m.get("type", "marker")), str(m.get("uid", ""))]
		lines.append("marker %s %.3f %.3f %.3f %.4f" % [mname, mx, my, mz, deg_to_rad(float(m.get("rot_deg", 0.0)))])
		if MK.is_area(str(m.get("type", ""))):
			var a0: Vector2i = o - c + MK.tile_of(m)
			var a1: Vector2i = a0 + MK.size_of(m)
			lines.append("area %s %d %d %d %d" % [mname, a0.x, a0.y, a1.x, a1.y])
		var props: Dictionary = m.get("props", {})
		for key in props:
			var v: = str(props[key]).replace("""
""", " ").strip_edges()
			if v != "":
				lines.append("prop %s %s %s" % [mname, key, v])
	lines.append("# flags: one row per tile row from the south (north = %d + row), one character per tile from the west: . walk, ~ low, # tall" % o.y)
	lines.append("flags")
	lines.append_array(PackedStringArray(rows))
	lines.append("# heights: the tile corners, %d rows from the south, %d values from the west (metres)" % [t.y + 1, t.x + 1])
	lines.append("heights")
	var cw: int = t.x + 1
	for cy in t.y + 1:
		var vals: = PackedStringArray()
		for cx in cw:
			vals.append(String.num(level.heights[cy * cw + cx], 3))
		lines.append(" ".join(vals))
	return "\n".join(lines) + "\n"



static func save(level, registry, dir: = "") -> String:
	var d: = dir if dir != "" else "res://levels/" + str(level.id)
	DirAccess.make_dir_recursive_absolute(preload("res://asset_path.gd").of(d))
	var path: = d.path_join(str(level.id) + ".grid")
	var tmp: = path + ".tmp"
	var f: = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return "cannot write " + tmp
	f.store_string(grid_text(level, registry))
	f.close()
	return "" if DirAccess.rename_absolute(tmp, path) == OK else "cannot replace " + path






static func taken_squares(level_id: String, index_path: = "res://.wb_editor/cache_index.json") -> Dictionary:
	var out: = {}
	if FileAccess.file_exists(index_path):
		var idx = JSON.parse_string(FileAccess.get_file_as_string(index_path))
		if idx is Dictionary and idx.has("squares"):
			for which in ["live", "legacy"]:
				var list = idx["squares"].get(which)
				if list is Array:
					for sq in list:
						out[Vector2i(int(sq[0]), int(sq[1]))] = "the OSRS map (%s cache)" % which
	for y in range(RING_SQUARES_Y[0], RING_SQUARES_Y[1] + 1):
		out[Vector2i(RING_SQUARES_X, y)] = "the PvP ring's rooms"
	for base in ["res://assets/original", "res://levels"]:
		var d: = DirAccess.open(base)
		if d == null:
			continue
		for sub in d.get_directories():
			if base == "res://levels" and sub == level_id:
				continue
			var sd: = DirAccess.open(base.path_join(sub))
			if sd == null:
				continue
			for f in sd.get_files():
				if not (f.ends_with(".txt") or f.ends_with(".grid")):
					continue
				var sq: = _squares_line(base.path_join(sub).path_join(f))
				if sq.size() == 4:
					for x in sq[2]:
						for y in sq[3]:
							out[Vector2i(sq[0] + x, sq[1] + y)] = "%s/%s" % [sub, f]
	return out


static func _squares_line(path: String) -> Array:
	var f: = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return []
	for i in 40:
		if f.eof_reached():
			break
		var p: = f.get_line().strip_edges().split(" ", false)
		if p.size() >= 3 and (p[0] == "square" or p[0] == "squares"):
			return [int(p[1]), int(p[2]), int(p[3]) if p.size() > 4 else 1, int(p[4]) if p.size() > 4 else 1]
	return []



static func square_problems(level, taken: Dictionary) -> Array:
	var out: = []
	for x in level.squares.x:
		for y in level.squares.y:
			var sq: Vector2i = level.origin_square + Vector2i(x, y)
			if taken.has(sq):
				out.append("map square %d,%d is already %s" % [sq.x, sq.y, taken[sq]])
	return out



static func free_origin(size: Vector2i, taken: Dictionary, near: = Vector2i(30, 10)) -> Vector2i:
	for r in 40:
		for dx in range( - r, r + 1):
			for dy in range( - r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var o: = near + Vector2i(dx, dy)
				if o.x < 1 or o.y < 1:
					continue
				var ok: = true
				for x in size.x:
					for y in size.y:
						if taken.has(o + Vector2i(x, y)):
							ok = false
				if ok:
					return o
	return near
