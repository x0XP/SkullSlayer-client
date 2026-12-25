@tool
extends RefCounted








const FORMAT: = "skullslayer-level"
const VERSION: = 1
const C: = preload("res://world/wb_coords.gd")

var id: = ""
var name: = ""
var type: = "arena_1v1"
var origin_square: = Vector2i(30, 10)
var squares: = Vector2i(1, 1)
var model_scale: = 1.0
var heights: = PackedFloat32Array()
var ground: = PackedInt32Array()
var ground_types: Array = ["grass"]
var placements: Array = []
var markers: Array = []
var materials: = {}
var theme: = ""
var settings: = {}
var base: = {}
var provenance: = {}
var extra: = {}
var _next_uid: = 1




func tiles() -> Vector2i:
	return squares * C.SQUARE


func corners() -> Vector2i:
	return tiles() + Vector2i.ONE



func origin_tile() -> Vector2i:
	return origin_square * C.SQUARE


func in_bounds(t: Vector2i) -> bool:
	var s: = tiles()
	return t.x >= 0 and t.y >= 0 and t.x < s.x and t.y < s.y



static func create(level_id: String, level_name: String, origin: Vector2i, sq: Vector2i, ground_type: = "grass", h: = 0.0) -> RefCounted:
	var lv = load("res://world/wb_level.gd").new()
	lv.id = level_id
	lv.name = level_name
	lv.origin_square = origin
	lv.squares = sq
	lv.ground_types = [ground_type]
	lv.reset_terrain(h)
	lv.provenance = {"created": Time.get_datetime_string_from_system(true), "tool": "world_builder %d" % VERSION}
	return lv


func reset_terrain(h: = 0.0) -> void :
	var c: = corners()
	heights = PackedFloat32Array()
	heights.resize(c.x * c.y)
	heights.fill(h)
	var t: = tiles()
	ground = PackedInt32Array()
	ground.resize(t.x * t.y)
	ground.fill(0)




func corner_h(cx: int, cy: int) -> float:
	var c: = corners()
	return heights[clampi(cy, 0, c.y - 1) * c.x + clampi(cx, 0, c.x - 1)]


func set_corner_h(cx: int, cy: int, h: float) -> void :
	var c: = corners()
	if cx >= 0 and cy >= 0 and cx < c.x and cy < c.y:
		heights[cy * c.x + cx] = h



func height_at(x: float, y: float) -> float:
	return C.bilinear(heights, corners().x, x, y)


func ground_at(t: Vector2i) -> int:
	return ground[t.y * tiles().x + t.x] if in_bounds(t) else -1


func set_ground(t: Vector2i, v: int) -> void :
	if in_bounds(t):
		ground[t.y * tiles().x + t.x] = v



func ground_index(role: String) -> int:
	var i: = ground_types.find(role)
	if i < 0:
		ground_types.append(role)
		i = ground_types.size() - 1
	return i




func new_uid(prefix: = "p") -> String:
	var u: = "%s_%06d" % [prefix, _next_uid]
	_next_uid += 1
	return u


func add_placement(asset: String, tile: Vector2i, rot: = 0, extra_fields: = {}) -> Dictionary:
	var p: Dictionary = {"uid": new_uid("p"), "asset": asset, "tile": [tile.x, tile.y], "rot": wrapi(rot, 0, 4)}
	for k in extra_fields:
		p[k] = extra_fields[k]
	p = integral(p)
	placements.append(p)
	return p


func find_placement(uid: String) -> int:
	for i in placements.size():
		if placements[i].get("uid", "") == uid:
			return i
	return -1


func add_marker(type_name: String, tile: Vector2i, props: = {}) -> Dictionary:
	var m: Dictionary = integral({"uid": new_uid("m"), "type": type_name, "tile": [tile.x, tile.y], "rot_deg": 0, "props": props.duplicate(true)})
	markers.append(m)
	return m




static func rle_floats(a: PackedFloat32Array) -> Array:
	var out: = []
	var i: = 0
	while i < a.size():
		var v: = snappedf(a[i], 0.001)
		var n: = 1
		while i + n < a.size() and is_equal_approx(snappedf(a[i + n], 0.001), v):
			n += 1
		out.append([v, n])
		i += n
	return out


static func unrle_floats(r: Array, size: int) -> PackedFloat32Array:
	var out: = PackedFloat32Array()
	for run in r:
		for k in int(run[1]):
			out.append(float(run[0]))
	if out.size() != size:
		return PackedFloat32Array()
	return out


static func rle_ints(a: PackedInt32Array) -> Array:
	var out: = []
	var i: = 0
	while i < a.size():
		var v: = a[i]
		var n: = 1
		while i + n < a.size() and a[i + n] == v:
			n += 1
		out.append([v, n])
		i += n
	return out


static func unrle_ints(r: Array, size: int) -> PackedInt32Array:
	var out: = PackedInt32Array()
	for run in r:
		for k in int(run[1]):
			out.append(int(run[0]))
	if out.size() != size:
		return PackedInt32Array()
	return out


const KNOWN: = ["format", "version", "id", "name", "type", "grid", "terrain", "placements", "markers", "materials", "theme", 
	"settings", "base", "provenance", "next_uid"]


func to_dict() -> Dictionary:
	var d: = {
		"format": FORMAT, "version": VERSION, "id": id, "name": name, "type": type, 
		"grid": {"origin_square": [origin_square.x, origin_square.y], "squares": [squares.x, squares.y], "tile_size": 1.0, 
			"model_scale": model_scale}, 
		"terrain": {"heights": rle_floats(heights), "ground": rle_ints(ground), "ground_types": ground_types.duplicate()}, 
		"placements": placements.duplicate(true), "markers": markers.duplicate(true), "materials": materials.duplicate(true), 
		"theme": theme, "settings": settings.duplicate(true), "base": base.duplicate(true), "provenance": provenance.duplicate(true), 
		"next_uid": _next_uid, 
	}
	for k in extra:
		if not d.has(k):
			d[k] = extra[k]
	return d



func from_dict(d: Dictionary) -> String:
	if d.get("format", "") != FORMAT:
		return "not a Skullslayer level (format %s)" % str(d.get("format", "missing"))
	var v: = int(d.get("version", 0))
	if v > VERSION:
		return "level version %d is newer than this World Builder (%d)" % [v, VERSION]
	d = migrate(d)
	id = str(d.get("id", ""))
	if id == "":
		return "the level has no id"
	name = str(d.get("name", id))
	type = str(d.get("type", "other"))
	var g: Dictionary = d.get("grid", {})
	var o: Array = g.get("origin_square", [0, 0])
	var s: Array = g.get("squares", [1, 1])
	origin_square = Vector2i(int(o[0]), int(o[1]))
	squares = Vector2i(maxi(int(s[0]), 1), maxi(int(s[1]), 1))
	if float(g.get("tile_size", 1.0)) != 1.0:
		return "tile size %s is not supported (1 tile = 1 unit)" % str(g.get("tile_size"))
	model_scale = float(g.get("model_scale", 1.0))
	var t: Dictionary = d.get("terrain", {})
	var c: = corners()
	heights = unrle_floats(t.get("heights", []), c.x * c.y)
	if heights.is_empty():
		return "terrain heights are damaged (expected %d corners)" % (c.x * c.y)
	var ts: = tiles()
	ground = unrle_ints(t.get("ground", []), ts.x * ts.y)
	if ground.is_empty():
		return "terrain ground layer is damaged (expected %d tiles)" % (ts.x * ts.y)
	ground_types = (t.get("ground_types", ["grass"]) as Array).duplicate()
	placements = (d.get("placements", []) as Array).map( func(x): return integral(x))
	markers = (d.get("markers", []) as Array).map( func(x): return integral(x))
	materials = (d.get("materials", {}) as Dictionary).duplicate(true)
	theme = str(d.get("theme", ""))
	settings = (d.get("settings", {}) as Dictionary).duplicate(true)
	base = (d.get("base", {}) as Dictionary).duplicate(true)
	provenance = (d.get("provenance", {}) as Dictionary).duplicate(true)
	_next_uid = int(d.get("next_uid", 1))
	for p in placements + markers:
		var u: = str(p.get("uid", ""))
		var n: = int(u.get_slice("_", 1)) if u.contains("_") else 0
		_next_uid = maxi(_next_uid, n + 1)
	extra = {}
	for k in d:
		if not KNOWN.has(k):
			extra[k] = d[k]
	return ""




static func integral(v):
	if v is float and v == floorf(v) and absf(v) < 1e+15:
		return int(v)
	if v is Array:
		return v.map( func(x): return integral(x))
	if v is Dictionary:
		var out: = {}
		for k in v:
			out[k] = integral(v[k])
		return out
	return v



static func migrate(d: Dictionary) -> Dictionary:
	return d


func save(path: String) -> String:
	var dir: = path.get_base_dir()
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var tmp: = path + ".tmp"
	var f: = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return "cannot write %s (%s)" % [tmp, error_string(FileAccess.get_open_error())]
	f.store_string(JSON.stringify(to_dict(), " ", false))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
	var err: = DirAccess.rename_absolute(tmp, path)
	return "" if err == OK else "cannot replace %s (%s)" % [path, error_string(err)]



static func load_file(path: String) -> Array:
	if not FileAccess.file_exists(path):
		return [null, "no level file at " + path]
	var text: = FileAccess.get_file_as_string(path)
	var j: = JSON.new()
	if j.parse(text) != OK:
		return [null, "%s: bad JSON at line %d (%s)" % [path, j.get_error_line(), j.get_error_message()]]
	if not (j.data is Dictionary):
		return [null, path + ": not a level (expected an object)"]
	var lv = load("res://world/wb_level.gd").new()
	var e: String = lv.from_dict(j.data)
	return [null if e != "" else lv, e]





func validate() -> Array:
	var out: = []
	if not id.is_valid_identifier():
		out.append({"level": "error", "text": "level id '%s' must be letters, digits and _" % id})
	if model_scale != 1.0:
		out.append({"level": "warning", "text": "models are drawn at %.2f: props will not match the world's scale" % model_scale})
	var seen: = {}
	for p in placements:
		var u: = str(p.get("uid", ""))
		if u == "" or seen.has(u):
			out.append({"level": "error", "text": "placement uid '%s' is missing or repeated" % u})
		seen[u] = true
		var t: Array = p.get("tile", [])
		if t.size() != 2 or not in_bounds(Vector2i(int(t[0]), int(t[1]))):
			out.append({"level": "error", "text": "placement %s is outside the level (%s)" % [u, str(t)]})
		if str(p.get("asset", "")) == "":
			out.append({"level": "error", "text": "placement %s has no asset" % u})
	for m in markers:
		var u: = str(m.get("uid", ""))
		if u == "" or seen.has(u):
			out.append({"level": "error", "text": "marker uid '%s' is missing or repeated" % u})
		seen[u] = true
		var t: Array = m.get("tile", [])
		if t.size() != 2 or not in_bounds(Vector2i(int(t[0]), int(t[1]))):
			out.append({"level": "error", "text": "marker %s (%s) is outside the level" % [u, str(m.get("type"))]})
	return out
