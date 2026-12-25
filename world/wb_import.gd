@tool
extends RefCounted











const L: = preload("res://world/wb_level.gd")
const C: = preload("res://world/wb_coords.gd")
const ORIGINAL: = "res://assets/original"
const KEEP: = ["model", "show", "ground", "lights", "scale", "material", "portal", "leaves", "light"]



static func places() -> Array:
	var out: = []
	var d: = DirAccess.open(ORIGINAL)
	if d == null:
		return out
	for sub in d.get_directories():
		var sd: = DirAccess.open(ORIGINAL.path_join(sub))
		if sd == null:
			continue
		for f in sd.get_files():
			if f.ends_with(".txt"):
				var p: = ORIGINAL.path_join(sub).path_join(f)
				var g: = parse_grid(p)
				if g.get("model", "") != "":
					out.append(["%s/%s" % [sub, f], p])
	return out




static func parse_grid(path: String) -> Dictionary:
	var f: = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"error": "cannot read " + path}
	var out: = {"squares": [0, 0, 1, 1], "centre": Vector2i.ZERO, "model": "", "scale": 1.0, "lines": [], "markers": [], "flags": [], 
		"heights": PackedFloat32Array()}
	var mode: = ""
	var w: = 64
	var h: = 64
	while not f.eof_reached():
		var line: = f.get_line().strip_edges()
		if line == "":
			continue
		if mode == "flags":
			out["flags"].append(line)
			if out["flags"].size() == h:
				mode = ""
			continue
		if line.begins_with("#"):
			continue
		if mode == "heights":
			for v in line.split(" ", false):
				out["heights"].append(float(v))
			continue
		var p: = line.split(" ", false)
		match p[0]:
			"square", "squares":
				out["squares"] = [int(p[1]), int(p[2]), int(p[3]) if p.size() > 4 else 1, int(p[4]) if p.size() > 4 else 1]
				w = int(out["squares"][2]) * 64
				h = int(out["squares"][3]) * 64
			"centre":
				out["centre"] = Vector2i(int(p[1]), int(p[2]))
			"marker":
				out["markers"].append([p[1], float(p[2]), float(p[3]), float(p[4]) if p.size() > 4 else 0.0, float(p[5]) if p.size() > 5 else 0.0])
			"flags":
				mode = "flags"
			"heights":
				mode = "heights"
			_:
				if p[0] == "model":
					out["model"] = p[1]
				if p[0] == "scale":
					out["scale"] = float(p[1])
				if p[0] in KEEP:
					out["lines"].append(line)
	if out["flags"].size() != h:
		return {"error": "%s: the walk grid is short (%d of %d rows)" % [path, out["flags"].size(), h]}
	if out["heights"].size() != (w + 1) * (h + 1):
		return {"error": "%s: the heights are short (%d of %d corners)" % [path, out["heights"].size(), (w + 1) * (h + 1)]}
	return out



static func marker_type(name: String) -> String:
	var n: = name.to_lower()
	if n.contains("spawn") and (n.contains("player") or n.contains("initial")):
		return "player_spawn"
	if n.contains("portal"):
		return "portal"
	if n.contains("interaction") or n.contains("queue"):
		return "interaction"
	if n.contains("spectator") or n.contains("camera"):
		return "spectator_camera"
	if n.contains("return") or n.contains("exit"):
		return "instance_transition"
	if n.contains("waiting") or n.contains("gathering"):
		return "party_area"
	return "marker"






static func refresh_base(level) -> String:
	var grid: = str(level.base.get("grid", ""))
	if grid == "":
		return "this level is not an imported place"
	var g: = parse_grid(grid)
	if g.has("error"):
		return g["error"]
	var sq: Array = g["squares"]
	if Vector2i(sq[0], sq[1]) != level.origin_square or Vector2i(sq[2], sq[3]) != level.squares:
		return "the place moved or changed size (%s): import it again" % str(sq)
	if (g["heights"] as PackedFloat32Array).size() != level.heights.size():
		return "the place's heights do not match the level's: import it again"
	var src_dir: = grid.get_base_dir()
	var lines: Array = []
	for line in g["lines"]:
		var p: = str(line).split(" ", false)
		if p[0] == "model" and not p[1].begins_with("res://"):
			lines.append("model " + src_dir.path_join(p[1]))
		else:
			lines.append(line)
	level.heights = g["heights"]
	level.base["lines"] = lines
	level.base["flags"] = g["flags"]
	level.base["centre"] = [g["centre"].x, g["centre"].y]
	level.base["scale"] = float(g["scale"])
	level.base["model"] = src_dir.path_join(str(g["model"]))
	level.provenance["refreshed"] = Time.get_datetime_string_from_system(true)
	return ""



static func import_place(grid_path: String, level_id: String, level_type: String, levels_dir: = "res://levels") -> Array:
	if not level_id.is_valid_identifier():
		return [null, "the level id must be letters, digits and _"]
	var dir: = levels_dir.path_join(level_id)
	if DirAccess.dir_exists_absolute(preload("res://asset_path.gd").of(dir)):
		return [null, "%s already exists: pick another id (nothing was overwritten)" % dir]
	var g: = parse_grid(grid_path)
	if g.has("error"):
		return [null, g["error"]]

	var backup: = dir.path_join("backup")
	DirAccess.make_dir_recursive_absolute(preload("res://asset_path.gd").of(backup))
	var gi: = FileAccess.open(backup.path_join(".gdignore"), FileAccess.WRITE)
	if gi != null:
		gi.close()
	var src_dir: = grid_path.get_base_dir()
	var sd: = DirAccess.open(src_dir)
	for f in sd.get_files():
		if f.ends_with(".import"):
			continue
		var err: = DirAccess.copy_absolute(preload("res://asset_path.gd").of(src_dir.path_join(f)), preload("res://asset_path.gd").of(backup.path_join(f)))
		if err != OK:
			return [null, "backup of %s failed (%s): nothing imported" % [f, error_string(err)]]

	var sq: Array = g["squares"]
	var lv = L.create(level_id, "%s (imported)" % grid_path.get_file().get_basename().capitalize(), Vector2i(sq[0], sq[1]), Vector2i(sq[2], sq[3]), "invisible")
	lv.type = level_type
	lv.heights = g["heights"]
	lv.model_scale = float(g["scale"])
	var rel: = grid_path.trim_prefix(ORIGINAL + "/")
	var lines: Array = []
	for line in g["lines"]:
		var p: = str(line).split(" ", false)
		if p[0] == "model" and not p[1].begins_with("res://"):
			lines.append("model " + src_dir.path_join(p[1]))
		else:
			lines.append(line)
	lv.base = {"grid": grid_path, "replaces": rel, "backup": backup, "centre": [g["centre"].x, g["centre"].y], "lines": lines, 
		"flags": g["flags"], "model": src_dir.path_join(str(g["model"])), "scale": float(g["scale"])}
	var o: Vector2i = lv.origin_tile()
	var c: Vector2i = g["centre"]
	for m in g["markers"]:
		var wx: float = c.x + float(m[1])
		var wy: float = c.y + float(m[2])
		var t: = Vector2i(clampi(floori(wx) - o.x, 0, lv.tiles().x - 1), clampi(floori(wy) - o.y, 0, lv.tiles().y - 1))
		lv.markers.append(L.integral({"uid": str(m[0]), "type": marker_type(str(m[0])), "tile": [t.x, t.y], 
			"pos": [snappedf(float(m[1]), 0.001), snappedf(float(m[2]), 0.001), snappedf(float(m[3]), 0.001)], 
			"rot_deg": snappedf(rad_to_deg(float(m[4])), 0.01), "props": {"name": str(m[0])}}))
	lv.settings["imported_from"] = grid_path
	lv.provenance["imported"] = Time.get_datetime_string_from_system(true)
	var e: String = lv.save(dir.path_join("level.json"))
	if e != "":
		return [null, e]
	return [lv, ""]
