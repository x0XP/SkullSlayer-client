extends RefCounted
static var index_before_upload: = true









const Bundle: = preload("res://asset_bundle.gd")
const Inst: = preload("res://instanced.gd")
const WorldFx: = preload("res://world_fx.gd")
const SeaScenery: = preload("res://sea_scenery.gd")
const ProcTrees: = preload("res://proc_trees.gd")
const StairOpening: = preload("res://stair_opening.gd")
const DIR: = "res://assets/world"
const KIND_PLAIN: = 0
const KIND_DOOR: = 1
const KIND_RES: = 2
const KIND_CROP: = 3
const HYDRA_VENTS: = [34568, 34569, 34570]




const SERVER_HIDDEN: = [32862, 32736, 29885, 29888, 29882, 29879, 30018, 30027, 30069, 30072, 31672, 31673, 31684, 51999, 52998]


const DEN_ANIMATED: = [7224, 7225, 7227, 7228, 7229, 7230, 7241, 7248, 7252, 7253, 24991, 9099, 9100, 9101, 9115, 9123, 6203, 14437, 14438, 55243, 55246, 55206]
const FLIP: = 100
const DOOR: = 200
const MAIN: = 2147483647
const CHUNK: = 16.0


static var merge_objects: = true
const MERGE_CAP: = 250000


static var batch_map: = true
const WATER_RGB: = 3039134
const FLAT_WATER: = [40, 157]


const FLAT_WATER_TEX: = 1
const SUPERBLACK_CAP: = 37491
const HOLE_COLOR: = Color(0, 0, 0)
const WIN: = 2
const WSIZE: = 64 + 2 * WIN + 1


const SHAPE_POINTS: = [[1, 3, 5, 7], [1, 3, 5, 7], [1, 3, 5, 7], [1, 3, 5, 7, 6], [1, 3, 5, 7, 6], [1, 3, 5, 7, 6], 
	[1, 3, 5, 7, 6], [1, 3, 5, 7, 2, 6], [1, 3, 5, 7, 2, 8], [1, 3, 5, 7, 2, 8], [1, 3, 5, 7, 11, 12], 
	[1, 3, 5, 7, 11, 12], [1, 3, 5, 7, 13, 14]]
const SHAPE_TRIS: = [[0, 1, 2, 3, 0, 0, 1, 3], [1, 1, 2, 3, 1, 0, 1, 3], [0, 1, 2, 3, 1, 0, 1, 3], 
	[0, 0, 1, 2, 0, 0, 2, 4, 1, 0, 4, 3], [0, 0, 1, 4, 0, 0, 4, 3, 1, 1, 2, 4], 
	[0, 0, 4, 3, 1, 0, 1, 2, 1, 0, 2, 4], [0, 1, 2, 4, 1, 0, 1, 4, 1, 0, 4, 3], 
	[0, 4, 1, 2, 0, 4, 2, 5, 1, 0, 4, 5, 1, 0, 5, 3], [0, 4, 1, 2, 0, 4, 2, 3, 0, 4, 3, 5, 1, 0, 4, 5], 
	[0, 0, 4, 5, 1, 4, 1, 2, 1, 4, 2, 3, 1, 4, 3, 5], 
	[0, 0, 1, 5, 0, 1, 4, 5, 0, 1, 2, 4, 1, 0, 5, 3, 1, 5, 4, 3, 1, 4, 2, 3], 
	[1, 0, 1, 5, 1, 1, 4, 5, 1, 1, 2, 4, 0, 0, 5, 3, 0, 5, 4, 3, 0, 4, 2, 3], 
	[1, 0, 5, 4, 1, 0, 1, 5, 0, 0, 4, 3, 0, 4, 5, 3, 0, 5, 2, 3, 0, 1, 2, 5]]
const POINT_XY: = {1: Vector2(0, 0), 2: Vector2(0.5, 0), 3: Vector2(1, 0), 4: Vector2(1, 0.5), 5: Vector2(1, 1), 6: Vector2(0.5, 1), 
	7: Vector2(0, 1), 8: Vector2(0, 0.5), 9: Vector2(0.5, 0.25), 10: Vector2(0.75, 0.5), 11: Vector2(0.5, 0.75), 12: Vector2(0.25, 0.5), 
	13: Vector2(0.25, 0.25), 14: Vector2(0.75, 0.25), 15: Vector2(0.75, 0.75), 16: Vector2(0.25, 0.75)}

var ok: = false
var lib: = ""
var squares: = {}
var res: = {}
var _under: = {}
var _over: = {}
var _tex_rgb: = {}
var _defs: = {}
var _tiles: = {}
var _tile_use: = {}
var _mutex: = Mutex.new()
var _sea_effects: = {}
var _loc_anims: = {}
var _loc_steps: = {}
var _ground_masks: = {}
var _item_supports: = {}
var _falloff: = {}
var _item_heights: = {}
var few_supports: = OS.has_feature("web")
var _support_rows: = {}
var _support_reach: = -1.0
var _gnome_log_vertices: = PackedVector3Array()
var timing = null
var house_kitchen: = false
var house_rooms: = {}
var _house_templates: = {}
var chambers_scene: RefCounted = null


func set_chambers_scene(data: Dictionary) -> bool:
	var next: RefCounted = null
	if not data.is_empty():
		next = preload("res://chambers_scene.gd").new()
		if not next.configure(data): return false
	_mutex.lock()
	var changed: Array = []
	if chambers_scene != null: changed.append_array(chambers_scene.keys)
	if next != null: changed.append_array(next.keys)
	chambers_scene = next
	for key in changed:
		_tiles.erase(key)
		_tile_use.erase(key)
	_item_heights.clear()
	_support_rows.clear()
	_mutex.unlock()
	return true

func set_house_rooms(layout: Dictionary) -> bool:
	if house_rooms == layout:
		return false
	_mutex.lock()
	house_rooms = layout.duplicate(true)
	for x in [104, 105]:
		for y in [104, 105, 106, 107]:
			_tiles.erase(Vector2i(x, y))
	_item_heights.clear()
	_support_rows.clear()
	_mutex.unlock()
	return true



func set_house_kitchen(on: bool) -> bool:
	if house_kitchen == on:
		return false
	_mutex.lock()
	house_kitchen = on
	_tiles.erase(Vector2i(104, 104))
	_item_heights.clear()
	_support_rows.clear()
	_mutex.unlock()
	return true


func load_pack() -> bool:
	StairOpening.load_data()
	var wf: = FileAccess.open(DIR + "/world.json", FileAccess.READ)
	if wf == null:
		return false
	var w = JSON.parse_string(wf.get_as_text())
	if not (w is Dictionary):
		return false
	for s in w["squares"]:
		squares[Vector2i(int(s[0]), int(s[1]))] = int(s[2])
	res = w.get("res", {})
	var ff: = FileAccess.open(DIR + "/floors.json", FileAccess.READ)
	var fl = JSON.parse_string(ff.get_as_text()) if ff != null else null
	if not (fl is Dictionary):
		return false
	for k in fl["under"]:
		_under[int(k)] = _rgb(int(fl["under"][k]))
	for k in fl["over"]:
		_over[int(k)] = [int(fl["over"][k][0]), int(fl["over"][k][1])]
	for k in FLAT_WATER:
		if _over.has(k) and int(_over[k][1]) == -1:
			_over[k] = [0, FLAT_WATER_TEX]
	for k in fl["tex_rgb"]:
		var c: Array = fl["tex_rgb"][k]
		_tex_rgb[int(k)] = Color(float(c[0]), float(c[1]), float(c[2]))
	var d: = _unpack(DIR + "/locdefs.bin")
	if d.size() < 4:
		return false
	var p: = 4
	for _i in d.decode_u32(0):
		_defs[d.decode_u32(p)] = _def_row(d, p)
		p += 19
	_load_def_addons()
	lib = preload("res://asset_path.gd").of(DIR + "/lib.pack")
	var sea = JSON.parse_string(Bundle.text("res://assets/sea_scenery/locs.json"))
	if sea is Dictionary:
		_sea_effects = sea

	var animated = JSON.parse_string(Bundle.text("res://assets/loc_anims/locs.json"))
	if animated is Dictionary:
		for k in animated:
			var parts: PackedStringArray = str(k).split(":")
			_loc_anims[(int(parts[0]) << 8) | int(parts[1])] = animated[k]
	var steps = JSON.parse_string(Bundle.text("res://assets/loc_anims/steps.json"))
	if steps is Dictionary:
		for k in steps:
			_loc_steps[int(k)] = int(steps[k])
	var supports: = FileAccess.open(DIR + "/item_supports.json", FileAccess.READ)
	if supports != null:
		for id in JSON.parse_string(supports.get_as_text()):
			_item_supports[int(id)] = true
	var falloff: = FileAccess.open(DIR + "/falloff_locs.json", FileAccess.READ)
	if falloff != null:
		for id in JSON.parse_string(falloff.get_as_text()):
			_falloff[int(id)] = true
	ok = true
	return true


func has(key: Vector2i) -> bool:
	return squares.has(key) or (chambers_scene != null and chambers_scene.owns(key))




func _load_def_addons() -> void :
	var dir: = DIR + "/locdefs.d"
	var names: = Array(Bundle.names_in(dir))
	if DirAccess.dir_exists_absolute(dir):
		names.append_array(Array(DirAccess.get_files_at(dir)))
	for n in names:
		var d: = Bundle.bytes(dir + "/" + String(n))
		if String(n).ends_with(".bin") and d.size() == 19 and String(n).trim_suffix(".bin") == str(d.decode_u32(0)):
			_defs[d.decode_u32(0)] = _def_row(d, 0)


var _def_missing: = {}



func _def_addon(loc: int):
	var d: = Bundle.bytes(DIR + "/locdefs.d/%d.bin" % loc)
	if d.size() != 19 or d.decode_u32(0) != loc:
		return null
	_defs[loc] = _def_row(d, 0)
	return _defs[loc]



static func _def_row(d: PackedByteArray, p: int) -> PackedFloat32Array:
	return PackedFloat32Array([d[p + 4], d[p + 5], d.decode_u16(p + 6), d.decode_u16(p + 8), d.decode_u16(p + 10), 
		d.decode_s16(p + 12), d.decode_s16(p + 14), d.decode_s16(p + 16), d[p + 18]])


static func _unpack(path: String) -> PackedByteArray:
	var raw: = Bundle.bytes(path)
	if raw.size() < 8:
		return PackedByteArray()
	return raw.slice(4).decompress(raw.decode_u32(0), FileAccess.COMPRESSION_DEFLATE)


static func _rgb(v: int) -> Color:
	return Color(((v >> 16) & 255) / 255.0, ((v >> 8) & 255) / 255.0, (v & 255) / 255.0)







func _square(key: Vector2i):
	_mutex.lock()
	if _tiles.has(key):
		_tile_use[key] = Time.get_ticks_msec()
		var hit = _tiles[key]
		_mutex.unlock()
		return hit
	_mutex.unlock()
	var sq = _decode(key) if has(key) else null
	if sq != null and not sq.is_empty():
		_restore_dungeon_ground(key, sq)
	var rows: = _supports_of(sq) if few_supports else []
	if few_supports and sq != null and not sq.is_empty():
		sq["cols"] = _columns_of(sq)
	_mutex.lock()
	if few_supports:
		_support_rows[key] = rows
	_tiles[key] = sq
	_tile_use[key] = Time.get_ticks_msec()
	_mutex.unlock()
	return sq




func _supports_of(sq) -> Array:
	var out: = []
	for _x in 64:
		out.append(PackedByteArray())
	if sq == null or sq.is_empty():
		return out
	var pl: PackedByteArray = sq["pl"]
	var p: = 0
	for _i in int(sq["pl_n"]):
		var kind: = pl[p + 7]
		if kind == KIND_PLAIN and pl[p + 5] in [9, 10, 11, 22] and _item_supports.has(pl.decode_u16(p)):
			out[pl[p + 2]].append_array(pl.slice(p, p + 8))
		p += 11 if kind == KIND_DOOR or kind == KIND_RES else 8
	return out



func _columns_of(sq: Dictionary) -> Array:
	var out: = []
	for _x in 64:
		out.append(PackedByteArray())
	var pl: PackedByteArray = sq["pl"]
	var p: = 0
	for _i in int(sq["pl_n"]):
		var kind: = pl[p + 7]
		if kind == KIND_PLAIN:
			out[pl[p + 2]].append_array(pl.slice(p, p + 8))
		p += 11 if kind == KIND_DOOR or kind == KIND_RES else 8
	return out



func _support_rows_at(key: Vector2i, x: int) -> PackedByteArray:
	_mutex.lock()
	var rows = _support_rows.get(key)
	_mutex.unlock()
	if rows == null:
		var sq = _square(key)
		_mutex.lock()
		if not _support_rows.has(key):
			_support_rows[key] = _supports_of(sq)
		rows = _support_rows[key]
		_mutex.unlock()
	var out: = PackedByteArray()
	for c in range(maxi(0, x - ceili(_support_reach)), mini(63, x) + 1):
		out.append_array(rows[c])
	return out




func _restore_dungeon_ground(key: Vector2i, sq: Dictionary) -> void :
	var planes: Array = {
		Vector2i(46, 149): [0], Vector2i(44, 82): [0, 1, 2], Vector2i(44, 83): [0, 1, 2], 
		Vector2i(45, 82): [0, 1, 2], Vector2i(45, 83): [0, 1, 2], 
	}.get(key, [])
	if planes.is_empty(): return
	sq["draw_kind"] = sq["kind"].duplicate()
	sq["draw_under"] = sq["under"].duplicate()
	for plane: int in planes:
		var kinds: PackedByteArray = sq["kind"][plane].duplicate()
		var under: PackedInt32Array = sq["under"][plane].duplicate()
		var flags: PackedByteArray = sq["flags"][plane]
		for i in 4096:
			if flags[i] & 4: continue
			if kinds[i] == 3:
				kinds[i] = 1
		sq["draw_kind"][plane] = kinds
		sq["draw_under"][plane] = under



func forget_tiles(keep: Dictionary, idle_msec: = 20000) -> void :
	_mutex.lock()
	var now: = Time.get_ticks_msec()
	for k in _tiles.keys():
		if not keep.has(k) and now - int(_tile_use.get(k, 0)) > idle_msec:
			_tiles.erase(k)
			_tile_use.erase(k)
	_mutex.unlock()


func _decode(key: Vector2i) -> Dictionary:
	if chambers_scene != null and chambers_scene.owns(key):
		return chambers_scene.square(key, _decode_original, _defs)
	return _decode_original(key)

func _decode_original(key: Vector2i) -> Dictionary:
	if key.x in [104, 105] and key.y in [104, 105, 106, 107] and not house_rooms.is_empty():
		return _house_square(key)
	var path: = "res://assets/construction/kitchen.bin" if key == Vector2i(104, 104) and house_kitchen else DIR + "/sq/%d_%d.bin" % [key.x, key.y]
	return _decode_data(_unpack(path), key)


func _decode_data(d: PackedByteArray, key: = Vector2i(-1, -1)) -> Dictionary:
	if d.size() < 4 or d.slice(0, 4).get_string_from_ascii() != "WSQ1":
		return {}
	var p: = 4
	var sq: = {"h": [], "col": [], "kind": [], "under": [], "tex": [], "shape": [], "rot": [], "flags": []}
	for plane in 4:
		var h: = PackedFloat32Array()
		h.resize(4096)
		for i in 4096:
			h[i] = - d.decode_s16(p + i * 2) / 128.0
		p += 8192
		var under_at: = p
		var over_at: = p + 8192
		p += 16384
		var shape: = d.slice(p, p + 4096)
		var rot: = d.slice(p + 4096, p + 8192)
		var flags: = d.slice(p + 8192, p + 12288)
		p += 12288
		var col: = PackedColorArray()
		col.resize(4096)
		var kind: = PackedByteArray()
		kind.resize(4096)
		var tex: = PackedInt32Array()
		tex.resize(4096)
		var invisible_floor: = PackedByteArray()
		invisible_floor.resize(4096)
		var under: = PackedInt32Array()
		under.resize(4096)
		for i in 4096:

			var ov: = d.decode_u16(over_at + i * 2) - 1
			var un: = d.decode_u16(under_at + i * 2) - 1
			under[i] = un if un >= 0 and _under.has(un) else -1
			tex[i] = -1
			var k: = 0
			var hidden: = false
			if ov >= 0 and _over.has(ov):
				var o: Array = _over_at(ov, key)
				var rgb: int = o[0]
				var t: int = o[1]
				if rgb != 16711935:
					k = 2
					if t != -1:
						tex[i] = t
					col[i] = _tex_rgb.get(t, _rgb(WATER_RGB)) if (t != -1 and rgb == 0) else _rgb(rgb)
				else:
					hidden = true
			if k == 0 and un >= 0 and _under.has(un):
				k = (4 if plane == 0 and ov == 151 else 3) if hidden else 1
				col[i] = _under[un]
			invisible_floor[i] = 1 if hidden and un < 0 else 0
			kind[i] = k
		sq["h"].append(h)
		sq["col"].append(col)
		if not sq.has("invisible_floor"):
			sq["invisible_floor"] = []
		sq["invisible_floor"].append(invisible_floor)
		sq["kind"].append(kind)
		sq["under"].append(under)
		sq["tex"].append(tex)
		sq["shape"].append(shape)
		sq["rot"].append(rot)
		sq["flags"].append(flags)
	var n: = d.decode_u32(p)
	p += 4
	var pl_at: = p
	var ground_kind: PackedByteArray = sq["kind"][0] if sq["kind"].size() > 0 else PackedByteArray()
	for _i in n:
		var kind: = d[p + 7]
		if d[p + 5] == 10 and (d[p + 4] & 3) == 0 and not ground_kind.is_empty() and _falloff.has(d.decode_u16(p)):
			var ti: = d[p + 2] * 64 + d[p + 3]
			if ground_kind[ti] == 3:
				ground_kind[ti] = 4
		p += 8 + (3 if kind == KIND_DOOR or kind == KIND_RES else 0)
	sq["pl"] = d.slice(pl_at, p)
	sq["pl_n"] = n
	var mask: = d[p]
	p += 1
	var cols: = {}
	for lv in 4:
		if mask & (1 << lv):
			cols[lv] = d.slice(p, p + 4096)
			p += 4096
	sq["colflags"] = cols
	return sq


func _house_template(name: String) -> Dictionary:
	_mutex.lock()
	var cached: Dictionary = _house_templates.get(name, {})
	_mutex.unlock()
	if not cached.is_empty():
		return cached
	var decoded: = _decode_data(_unpack("res://assets/construction/rooms/" + name + ".bin"))
	_mutex.lock()
	_house_templates[name] = decoded
	_mutex.unlock()
	return decoded




const HOUSE_GRASS: = 4530


func _house_square(key: Vector2i) -> Dictionary:


	var style: = int(house_rooms.get("style", 0))
	var sq: = (_house_template("yard_s%d" % style) if style > 0 else {}).duplicate(true)
	if sq.is_empty():
		sq = _house_template("yard").duplicate(true)
	if sq.is_empty():
		return {}
	var floor_index: = 1 if key.y >= 106 else 0
	var offset: = Vector2i((key.x - 104) * 64, (key.y - 104 - floor_index * 2) * 64)
	var end: = 8 + (int(house_rooms.get("dimension", 3)) + 2) * 8
	var col: PackedByteArray = sq["colflags"][0]
	var kinds: PackedByteArray = sq["kind"][0]
	var underlays: PackedInt32Array = sq["under"][0]
	var textures: PackedInt32Array = sq["tex"][0]
	for x in 64:
		for y in 64:
			var ax: = x + offset.x
			var ay: = y + offset.y
			var at: = x * 64 + y
			col[at] = 0 if floor_index == 0 and ax >= 9 and ay >= 9 and ax < end - 1 and ay < end - 1 else 16
			if floor_index == 1 or ax < 8 or ay < 8 or ax >= end or ay >= end:
				kinds[at] = 0
				underlays[at] = -1
				textures[at] = -1
	sq["kind"][0] = kinds
	sq["under"][0] = underlays
	sq["tex"][0] = textures
	var placements: = PackedByteArray()
	var count: = 0
	var yard_pl: PackedByteArray = sq["pl"]
	var yard_at: = 0
	for _i in int(sq["pl_n"]):
		var size: = 8 + (3 if yard_pl[yard_at + 7] in [KIND_DOOR, KIND_RES] else 0)
		var x: = int(yard_pl[yard_at + 2]) + offset.x
		var y: = int(yard_pl[yard_at + 3]) + offset.y
		var occupied: = false
		for row in house_rooms.get("rooms", []):
			if (int(row[6]) if row.size() > 6 else 0) != floor_index:
				continue
			var ox: = 16 + int(row[2]) * 8
			var oy: = 16 + int(row[3]) * 8
			occupied = occupied or (x >= ox and y >= oy and x < ox + 8 and y < oy + 8)
		if floor_index == 0 and not occupied and x >= 8 and y >= 8 and x < end and y < end and yard_pl.decode_u16(yard_at) != HOUSE_GRASS:
			placements.append_array(yard_pl.slice(yard_at, yard_at + size))
			count += 1
		yard_at += size

	if floor_index == 1:
		for row in house_rooms.get("rooms", []):
			if row.size() < 7 or int(row[6]) != 1:
				continue
			var origin: = Vector2i(16 + int(row[2]) * 8, 16 + int(row[3]) * 8) - offset
			for dx in 8:
				for dy in 8:
					var at: = origin + Vector2i(dx, dy)
					if at.x >= 0 and at.x < 64 and at.y >= 0 and at.y < 64:
						col[at.x * 64 + at.y] = 0
	for row in house_rooms.get("rooms", []):

		if not row is Array or row.size() < 5:
			continue
		if (int(row[6]) if row.size() > 6 else 0) != floor_index:
			continue

		var room: = _house_template("%d_%d_s%d" % [int(row[1]), int(row[4]) & 3, style]) if style > 0 else {}
		if room.is_empty():
			room = _house_template("%d_%d" % [int(row[1]), int(row[4]) & 3])
		if room.is_empty():
			continue
		var origin: = Vector2i(16 + int(row[2]) * 8, 16 + int(row[3]) * 8) - offset
		var room_col: PackedByteArray = room["colflags"][0]
		for dx in range(-1, 9):
			for dy in range(-1, 9):
				var x: = origin.x + dx
				var y: = origin.y + dy
				if x >= 0 and x < 64 and y >= 0 and y < 64:
					col[x * 64 + y] = col[x * 64 + y] | room_col[(24 + dx) * 64 + 24 + dy]
					if row.size() > 5 and row[5] is Array and row[5].size() == 100:
						col[x * 64 + y] = col[x * 64 + y] | int(row[5][(dx + 1) * 10 + dy + 1])
		if origin.x < 0 or origin.x >= 64 or origin.y < 0 or origin.y >= 64:
			continue
		for field in ["h", "col", "kind", "under", "tex", "shape", "rot", "flags"]:
			var values = sq[field][0]
			for dx in 8:
				for dy in 8:
					values[(origin.x + dx) * 64 + origin.y + dy] = room[field][0][(24 + dx) * 64 + 24 + dy]
			sq[field][0] = values
		var pl: PackedByteArray = room["pl"]
		var p: = 0
		for _i in int(room["pl_n"]):
			var size: = 8 + (3 if pl[p + 7] in [KIND_DOOR, KIND_RES] else 0)
			if pl.decode_u16(p) == HOUSE_GRASS:
				p += size
				continue
			var entry: = pl.slice(p, p + size)
			if entry.decode_u16(0) == DYNAMIC_WINDOW:
				entry.encode_u16(0, _house_window(row, floor_index, int(entry[2]) - 24, int(entry[3]) - 24))
			entry[2] = int(entry[2]) + origin.x - 24
			entry[3] = int(entry[3]) + origin.y - 24
			placements.append_array(entry)
			count += 1
			p += size
	if floor_index == 0:
		count += _house_roofs(offset, placements)
	sq["colflags"][0] = col
	sq["pl"] = placements
	sq["pl_n"] = count
	return sq



const DYNAMIC_WINDOW: = 13830
static var _styles = null




func _house_window(row: Array, floor_index: int, dx: int, dy: int) -> int:
	if _styles == null:
		_styles = JSON.parse_string(Bundle.text("res://assets/construction/styles.json"))
		if not _styles is Array:
			_styles = []
	var style: = int(house_rooms.get("style", 0))
	if style >= (_styles as Array).size() or not (_styles[style] as Dictionary).has("window"):
		return DYNAMIC_WINDOW
	var s: Dictionary = _styles[style]
	var across: = Vector2i(int(row[2]) + (-1 if dx == 0 else 1 if dx == 7 else 0), int(row[3]) + (-1 if dy == 0 else 1 if dy == 7 else 0))
	if _roof_info == null:
		_roof_info = JSON.parse_string(Bundle.text("res://assets/construction/roofs.json"))
		if _roof_info == null:
			_roof_info = {}
	var outdoors: Array = _roof_info.get("outdoors", [])
	for other in house_rooms.get("rooms", []):
		if other is Array and other.size() >= 5 and (int(other[6]) if other.size() > 6 else 0) == floor_index and int(other[2]) == across.x and int(other[3]) == across.y:
			return int(s["wall"]) if not float(other[1]) in outdoors else int(s["window"])
	return int(s["window"])


static var _roof_info = null






func _house_roofs(offset: Vector2i, placements: PackedByteArray) -> int:
	if _roof_info == null:
		_roof_info = JSON.parse_string(Bundle.text("res://assets/construction/roofs.json"))
		if _roof_info == null:
			_roof_info = {}
	var outdoors: Array = _roof_info.get("outdoors", [])
	var indoor: = {}
	for row in house_rooms.get("rooms", []):
		if row is Array and row.size() >= 5 and (int(row[6]) if row.size() > 6 else 0) == 0 and not float(row[1]) in outdoors:
			indoor[Vector2i(int(row[2]), int(row[3]))] = int(row[4]) & 3
	var style: = int(house_rooms.get("style", 0))
	var count: = 0

	var dirs: = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]
	for at in indoor:
		var near: = 0
		for i in 4:
			if indoor.has(at + dirs[i]):
				near |= 1 << i
		var shape: = "straight"
		var turn: = int(indoor[at]) & 1
		var links: = 0
		for i in 4:
			links += (near >> i) & 1
		if links == 4:
			shape = "four"
			turn = 0
		elif links == 3 or (links == 2 and near != 5 and near != 10):
			shape = "three"
			for t in 4:
				var covers: = 0
				for i in [0, 1, 2]:
					covers |= 1 << ((i + t) % 4)
				if covers & near == near:
					turn = t
					break
		elif near != 0:
			turn = 0 if near & 5 else 1
		var roof: = _house_template("roof_%s_%d_s%d" % [shape, turn, style])
		if roof.is_empty():
			continue
		var origin: = Vector2i(16 + at.x * 8, 16 + at.y * 8) - offset
		if origin.x < 0 or origin.x >= 64 or origin.y < 0 or origin.y >= 64:
			continue
		var pl: PackedByteArray = roof["pl"]
		var p: = 0
		for _i in int(roof["pl_n"]):
			var size: = 8 + (3 if pl[p + 7] in [KIND_DOOR, KIND_RES] else 0)
			var entry: = pl.slice(p, p + size)
			entry[2] = int(entry[2]) + origin.x - 24
			entry[3] = int(entry[3]) + origin.y - 24
			placements.append_array(entry)
			count += 1
			p += size
	return count




func water_distance(ax: int, ay: int, plane: int, reach: int) -> float:
	var best: = float(reach * reach)
	for sx in range((ax - reach) >> 6, ((ax + reach) >> 6) + 1):
		for sy in range((ay - reach) >> 6, ((ay + reach) >> 6) + 1):
			_mutex.lock()
			var sq = _tiles.get(Vector2i(sx, sy))
			_mutex.unlock()
			if sq == null or sq.is_empty():
				continue
			var tex: PackedInt32Array = sq["tex"][plane]
			for tx in range(maxi(ax - reach, sx << 6), mini(ax + reach, (sx << 6) + 63) + 1):
				var dx: = tx - ax
				for ty in range(maxi(ay - reach, sy << 6), mini(ay + reach, (sy << 6) + 63) + 1):
					var dy: = ty - ay
					var dd: = float(dx * dx + dy * dy)
					if dd < best and WorldFx.is_water_id(tex[(tx & 63) * 64 + (ty & 63)]):
						best = dd
	return sqrt(best)




const SWAMP_WATER_TEX: = 25




const ZULANDRA_SWAMP: = 84
const ZULANDRA_SQUARES: = [Vector2i(34, 47), Vector2i(35, 47), Vector2i(34, 48), Vector2i(35, 48)]


func _over_at(ov: int, key: Vector2i) -> Array:
	if ov == ZULANDRA_SWAMP and key in ZULANDRA_SQUARES:
		return [0, SWAMP_WATER_TEX]
	return _over[ov]


func nearest_water(px: float, py: float, plane: int, reach: float) -> Vector2i:
	var best: = Vector2i(-1, -1)
	var best_d: = reach
	var r: = ceili(reach)
	var ax: = floori(px)
	var ay: = floori(py)
	for tx in range(ax - r, ax + r + 1):
		for ty in range(ay - r, ay + r + 1):
			var d: = Vector2(px, py).distance_to(Vector2(tx + 0.5, ty + 0.5))
			if d > best_d:
				continue
			_mutex.lock()
			var sq = _tiles.get(Vector2i(tx >> 6, ty >> 6))
			_mutex.unlock()
			if sq == null or sq.is_empty():
				continue
			var tid: int = (sq["tex"][plane] as PackedInt32Array)[(tx & 63) * 64 + (ty & 63)]
			if WorldFx.is_water_id(tid) or tid == SWAMP_WATER_TEX:
				best_d = d
				best = Vector2i(tx, ty)
	return best



func height(ax: int, ay: int, plane: int) -> float:
	var sq = _square(Vector2i(ax >> 6, ay >> 6))
	if sq == null or sq.is_empty():
		return 0.0
	return (sq["h"][plane] as PackedFloat32Array)[(ax & 63) * 64 + (ay & 63)]



func bilinear(x: float, y: float, plane: int) -> float:
	var x0: = floori(x)
	var y0: = floori(y)
	var fx: = x - x0
	var fy: = y - y0
	return (height(x0, y0, plane) * (1 - fx) + height(x0 + 1, y0, plane) * fx) * (1 - fy) + \
	(height(x0, y0 + 1, plane) * (1 - fx) + height(x0 + 1, y0 + 1, plane) * fx) * fy



func _heights_around(key: Vector2i) -> Dictionary:
	var out: = {}
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var k: = key + Vector2i(dx, dy)
			var sq = _square(k)
			out[k] = sq["h"] if sq != null and not sq.is_empty() else [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), 
				PackedFloat32Array()]
	return out



func _hh(hs: Dictionary, ax: int, ay: int, plane: int) -> float:
	var a = hs.get(Vector2i(ax >> 6, ay >> 6))
	if a == null:
		return height(ax, ay, plane)
	var h: PackedFloat32Array = a[plane]
	return h[(ax & 63) * 64 + (ay & 63)] if not h.is_empty() else 0.0



const TO_MODEL: = Transform3D(Basis(Vector3(128, 0, 0), Vector3(0, -128, 0), Vector3(0, 0, -128)), Vector3.ZERO)



static func model_part(p: Array) -> Transform3D:
	return Transform3D(Basis(Vector3(p[0], p[1], p[2]), Vector3(p[3], p[4], p[5]), Vector3(p[6], p[7], p[8])), Vector3(p[9], p[10], p[11]))




func animate_spawned(root: Node3D, loc: int, shape: int) -> bool:
	var row = _loc_anims.get((loc << 8) | shape)
	if row == null or not root.has_meta("place"):
		return false


	var lean: = Transform3D.IDENTITY
	if row.size() > 3 and row[3]:
		var sl: Vector2 = root.get_meta("slope", Vector2.ZERO)
		var o: Vector3 = (root.get_meta("place") as Transform3D).origin
		lean = Transform3D(Basis(Vector3(1, sl.x, 0), Vector3(0, 1, 0), Vector3(0, sl.y, 1)), Vector3(0, - sl.x * o.x - sl.y * o.z, 0))
	var path: = preload("res://asset_path.gd").of("res://assets/gfx/%d.json" % int(row[0]))
	var place: Transform3D = root.get_meta("place")
	var parts: Array = row[2] if row.size() > 2 and row[2] is Array else [null]
	var still: = root.find_children("*", "MeshInstance3D", true, false)
	var made: = 0
	var once_for: = 0.0
	for part in parts:
		var c: = preload("res://character.gd").new()
		if not c.load_from(path):
			c.free()
			continue
		var p: Transform3D = model_part(part) if part != null else Transform3D(Basis.from_scale(Vector3(1, 1, -1 if row[1] else 1)), Vector3.ZERO)
		c.transform = lean * place * p * TO_MODEL
		c.set_meta("idle", "loop")


		var step: int = _loc_steps.get(int(c.anims.get("loop", {}).get("seq", -1)), 0)
		if step > 0:
			c.play_loop("loop", step)
		elif step < 0:
			c.play_hold("loop")
			once_for = maxf(once_for, _clip_seconds(c))
		else:
			c.play("loop")
		c.name = "LocAnimation" if made == 0 else "LocAnimationPart%d" % made
		root.add_child(c)
		c.stepped = true
		c._process(0.0)


		for source in c._pose_mats.keys():
			c._pose_mats[source] = SeaScenery._scenery_material(c._pose_mats[source])
			if Inst.gives_light(loc):
				(c._pose_mats[source] as Material).render_priority = SeaScenery.FLAME_PRIORITY
		for surface in c.mi.mesh.get_surface_count():
			c.mi.set_surface_override_material(surface, c._pose_mats[c.mi.mesh.surface_get_material(surface)])
		made += 1
	if made == 0:
		return false
	for mi in still:
		(mi as MeshInstance3D).visible = false
	if once_for > 0.0:
		_end_once(root, still, once_for)
	return true



static func _clip_seconds(c: Node3D) -> float:
	var total: = 0.0
	for dl in c.anims["loop"]["delays"]:
		total += dl * c.TICK_SECONDS
	return total




func _end_once(root: Node3D, still: Array, seconds: float) -> void :
	await (Engine.get_main_loop() as SceneTree).create_timer(seconds).timeout
	if not is_instance_valid(root):
		return
	for n in root.get_children():
		if String(n.name).begins_with("LocAnimation"):
			n.queue_free()
	for mi in still:
		if is_instance_valid(mi):
			(mi as MeshInstance3D).visible = true




func _slope(hs: Dictionary, def: PackedFloat32Array, angle: int, lx: int, ly: int, plane: int, base: Vector2i) -> Vector2:
	var w: = maxf(def[1] if (angle & 1) == 1 else def[0], 1.0)
	var l: = maxf(def[0] if (angle & 1) == 1 else def[1], 1.0)
	var x0: = base.x + lx
	var y0: = base.y + ly
	var h00: = _bil(hs, x0, y0, plane)
	var h10: = _bil(hs, x0 + w, y0, plane)
	var h01: = _bil(hs, x0, y0 + l, plane)
	var h11: = _bil(hs, x0 + w, y0 + l, plane)
	return Vector2(((h10 + h11) - (h00 + h01)) / (2.0 * w), - ((h01 + h11) - (h00 + h10)) / (2.0 * l))



func _flat_under(hs: Dictionary, def: PackedFloat32Array, angle: int, lx: int, ly: int, plane: int, base: Vector2i) -> bool:
	var w: = def[1] if (angle & 1) == 1 else def[0]
	var l: = def[0] if (angle & 1) == 1 else def[1]
	var lo: = INF
	var hi: = - INF
	for cx in [0.0, w * 0.5, w]:
		for cz in [0.0, l * 0.5, l]:
			var h: = _bil(hs, base.x + lx + cx, base.y + ly + cz, plane)
			lo = minf(lo, h)
			hi = maxf(hi, h)
	return hi - lo < 1.0 / 32.0


func _bil(hs: Dictionary, x: float, y: float, plane: int) -> float:
	var x0: = floori(x)
	var y0: = floori(y)
	var fx: = x - x0
	var fy: = y - y0
	return (_hh(hs, x0, y0, plane) * (1 - fx) + _hh(hs, x0 + 1, y0, plane) * fx) * (1 - fy) + \
	(_hh(hs, x0, y0 + 1, plane) * (1 - fx) + _hh(hs, x0 + 1, y0 + 1, plane) * fx) * fy


func _time(phase: String, t0: int) -> void :
	if timing != null:
		timing[phase] = int(timing.get(phase, 0)) + Time.get_ticks_usec() - t0



func _window(key: Vector2i, plane: int) -> Dictionary:
	var h: = PackedFloat32Array()
	h.resize(WSIZE * WSIZE)
	var col: = PackedColorArray()
	col.resize(WSIZE * WSIZE)
	var kind: = PackedByteArray()
	kind.resize(WSIZE * WSIZE)
	var ucol: = PackedColorArray()
	ucol.resize(WSIZE * WSIZE)
	var near: = {}
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			near[key + Vector2i(dx, dy)] = _square(key + Vector2i(dx, dy))
	for wx in WSIZE:
		var ax: = key.x * 64 + wx - WIN
		for wy in WSIZE:
			var ay: = key.y * 64 + wy - WIN
			var sq = near[Vector2i(ax >> 6, ay >> 6)]
			var i: = wx * WSIZE + wy
			if sq == null or sq.is_empty():
				continue
			var j: = (ax & 63) * 64 + (ay & 63)
			h[i] = (sq["h"][plane] as PackedFloat32Array)[j]
			kind[i] = (sq.get("draw_kind", sq["kind"])[plane] as PackedByteArray)[j]
			col[i] = (sq["col"][plane] as PackedColorArray)[j]
			var un: int = (sq.get("draw_under", sq["under"])[plane] as PackedInt32Array)[j]
			ucol[i] = _under[un] if un >= 0 else Color(0, 0, 0, 0)
	return {"h": h, "col": col, "kind": kind, "ucol": ucol}




static func _rotate_point(p: int, rot: int) -> int:
	rot = rot & 3
	if p <= 8:
		return ((p - 2 * rot - 1) & 7) + 1
	if p <= 12:
		return ((p - 9 - rot) & 3) + 9
	return ((p - 13 - rot) & 3) + 13


class Acc:
	var pos: = PackedVector3Array()
	var nrm: = PackedVector3Array()
	var col: = PackedColorArray()
	var uv: = PackedVector2Array()
	var uv2: = PackedVector2Array()
	var idx: = PackedInt32Array()
	var ids: = PackedFloat32Array()
	var tree: = PackedFloat32Array()



const DECK_GROUND_GAP: = 0.25
const DECK_FLOAT_GAP: = 3.0


func _roof_infill_tiles(sq: Dictionary) -> Dictionary:
	if sq.has("roof_infill"):
		return sq["roof_infill"]
	var tiles: = {}
	var pieces: = {}
	var pl: PackedByteArray = sq["pl"]
	var p: = 0
	for _i in int(sq["pl_n"]):
		if pl[p + 5] >= 12 and pl[p + 5] <= 17:
			tiles[Vector3i(pl[p + 2], pl[p + 3], pl[p + 4] & 3)] = true
			_add_piece(pieces, Vector3i(pl[p + 2], pl[p + 3], pl[p + 4] & 3), p)
		elif Inst.is_roof_piece(pl.decode_u16(p), pl[p + 5]):

			var def = _defs.get(pl.decode_u16(p))
			var w: = 1
			var l: = 1
			if def != null:
				w = maxi(int(def[1] if (pl[p + 6] & 1) == 1 else def[0]), 1)
				l = maxi(int(def[0] if (pl[p + 6] & 1) == 1 else def[1]), 1)
			for dx in w:
				for dy in l:
					var k: = Vector3i(pl[p + 2] + dx, pl[p + 3] + dy, pl[p + 4] & 3)
					if not tiles.has(k):
						tiles[k] = 2
					_add_piece(pieces, k, p)
		var kind: = pl[p + 7]
		p += 8 + (3 if kind == KIND_DOOR or kind == KIND_RES else 0)
	sq["roof_pieces"] = pieces
	sq["roof_infill"] = tiles
	return tiles


static func _add_piece(pieces: Dictionary, k: Vector3i, p: int) -> void :
	if not pieces.has(k):
		pieces[k] = []
	(pieces[k] as Array).append(p)


func _has_roof_slope(tile: Vector2i, plane: int) -> bool:
	var key: = Vector2i(tile.x >> 6, tile.y >> 6)
	var sq = _square(key)
	return sq != null and not sq.is_empty() and _roof_infill_tiles(sq).has(Vector3i(tile.x & 63, tile.y & 63, plane))



func _roof_piece_points(ctx: Dictionary, tile: Vector2i, plane: int) -> PackedVector3Array:
	var ck: = Vector3i(tile.x, tile.y, plane)
	if not ctx.has("roof_pts"):
		ctx["roof_pts"] = {}
	var hit = ctx["roof_pts"].get(ck)
	if hit != null:
		return hit
	var pts: = PackedVector3Array()
	var key: = Vector2i(tile.x >> 6, tile.y >> 6)
	var sq = _square(key)
	if sq != null and not sq.is_empty():
		_roof_infill_tiles(sq)
		var pl: PackedByteArray = sq["pl"]
		var base: = key * 64
		for p in sq["roof_pieces"].get(Vector3i(tile.x & 63, tile.y & 63, plane), []):
			var loc: = pl.decode_u16(p)
			var def = _defs.get(loc)
			if def == null:
				continue
			var ek: = Vector2i(loc, pl[p + 5])
			var cats = ctx["ents"].get(ek)
			if cats == null:
				cats = Inst.entry(lib, loc, pl[p + 5])
				ctx["ents"][ek] = cats
			var xf: Transform3D = _xf(ctx["hs"], def, pl[p + 6], pl[p + 2], pl[p + 3], plane, base)[0]
			xf.origin += Vector3(base.x, 0, - base.y)
			for cat in cats:
				pts.append_array(xf * (cat["pos"] as PackedVector3Array))
	ctx["roof_pts"][ck] = pts
	return pts




func _roof_reach(ctx: Dictionary, tile: Vector2i, plane: int, tri: PackedVector3Array, normal: Vector3) -> bool:
	var along: = Vector3( - normal.z, 0, normal.x)
	var heights: = {}
	for v in _roof_piece_points(ctx, tile, plane):
		if absf((v - tri[0]).dot(normal)) < 0.02:
			var s: = roundi((v - tri[0]).dot(along) * 64.0)
			heights[s] = maxf(heights.get(s, - INF), v.y)
	if heights.is_empty():
		return false
	var at: = heights.keys()
	at.sort()
	for v in tri:
		var s: = (v - tri[0]).dot(along) * 64.0
		var h: = - INF
		for j in at.size():
			if absf(at[j] - s) < 0.5:
				h = maxf(h, heights[at[j]])
			elif j > 0 and at[j - 1] < s and at[j] > s:
				h = maxf(h, lerpf(heights[at[j - 1]], heights[at[j]], (s - at[j - 1]) / float(at[j] - at[j - 1])))
		if v.y > h + 0.02:
			return false
	return true




func _roof_closure_colors(ctx: Dictionary, pos: PackedVector3Array, colors: PackedColorArray, base: Vector2i, plane: int) -> PackedColorArray:
	colors = colors.duplicate()
	for i in range(0, pos.size(), 3):
		if not is_equal_approx(colors[i].a, Inst.ROOF_INFILL_MARK):
			continue
		var normal: = (pos[i + 1] - pos[i]).cross(pos[i + 2] - pos[i]).normalized()
		var center: = (pos[i] + pos[i + 1] + pos[i + 2]) / 3.0
		var a: = Vector2i(floori(base.x + center.x + normal.x * 0.02), floori(base.y - center.z - normal.z * 0.02))
		var b: = Vector2i(floori(base.x + center.x - normal.x * 0.02), floori(base.y - center.z + normal.z * 0.02))
		if a == b or not _has_roof_slope(a, plane) or not _has_roof_slope(b, plane):
			continue
		var tri: = PackedVector3Array()
		for k in 3:
			tri.append(pos[i + k] + Vector3(base.x, 0, - base.y))
		if not _roof_reach(ctx, a, plane, tri, normal) or not _roof_reach(ctx, b, plane, tri, normal):
			continue
		for k in 3:
			var tint: = colors[i + k]
			tint.a = Inst.ROOF_INTERNAL_MARK
			colors[i + k] = tint
	return colors


func _stair_caps(categories: Array, loc: int, floor_height: float) -> Array:
	return StairOpening.placed(categories, floor_height) if StairOpening.stair_ids.has(loc) else categories



func _terrain(key: Vector2i, plane: int, only_deck: bool, main: Acc, tex: Dictionary) -> void :
	var sq = _square(key)
	if sq == null or sq.is_empty():
		return
	var win: = _window(key, plane)
	var wh: PackedFloat32Array = win["h"]
	var wcol: PackedColorArray = win["col"]
	var wkind: PackedByteArray = win["kind"]
	var wucol: PackedColorArray = win["ucol"]
	var flags1: PackedByteArray = sq["flags"][1]
	var tshape: PackedByteArray = sq["shape"][plane]
	var trot: PackedByteArray = sq["rot"][plane]
	var ttex: PackedInt32Array = sq["tex"][plane]
	var kind0: PackedByteArray = sq.get("draw_kind", sq["kind"])[0]
	var tunder: PackedInt32Array = sq.get("draw_under", sq["under"])[plane]
	var h0: PackedFloat32Array = sq["h"][0]
	var h1: PackedFloat32Array = sq["h"][1]
	var infill: = _roof_infill_tiles(sq)

	var cn: = PackedVector3Array()
	cn.resize(65 * 65)
	var cc: = PackedColorArray()
	cc.resize(65 * 65)
	var ch: = PackedFloat32Array()
	ch.resize(65 * 65)
	for x in 65:
		for y in 65:
			var wi: = (x + WIN) * WSIZE + (y + WIN)
			ch[x * 65 + y] = wh[wi]
			var hl: = wh[wi - WSIZE]
			var hr: = wh[wi + WSIZE]
			var hd: = wh[wi - 1]
			var hu: = wh[wi + 1]
			cn[x * 65 + y] = Vector3( - (hr - hl) / 2.0, 1.0, (hu - hd) / 2.0).normalized()
			var acc: = Color(0, 0, 0)
			var n: = 0
			for dx in range(-2, 2):
				for dy in range(-2, 2):
					var bi: = wi + dx * WSIZE + dy
					if wucol[bi].a > 0.0:
						acc += wucol[bi]
						n += 1
			cc[x * 65 + y] = Color(acc.r / n, acc.g / n, acc.b / n) if n else Color(0.3, 0.3, 0.3)
	for lx in 64:
		for ly in 64:
			var ti: = lx * 64 + ly
			var deck: = (flags1[ti] & 2) != 0
			if only_deck and not deck:
				continue
			if plane == 1 and not only_deck and deck:
				continue
			var wi: = (lx + WIN) * WSIZE + (ly + WIN)
			var k: = wkind[wi]
			if k == 0:
				continue
			var is_overlay: = k == 2
			var hole: = k == 3 or k == 4


			var open: = plane > 0 or k == 4 or (plane == 0 and deck)









			var bare: = only_deck and (kind0[ti] == 0 or float(h1[ti]) - float(h0[ti]) > (DECK_FLOAT_GAP if is_overlay else DECK_GROUND_GAP))
			if only_deck and not is_overlay and not bare:
				continue
			var color: = HOLE_COLOR if hole else wcol[wi]
			var tile_alpha: = Inst.ROOF_INFILL_MARK if infill.get(Vector3i(lx, ly, plane), 0) is bool else 1.0
			var tid: = ttex[ti]
			var c0: = lx * 65 + ly
			var corners: = [c0, c0 + 65, c0 + 66, c0 + 1]
			var shape: = tshape[ti] if is_overlay or hole else 0
			if hole and open and shape == 0:
				continue
			if (is_overlay or hole) and shape >= 1:
				var pts: Array = []
				for pp in SHAPE_POINTS[shape + 1]:
					pts.append(_rotate_point(pp, trot[ti]))
				var tris: Array = SHAPE_TRIS[shape + 1]
				for t in range(0, tris.size(), 4):
					var typ: int = tris[t]
					if only_deck and typ != 1 and not bare:
						continue
					if hole and open and typ == 1:
						continue



					if typ != 1 and plane > 0 and not only_deck and tunder[ti] < 0:
						continue
					var dst: Acc = main
					var textured: = typ == 1 and tid != -1
					if textured:
						if not tex.has(tid):
							tex[tid] = Acc.new()
						dst = tex[tid]
					var base_i: = dst.pos.size()
					for q in [tris[t + 1], tris[t + 3], tris[t + 2]]:
						var f: Vector2 = POINT_XY[pts[q]]
						var w0: = (1 - f.x) * (1 - f.y)
						var w1: = f.x * (1 - f.y)
						var w2: = f.x * f.y
						var w3: = (1 - f.x) * f.y
						var hh: = ch[corners[0]] * w0 + ch[corners[1]] * w1 + ch[corners[2]] * w2 + ch[corners[3]] * w3
						var nn: = (cn[corners[0]] * w0 + cn[corners[1]] * w1 + cn[corners[2]] * w2 + cn[corners[3]] * w3)
						nn = nn.normalized() if nn.length() > 0.0 else Vector3.UP
						dst.pos.append(Vector3(lx + f.x, hh, - (ly + f.y)))
						dst.nrm.append(nn)
						if textured:
							dst.col.append(Color(1, 1, 1, tile_alpha))
							dst.uv.append(Vector2(f.x, 1.0 - f.y))
						elif typ == 1:
							dst.col.append(color)
						else:
							dst.col.append(cc[corners[0]] * w0 + cc[corners[1]] * w1 + cc[corners[2]] * w2 + cc[corners[3]] * w3)
						var tint: = dst.col[dst.col.size() - 1]
						tint.a = tile_alpha
						dst.col[dst.col.size() - 1] = tint
					dst.idx.append_array([base_i, base_i + 1, base_i + 2])
				continue
			var cxy: = [Vector2i(lx, ly), Vector2i(lx + 1, ly), Vector2i(lx + 1, ly + 1), Vector2i(lx, ly + 1)]
			if tid != -1:
				if not tex.has(tid):
					tex[tid] = Acc.new()
				var tm: Acc = tex[tid]
				var b: = tm.pos.size()
				var uvs: = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
				for c in 4:
					tm.pos.append(Vector3(cxy[c].x, ch[corners[c]], - cxy[c].y))
					tm.nrm.append(cn[corners[c]])
					tm.col.append(Color(1, 1, 1, tile_alpha))
					tm.uv.append(uvs[c])
				tm.idx.append_array([b, b + 2, b + 1, b, b + 3, b + 2])
				continue
			var vi: = main.pos.size()
			for c in 4:
				main.pos.append(Vector3(cxy[c].x, ch[corners[c]], - cxy[c].y))
				main.nrm.append(cn[corners[c]])
				var tint: Color = color if is_overlay or hole else cc[corners[c]]
				tint.a = tile_alpha
				main.col.append(tint)
			main.idx.append_array([vi, vi + 2, vi + 1, vi, vi + 3, vi + 2])


static func _mesh_instance(a: Acc, mesh_name: String) -> MeshInstance3D:
	var arrays: = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = a.pos
	arrays[Mesh.ARRAY_NORMAL] = a.nrm
	arrays[Mesh.ARRAY_COLOR] = a.col
	if not a.uv.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = a.uv
	if not a.uv2.is_empty():
		arrays[Mesh.ARRAY_TEX_UV2] = a.uv2
	if not a.idx.is_empty():
		arrays[Mesh.ARRAY_INDEX] = a.idx
	var flags: = Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
	if not a.ids.is_empty():
		arrays[Mesh.ARRAY_CUSTOM0] = a.ids
		flags |= Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	if not a.tree.is_empty():
		arrays[Mesh.ARRAY_CUSTOM1] = a.tree
		flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT

	var saved: = 0
	if index_before_upload and a.idx.is_empty() and a.pos.size() >= 768:
		var tool: = SurfaceTool.new()
		tool.create_from_arrays(arrays, Mesh.PRIMITIVE_TRIANGLES)
		tool.index()
		arrays = tool.commit_to_arrays()
		saved = a.pos.size() - (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var mesh: = ArrayMesh.new()
	mesh.set_meta("raw_index_vertices_saved", saved)

	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	var mi: = MeshInstance3D.new()
	mi.mesh = mesh
	mi.name = mesh_name
	return mi






func _ground_mask(loc: int, shape: int) -> bool:
	var key: = Vector2i(loc, shape)
	if _ground_masks.has(key):
		return _ground_masks[key]
	var cats: = Inst.entry(lib, loc, shape)
	var mask: = not cats.is_empty()
	for cat in cats:
		if int(cat["key"]) != MAIN:
			mask = false
		for v: Vector3 in cat["pos"]:
			if absf(v.y) > 0.001:
				mask = false
		for c: Color in cat["col"]:
			if maxf(c.r, maxf(c.g, c.b)) > 0.01 or c.a < 0.99:
				mask = false
	_ground_masks[key] = mask
	return mask



func _ground_above(sq: Dictionary, lx: int, ly: int, level: int) -> bool:
	for up in range(level + 1, 4):
		if (sq["kind"][up] as PackedByteArray)[lx * 64 + ly] in [1, 2]:
			return true
	return false


func _xf(hs: Dictionary, def: PackedFloat32Array, angle: int, lx: int, ly: int, plane: int, base: Vector2i) -> Array:
	var w: = def[1] if (angle & 1) == 1 else def[0]
	var l: = def[0] if (angle & 1) == 1 else def[1]
	var cx: = lx * 128 + w * 64
	var cz: = ly * 128 + l * 64
	var base_h: = _bil(hs, base.x + cx / 128.0, base.y + cz / 128.0, plane)
	var o: = _pt(def, angle, cx, cz, base_h, Vector3.ZERO)
	var bx: = _pt(def, angle, cx, cz, base_h, Vector3(1, 0, 0)) - o
	var by: = _pt(def, angle, cx, cz, base_h, Vector3(0, 1, 0)) - o
	var bz: = _pt(def, angle, cx, cz, base_h, Vector3(0, 0, 1)) - o
	var basis: = Basis(bx, by, bz)
	var lb: = bx.length()
	var uniform: = absf(by.length() - lb) < 1e-06 * lb and absf(bz.length() - lb) < 1e-06 * lb and basis.determinant() > 0
	return [Transform3D(basis, o), base_h, uniform]


static func _pt(def: PackedFloat32Array, angle: int, cx: float, cz: float, base_h: float, v: Vector3) -> Vector3:
	var x: = v.x * def[2] / 128.0
	var y: = v.y * def[3] / 128.0
	var z: = v.z * def[4] / 128.0
	for _i in angle:
		var t: = x
		x = z
		z = - t
	x += def[5]
	z += def[7]
	y += def[6]
	return Vector3((cx + x) / 128.0, base_h - y / 128.0, - ((cz + z) / 128.0))



func _place(ctx: Dictionary, loc: int, lshape: int, angle: int, lx: int, ly: int, plane: int, base: Vector2i, 
		def: PackedFloat32Array, t: Array = []) -> Array:
	var ek: = Vector2i(loc, lshape)
	var ents: Dictionary = ctx["ents"]
	var cats = ents.get(ek)
	if cats == null:
		var te: = Time.get_ticks_usec()
		cats = Inst.entry(lib, loc, lshape)
		ents[ek] = cats
		_time("entries", te)
	if (cats as Array).is_empty():
		return []
	var hs: Dictionary = ctx["hs"]
	if t.is_empty():
		t = _xf(hs, def, angle, lx, ly, plane, base)
	var xf: Transform3D = t[0]
	var base_h: float = t[1]
	var nxf: = Transform3D(xf.basis.orthonormalized() if t[2] else xf.basis.inverse().transposed(), Vector3.ZERO)


	var grid: = PackedFloat32Array()
	var g0: = Vector2i.ZERO
	var gn: = Vector2i.ZERO
	var dyv: = PackedFloat32Array()
	var done: = PackedByteArray()
	if def[8] > 0.0:
		var info: = _entry_info(ek, cats)
		var bb: AABB = xf * (info[0] as AABB)
		g0 = Vector2i(floori(base.x + bb.position.x), floori(base.y - bb.end.z))
		gn = Vector2i(floori(base.x + bb.end.x) + 2 - g0.x, floori(base.y - bb.position.z) + 2 - g0.y)
		grid.resize(gn.x * gn.y)
		var lo: = INF
		var hi: = - INF
		for i in gn.x:
			for j in gn.y:
				var h: = _hh(hs, g0.x + i, g0.y + j, plane)
				grid[i * gn.y + j] = h
				lo = minf(lo, h)
				hi = maxf(hi, h)
		if hi - lo > 1e-06:
			dyv.resize(int(info[1]) + 1)
			done.resize(int(info[1]) + 1)
		else:
			grid = PackedFloat32Array()
	var out: Array = []
	for cat in cats:
		var pos: PackedVector3Array = xf * (cat["pos"] as PackedVector3Array)
		var nrm: PackedVector3Array = nxf * (cat["nrm"] as PackedVector3Array)
		if not t[2]:
			for j in nrm.size():
				nrm[j] = nrm[j].normalized()
		if not grid.is_empty():
			var vi: PackedInt32Array = cat["vi"]
			for j in pos.size():
				var vk: = vi[j]
				var pv: = pos[j]
				if done[vk] == 0:
					var fx: = clampf(base.x + pv.x - g0.x, 0.0, gn.x - 1.0)
					var fy: = clampf(base.y - pv.z - g0.y, 0.0, gn.y - 1.0)
					var ix: = mini(int(fx), gn.x - 2)
					var iy: = mini(int(fy), gn.y - 2)
					fx -= ix
					fy -= iy
					var a: = ix * gn.y + iy
					dyv[vk] = (grid[a] * (1 - fx) + grid[a + gn.y] * fx) * (1 - fy) + (grid[a + 1] * (1 - fx) + grid[a + gn.y + 1] * fx) * fy - base_h
					done[vk] = 1
				pv.y += dyv[vk]
				pos[j] = pv
		var colors: PackedColorArray = cat["col"]
		if Inst.is_roof_piece(loc, lshape):
			colors = _roof_closure_colors(ctx, pos, colors, base, plane)
		out.append([int(cat["key"]), pos, nrm, colors, cat["uv"]])
	return _stair_caps(out, loc, base_h)


var _info: = {}


func _entry_info(ek: Vector2i, cats: Array) -> Array:
	_mutex.lock()
	var hit = _info.get(ek)
	_mutex.unlock()
	if hit != null:
		return hit
	var lo: = Vector3(INF, INF, INF)
	var hi: = - lo
	var top: = 0
	for cat in cats:
		for v in (cat["pos"] as PackedVector3Array):
			lo = lo.min(v)
			hi = hi.max(v)
		for k in (cat["vi"] as PackedInt32Array):
			top = maxi(top, k)
	var info: = [AABB(lo, hi - lo), top]
	_mutex.lock()
	_info[ek] = info
	_mutex.unlock()
	return info



func build_square(key: Vector2i) -> Dictionary:
	Inst.pack_revision(lib)
	var sq = _square(key)
	if sq == null or sq.is_empty():
		return {}
	var base: = key * 64
	var roots: = {}
	var t0: = Time.get_ticks_usec()
	var ctx: = {"hs": _heights_around(key), "ents": {}, "lights": {}}
	_time("prefetch", t0)
	t0 = Time.get_ticks_usec()

	for lv in 4:
		var main: = Acc.new()
		var tex: = {}
		_terrain(key, lv, false, main, tex)
		if lv == 0:
			_terrain(key, 1, true, main, tex)
		var root: = Node3D.new()
		if not main.pos.is_empty():
			var tmi: = _mesh_instance(main, "terrain_%d_%d" % [key.x, key.y])
			if lv == 0:
				tmi.set_meta("fx_block", WorldFx.region_block(tmi.mesh))
			root.add_child(tmi)
		for tid in tex:
			var wd: = {}
			if WorldFx.is_water_id(tid) and not (tex[tid] as Acc).idx.is_empty():
				wd = WorldFx.water_bed_data((tex[tid] as Acc).pos, (tex[tid] as Acc).idx)
				(tex[tid] as Acc).uv2 = wd["uv2"]
			var tmi: = _mesh_instance(tex[tid], "terrtex_%d_%d_%d" % [tid, key.x, key.y])
			if not wd.is_empty():
				tmi.set_meta("water_bed", WorldFx.bed_mesh_of(wd, (tex[tid] as Acc).idx))
			root.add_child(tmi)
		roots[lv] = root
	_time("terrain", t0)
	t0 = Time.get_ticks_usec()

	var pl: PackedByteArray = sq["pl"]


	var torch_stands: = {}
	var scan: = 0
	for _i in int(sq["pl_n"]):
		if pl.decode_u16(scan) in Inst.TORCH_STANDS:
			torch_stands[Vector3i(pl[scan + 2], pl[scan + 3], pl[scan + 4] & 3)] = (pl[scan + 4] >> 2) & 3
		var placement_kind: = pl[scan + 7]
		scan += 8
		if placement_kind == KIND_DOOR or placement_kind == KIND_RES:
			scan += 3
	var acc: = {}
	var parts: = {}
	var map_batch: = {}
	var lights: = {}
	var sea_batches: = {}
	var sea_links: = {}
	var sea_flames: = {}
	var sea_slopes: = {}
	var p: = 0
	for _i in int(sq["pl_n"]):
		var loc: = pl.decode_u16(p)
		var lx: = pl[p + 2]
		var ly: = pl[p + 3]
		var level: = pl[p + 4] & 3
		var visual: = (pl[p + 4] >> 2) & 3




		if (sq["flags"][level] as PackedByteArray)[lx * 64 + ly] & 8 and not (level >= 2 and chambers_scene != null and chambers_scene.owns(key)):
			visual = 0


		if loc in [1327, 1328, 1329, 14405, 14942]:
			visual = 0
		var shape: = pl[p + 5]
		var angle: = pl[p + 6]
		var kind: = pl[p + 7]

		if HYDRA_VENTS.has(loc) or SERVER_HIDDEN.has(loc):
			kind = KIND_CROP
		p += 8
		var def = _defs.get(loc)
		if loc == SUPERBLACK_CAP and kind == KIND_PLAIN and _ground_above(sq, lx, ly, level):
			continue
		if Inst.PARTICLE_FIRES and loc in Inst.FLAME_ONLY and (torch_stands.has(Vector3i(lx, ly, level)) or torch_stands.has(Vector3i(lx, ly, level - 1))):
			continue
		if loc in Inst.FLAME_ONLY and torch_stands.has(Vector3i(lx, ly, level - 1)):


			visual = int(torch_stands[Vector3i(lx, ly, level - 1)])
		if kind == KIND_DOOR:
			var odx: = pl.decode_s8(p)
			var ody: = pl.decode_s8(p + 1)
			var oang: = pl[p + 2]
			p += 3
			if def != null:


				var door_level: = level - 1 if level > 0 and (sq["flags"][1] as PackedByteArray)[lx * 64 + ly] & 2 else level
				var nm: = "%d_%d_%d" % [base.x + lx, base.y + ly, door_level]
				var shut_placed: = _place(ctx, loc, DOOR, angle, lx, ly, level, base, def)
				var open_placed: = _place(ctx, loc, DOOR, oang, lx + odx, ly + ody, level, base, def)
				var shut: = _special(roots[visual], "doorc_" + nm, shut_placed)
				var open: = _special(roots[visual], "dooro_" + nm, open_placed)

				var door_anim = _loc_anims.get((loc << 8) | shape)
				if door_anim == null and batch_map:


					_batch_add(map_batch, visual, "doorc_" + nm, shut_placed)
					_batch_add(map_batch, visual, "dooro_" + nm, open_placed)
				if door_anim != null:
					_stand_in(sea_batches, sea_links, visual, door_anim, _xf(ctx["hs"], def, angle, lx, ly, level, base)[0], shut)
					_stand_in(sea_batches, sea_links, visual, door_anim, _xf(ctx["hs"], def, oang, lx + odx, ly + ody, level, base)[0], open)
			continue
		if kind == KIND_RES:
			var dep: = pl.decode_u16(p)
			var dshape: = pl[p + 2]
			p += 3
			var ddef = _defs.get(dep)
			var tree: = str((res.get(str(loc), {}) as Dictionary).get("v", "")) == "Chop down"
			var res_anim = _loc_anims.get((loc << 8) | shape)

			var batched: = batch_map and res_anim == null

			var pkind: = ProcTrees.kind_of(loc, str((res.get(str(loc), {}) as Dictionary).get("n", ""))) if tree and batched and ProcTrees.enabled else -1
			var proc: = pkind >= 0
			var rname: = "%d_%d_%d" % [base.x + lx, base.y + ly, loc]
			if def != null:
				var alive_placed: = _place(ctx, loc, shape, angle, lx, ly, level, base, def)
				var alive: = _special(roots[visual], "resa_" + rname, alive_placed, tree)
				if batched:
					if tree:
						_batch_add_tree(map_batch, visual, "resa_" + rname, alive_placed, proc)
						if proc:
							_proc_add(map_batch, visual, "resa_" + rname, alive_placed, base.x + lx, base.y + ly, pkind)
					else:
						_batch_add(map_batch, visual, "resa_" + rname, alive_placed)
				if res_anim != null:
					_stand_in(sea_batches, sea_links, visual, res_anim, _xf(ctx["hs"], def, angle, lx, ly, level, base)[0], alive)
			if ddef != null:
				var dep_placed: = _place(ctx, dep, dshape, angle, lx, ly, level, base, ddef)
				_special(roots[visual], "resd_" + rname, dep_placed)
				if batched:
					_batch_add(map_batch, visual, "resd_" + rname, dep_placed)
			continue
		if def == null:
			continue
		if loc in [1327, 1328, 1329, 14405, 14942]:
			_special(roots[0], "locd_%d_%d_%d_%d" % [base.x + lx, base.y + ly, level, loc], _place(ctx, loc, shape, angle, lx, ly, level, base, def))
			continue
		if loc == 26783:
			continue


		if loc >= 60464 and loc <= 60479:
			continue
		if kind == KIND_PLAIN and (sq["kind"][level] as PackedByteArray)[lx * 64 + ly] in [1, 2] and _ground_mask(loc, shape):
			continue
		var effect = null
		if kind == KIND_PLAIN:
			effect = _sea_effects.get(str(loc), _loc_anims.get((loc << 8) | shape))
		if effect != null:
			var xf: Transform3D = _xf(ctx["hs"], def, angle, lx, ly, level, base)[0]
			var light_key: = Vector2i(loc, shape)
			if not ctx["lights"].has(light_key):


				if Inst.light_info(lib, loc, shape) == null and Inst.gives_light(loc):
					Inst.entry(lib, loc, shape)
				ctx["lights"][light_key] = Inst.light_info(lib, loc, shape)
			var light = ctx["lights"][light_key]
			if light != null:
				if not lights.has(visual):
					lights[visual] = []
				lights[visual].append(Inst.placed_light(light, xf))
			if not sea_batches.has(visual):
				sea_batches[visual] = {}
			if not sea_batches[visual].has(effect[0]):
				sea_batches[visual][effect[0]] = []
			if Inst.gives_light(loc):
				if not sea_flames.has(visual):
					sea_flames[visual] = {}
				sea_flames[visual][effect[0]] = true


			var first: int = (sea_batches[visual][effect[0]] as Array).size()
			if effect.size() > 2 and effect[2] is Array:
				for part in effect[2]:
					sea_batches[visual][effect[0]].append(xf * model_part(part) * TO_MODEL)
			else:
				sea_batches[visual][effect[0]].append(xf * Transform3D(Basis.from_scale(Vector3(128, -128, 128 if effect[1] else -128)), Vector3.ZERO))
			if effect.size() > 3 and effect[3]:

				var slope: = _slope(ctx["hs"], def, angle, lx, ly, level, base)
				if not sea_slopes.has(visual):
					sea_slopes[visual] = {}
				if not sea_slopes[visual].has(effect[0]):
					sea_slopes[visual][effect[0]] = {}
				for i in range(first, (sea_batches[visual][effect[0]] as Array).size()):
					sea_slopes[visual][effect[0]][i] = slope
			continue
		if kind == KIND_CROP:
			var crop_meta: = {}
			if DEN_ANIMATED.has(loc) or HYDRA_VENTS.has(loc):
				var crop_t: Array = _xf(ctx["hs"], def, angle, lx, ly, level, base)
				crop_meta = {"loc_origin": (crop_t[0] as Transform3D).origin, "loc_angle": angle}
			var crop_placed: = _place(ctx, loc, shape, angle, lx, ly, level, base, def)
			var crop_name: = "locd_%d_%d_%d_%d" % [base.x + lx, base.y + ly, level, loc]
			var crop: = _special(roots[visual], crop_name, crop_placed, false, crop_meta)

			var crop_anim = _loc_anims.get((loc << 8) | shape)
			if batch_map and crop_anim == null and not DEN_ANIMATED.has(loc) and not HYDRA_VENTS.has(loc):
				_batch_add(map_batch, visual, crop_name, crop_placed)



			if crop_anim != null and not DEN_ANIMATED.has(loc) and not HYDRA_VENTS.has(loc) and not crop.is_empty():
				var crop_gfx: = int(crop_anim[0])
				var crop_first: int = (sea_batches.get(visual, {}).get(crop_gfx, []) as Array).size()
				_stand_in(sea_batches, sea_links, visual, crop_anim, _xf(ctx["hs"], def, angle, lx, ly, level, base)[0], crop)
				if crop_anim.size() > 3 and crop_anim[3]:
					var crop_slope: = _slope(ctx["hs"], def, angle, lx, ly, level, base)
					if not sea_slopes.has(visual):
						sea_slopes[visual] = {}
					if not sea_slopes[visual].has(crop_gfx):
						sea_slopes[visual][crop_gfx] = {}
					for i in range(crop_first, (sea_batches[visual][crop_gfx] as Array).size()):
						sea_slopes[visual][crop_gfx][i] = crop_slope
			continue
		var pieces: = [[angle, shape + FLIP], [(angle + 1) & 3, shape]] if shape == 2 else [[angle, shape]]
		for pc in pieces:
			var t: Array = _xf(ctx["hs"], def, pc[0], lx, ly, level, base)
			var placed: = _place(ctx, loc, pc[1], pc[0], lx, ly, level, base, def, t)
			if placed.is_empty():
				continue
			var xf: Transform3D = t[0]
			var lk: = Vector2i(loc, pc[1])
			var lc: Dictionary = ctx["lights"]
			if not lc.has(lk):
				lc[lk] = Inst.light_info(lib, loc, pc[1])
			var li = lc[lk]
			if li != null:
				if not lights.has(visual):
					lights[visual] = []
				lights[visual].append(Inst.placed_light(li, xf))
			var origin: = xf.origin
			for cat in placed:
				var ck: Vector4i
				if merge_objects:


					var bucket: = Vector2i(visual, cat[0])
					var part: int = parts.get(bucket, 0)
					var cur = acc.get(Vector4i(visual, cat[0], part, 0))
					if cur != null and (cur as Acc).pos.size() >= MERGE_CAP:
						part += 1
						parts[bucket] = part
					ck = Vector4i(visual, cat[0], part, 0)
				else:
					ck = Vector4i(visual, cat[0], int(floor(origin.x / CHUNK)), int(floor(origin.z / CHUNK)))
				var a = acc.get(ck)
				if a == null:
					a = Acc.new()
					acc[ck] = a
				a.pos.append_array(cat[1])
				a.nrm.append_array(cat[2])
				a.col.append_array(cat[3])
				if not (cat[4] as PackedVector2Array).is_empty():
					a.uv.append_array(cat[4])
	_time("objects", t0)
	t0 = Time.get_ticks_usec()
	for ck in acc:
		var a: Acc = acc[ck]
		if a.pos.is_empty():
			continue
		var nm: = ("objects_inst_%d_%d" % [ck.z, ck.w]) if ck.y == MAIN else ("objtex_%d_inst_%d_%d" % [ck.y, ck.z, ck.w])
		(roots[ck.x] as Node3D).add_child(_mesh_instance(a, nm))
	for lv in map_batch:
		var accs: Dictionary = map_batch[lv]["accs"]
		for k in accs:
			if not (accs[k] as Acc).pos.is_empty():
				(roots[lv] as Node3D).add_child(_mesh_instance(accs[k], "mapbatch_" + ("n" if k == MAIN else "t%d" % k)))
		var taccs: Dictionary = map_batch[lv].get("trees", {})
		for k in taccs:
			if not (taccs[k] as Acc).pos.is_empty():
				var tmi: = _mesh_instance(taccs[k], "treebatch_" + ("n" if k == MAIN else "t%d" % k))
				tmi.mesh.set_meta("smoothed", true)
				(roots[lv] as Node3D).add_child(tmi)
		if map_batch[lv].has("proc"):
			_proc_nodes(roots[lv], map_batch[lv]["proc"])
			var pids: = {}
			for t in map_batch[lv]["proc"]:
				pids[int(t[2])] = true
			(roots[lv] as Node3D).set_meta("proc_ids", pids)
		(roots[lv] as Node3D).set_meta("map_batch", map_batch[lv]["ids"])
	for lv in lights:
		(roots[lv] as Node3D).set_meta("lights", lights[lv])
	for lv in sea_batches:
		var effects: = SeaScenery.new()
		effects.placements = sea_batches[lv]
		effects.links = sea_links.get(lv, {})
		effects.slopes = sea_slopes.get(lv, {})
		effects.flames = sea_flames.get(lv, {})
		effects.level = lv
		effects.square = true
		(roots[lv] as Node3D).add_child(effects)
	for lv in roots.keys():
		if lv > 0 and (roots[lv] as Node3D).get_child_count() == 0:
			(roots[lv] as Node3D).free()
			roots.erase(lv)
	preload("res://wilderness_scenery.gd").attach(self, key, roots)
	_time("meshes", t0)
	return roots






const DECK_LIFT: = 0.3
func item_height(east: float, north: float, level: int, floor_height: float, decks: = false) -> float:
	var at: = Vector3(east, north, level + (8 if decks else 0))
	if _item_heights.has(at):
		return _deck_cap(floor_height, float(_item_heights[at]), decks)
	var top: = - INF
	var key: = Vector2i(floori(east / 64.0), floori(north / 64.0))
	if few_supports and _support_reach < 0.0:
		for id in _item_supports:
			var size: PackedFloat32Array = _defs.get(id, PackedFloat32Array())
			if not size.is_empty():
				_support_reach = maxf(_support_reach, maxf(size[0], size[1]))
	for dx in [-1, 0]:
		for dy in [-1, 0]:
			var sq_key: = key + Vector2i(dx, dy)
			var base: = sq_key * 64
			var pl: PackedByteArray
			var n: = 0
			if few_supports:

				if dx < 0 and east - key.x * 64 >= _support_reach or dy < 0 and north - key.y * 64 >= _support_reach:
					continue
				pl = _support_rows_at(sq_key, floori(east) - base.x)
				n = pl.size() / 8
			else:
				var sq = _square(sq_key)
				if sq == null or sq.is_empty():
					continue
				pl = sq["pl"]
				n = int(sq["pl_n"])
			var ctx: = {"hs": {}, "ents": {}, "lights": {}}
			var p: = 0
			for _i in n:
				var id: = pl.decode_u16(p)
				var lx: = pl[p + 2]
				var ly: = pl[p + 3]
				var lv: = pl[p + 4] & 3
				var shape: = pl[p + 5]
				var angle: = pl[p + 6]
				var kind: = pl[p + 7]
				p += 8
				if kind == KIND_DOOR or kind == KIND_RES:
					p += 3
				var deck: = decks and shape == 22 and (lv == level or lv == level + 1)
				if kind != KIND_PLAIN or not deck and (lv != level or shape not in [9, 10, 11]) or not _item_supports.has(id):
					continue
				var def: PackedFloat32Array = _defs.get(id, PackedFloat32Array())
				if def.is_empty():
					continue
				var w: float = def[1] if angle & 1 else def[0]
				var l: float = def[0] if angle & 1 else def[1]
				if east < base.x + lx or east >= base.x + lx + w or north < base.y + ly or north >= base.y + ly + l:
					continue
				if ctx["hs"].is_empty():

					ctx["hs"] = {sq_key: _square(sq_key)["h"]} if few_supports else _heights_around(sq_key)
				for cat in _place(ctx, id, shape, angle, lx, ly, lv if deck else level, base, def):
					var h: = _surface_height(cat[1], Vector2(east - base.x, - (north - base.y)))
					if not decks or h <= floor_height + DECK_LIFT:
						top = maxf(top, h)
	if _item_heights.size() >= 512:
		_item_heights.clear()
	_item_heights[at] = top
	return _deck_cap(floor_height, top, decks)


static func _deck_cap(floor_height: float, top: float, decks: bool) -> float:
	return clampf(top, floor_height, floor_height + DECK_LIFT) if decks else maxf(floor_height, top)



static func _surface_height(vertices: PackedVector3Array, at: Vector2) -> float:
	var top: = - INF
	for i in range(0, vertices.size(), 3):
		var a: = vertices[i]
		var b: = vertices[i + 1]
		var c: = vertices[i + 2]
		var ab: = Vector2(b.x - a.x, b.z - a.z)
		var ac: = Vector2(c.x - a.x, c.z - a.z)
		var det: = ab.cross(ac)
		if absf(det) < 1e-06:
			continue
		var offset: = at - Vector2(a.x, a.z)
		var u: = offset.cross(ac) / det
		var v: = ab.cross(offset) / det
		if u >= -1e-05 and v >= -1e-05 and u + v <= 1.00001:
			top = maxf(top, a.y + u * (b.y - a.y) + v * (c.y - a.y))
	return top




func gnome_log_height(east: float, north: float, floor_height: float) -> float:
	if east < 2474 or east > 2475 or north < 3430 or north > 3436:
		return floor_height
	if _gnome_log_vertices.is_empty():
		var key: = Vector2i(38, 53)
		var sq = _square(key)
		if sq == null or sq.is_empty(): return floor_height
		var ctx: = {"hs": _heights_around(key), "ents": {}, "lights": {}}
		var pl: PackedByteArray = sq.pl
		var p: = 0
		for _i in int(sq.pl_n):
			var id: = pl.decode_u16(p)
			var x: = int(pl[p + 2])
			var y: = int(pl[p + 3])
			var level: = int(pl[p + 4]) & 3
			var shape: = int(pl[p + 5])
			var angle: = int(pl[p + 6])
			var kind: = int(pl[p + 7])
			p += 8 + (3 if kind in [KIND_DOOR, KIND_RES] else 0)
			if id not in [23142, 23143, 23145] or level != 1: continue
			for cat in _place(ctx, id, shape, angle, x, y, level, key * 64, _defs[id]):
				_gnome_log_vertices.append_array(cat[1])
	var height: = _surface_height(_gnome_log_vertices, Vector2(east - 2432, - (north - 3392)))
	return maxf(floor_height, height) if is_finite(height) else floor_height





func highlight_mesh(x: int, z: int, level: int, w: int, l: int, loc: = -1, colours: = false) -> ArrayMesh:
	var a: = _highlight_acc(x, z, level, w, l, loc, colours)
	if a == null or a.pos.is_empty():
		return null
	var arrays: = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = a.pos
	arrays[Mesh.ARRAY_NORMAL] = a.nrm
	if colours: arrays[Mesh.ARRAY_COLOR] = a.col
	var mesh: = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh



func highlight_faces(x: int, z: int, level: int, w: int, l: int, loc: = -1) -> PackedVector3Array:
	var a: = _highlight_acc(x, z, level, w, l, loc, false)
	return a.pos if a != null else PackedVector3Array()


func _highlight_acc(x: int, z: int, level: int, w: int, l: int, loc: int, colours: bool) -> Acc:
	var key: = Vector2i(floori(x / 64.0), floori(z / 64.0))
	var sq = _square(key)
	if sq == null or sq.is_empty():
		return null
	var base: = key * 64
	var pl: PackedByteArray = sq["pl"]
	var n: = int(sq["pl_n"])
	var ctx: = {"hs": {}, "ents": {}, "lights": {}}
	if few_supports and sq.has("cols"):
		pl = PackedByteArray()
		for c in range(maxi(0, x - base.x), mini(64, x - base.x + w)):
			pl.append_array(sq["cols"][c])
		n = pl.size() / 8
		ctx["hs"] = {key: sq["h"]}
	else:
		ctx["hs"] = _heights_around(key)
	var a: = Acc.new()
	var p: = 0
	for _i in n:
		var id: = pl.decode_u16(p)
		var lx: = pl[p + 2]
		var ly: = pl[p + 3]
		var lv: = pl[p + 4] & 3
		var shape: = pl[p + 5]
		var angle: = pl[p + 6]
		var kind: = pl[p + 7]
		p += 8
		if kind == KIND_DOOR or kind == KIND_RES:
			p += 3
			continue
		if kind != KIND_PLAIN or lv != level or (loc >= 0 and id != loc):
			continue
		if base.x + lx < x or base.x + lx >= x + w or base.y + ly < z or base.y + ly >= z + l:
			continue
		var def = _defs.get(id)
		if def == null:
			continue
		var pieces: = [[angle, shape + FLIP], [(angle + 1) & 3, shape]] if shape == 2 else [[angle, shape]]
		for pc in pieces:
			for cat in _place(ctx, id, pc[1], pc[0], lx, ly, level, base, def):
				a.pos.append_array(cat[1])
				a.nrm.append_array(cat[2])
				if colours: a.col.append_array(cat[3])
	return a


var _click_areas = null




func click_area_faces(x: int, z: int, level: int, w: int, l: int, loc: int) -> PackedVector3Array:
	var out: = PackedVector3Array()
	var model: = click_area_model(loc)
	var def = _defs.get(loc)
	if model.is_empty() or def == null:
		return out
	var key: = Vector2i(floori(x / 64.0), floori(z / 64.0))
	var sq = _square(key)
	if sq == null or sq.is_empty():
		return out
	var base: = key * 64
	var hs: = _heights_around(key)
	var pl: PackedByteArray = sq["pl"]
	var p: = 0
	for _i in int(sq["pl_n"]):
		var id: = pl.decode_u16(p)
		var lx: = pl[p + 2]
		var ly: = pl[p + 3]
		var lv: = pl[p + 4] & 3
		var angle: = pl[p + 6]
		var kind: = pl[p + 7]
		p += 8 + (3 if kind == KIND_DOOR or kind == KIND_RES else 0)
		if id != loc or lv != level or base.x + lx < x or base.x + lx >= x + w or base.y + ly < z or base.y + ly >= z + l:
			continue
		out.append_array((_xf(hs, def, angle, lx, ly, level, base)[0] as Transform3D) * model)
	return out


var _click_margins: = {}



func click_area_margin(loc: int) -> float:
	if _click_margins.has(loc):
		return _click_margins[loc]
	var out: = 0.0
	var def = _defs.get(loc)
	var model: = click_area_model(loc)
	if def != null and not model.is_empty():
		var r: = 0.0
		for v in model:
			r = maxf(r, maxf(absf(v.x * def[2] / 128.0) + absf(def[5]), absf(v.z * def[4] / 128.0) + absf(def[7])))
		out = maxf(0.0, r / 128.0 - minf(def[0], def[1]) * 0.5)
	_click_margins[loc] = out
	return out



func click_area_model(loc: int) -> PackedVector3Array:
	if _click_areas == null:
		_click_areas = {}
		var f: = FileAccess.open(preload("res://asset_path.gd").of("res://assets/loc_click_areas.json"), FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_click_areas = parsed
	var out: = PackedVector3Array()
	var keys = (_click_areas.get("l", {}) as Dictionary).get(str(loc))
	if keys == null:
		return out
	for k in keys:
		var v: Array = (_click_areas["m"] as Dictionary).get(k, [])
		for i in range(0, v.size() - 2, 3):
			out.append(Vector3(v[i], v[i + 1], v[i + 2]))
	return out







func spawn_loc(loc: int, shape: int, angle: int, x: int, z: int, plane: int, size: = Vector2i.ZERO) -> Node3D:
	Inst.pack_revision(lib)
	var def = _defs.get(loc)
	if def == null and not _def_missing.has(loc):
		def = _def_addon(loc)
		if def == null:
			_def_missing[loc] = true
			push_warning("spawned loc %d has no loc def (locdefs.bin or locdefs.d/%d.bin)" % [loc, loc])
	if def == null:
		return null
	if size.x > 0 and size.y > 0:
		def = (def as PackedFloat32Array).duplicate()
		def[0] = size.x
		def[1] = size.y
	var key: = Vector2i(floori(x / 64.0), floori(z / 64.0))
	var base: = key * 64
	var ctx: = {"hs": _heights_around(key), "ents": {}, "lights": {}}
	var t: Array = _xf(ctx["hs"], def, angle, x - base.x, z - base.y, plane, base)
	var placed: = _place(ctx, loc, shape, angle, x - base.x, z - base.y, plane, base, def, t)
	if placed.is_empty():
		return null
	var root: = Node3D.new()
	root.set_meta("origin", (t[0] as Transform3D).origin)
	root.set_meta("place", t[0])
	root.set_meta("slope", _slope(ctx["hs"], def, angle, x - base.x, z - base.y, plane, base))
	_special(root, "spawn_%d_%d_%d" % [x, z, loc], placed)
	var li = Inst.light_info(lib, loc, shape)
	if li != null:
		root.set_meta("lights", [Inst.placed_light(li, t[0])])
	return root




static func _batch_add(batch: Dictionary, level: int, prefix: String, placed: Array) -> void :
	if placed.is_empty():
		return
	if not batch.has(level):
		batch[level] = {"accs": {}, "ids": {}}
	var ids: Dictionary = batch[level]["ids"]
	var id: int = ids.get(prefix, ids.size())
	ids[prefix] = id
	var accs: Dictionary = batch[level]["accs"]
	for cat in placed:
		var a = accs.get(cat[0])
		if a == null:
			a = Acc.new()
			accs[cat[0]] = a
		a.pos.append_array(cat[1])
		a.nrm.append_array(cat[2])
		a.col.append_array(cat[3])
		if not (cat[4] as PackedVector2Array).is_empty():
			a.uv.append_array(cat[4])
		var tag: = PackedFloat32Array()
		tag.resize((cat[1] as PackedVector3Array).size())
		tag.fill(float(id))
		(a as Acc).ids.append_array(tag)




static func _batch_add_tree(batch: Dictionary, level: int, prefix: String, placed: Array, stood_in: = false) -> void :
	if placed.is_empty():
		return
	if not batch.has(level):
		batch[level] = {"accs": {}, "ids": {}}
	if not batch[level].has("trees"):
		batch[level]["trees"] = {}
	var ids: Dictionary = batch[level]["ids"]
	var id: int = ids.get(prefix, ids.size())
	ids[prefix] = id
	var by: = {}
	for cat in placed:
		var g = by.get(cat[0])
		if g == null:
			g = Acc.new()
			by[cat[0]] = g
		g.pos.append_array(cat[1])
		g.nrm.append_array(cat[2])
		g.col.append_array(cat[3])
		if not (cat[4] as PackedVector2Array).is_empty():
			g.uv.append_array(cat[4])
	var trees: Dictionary = batch[level]["trees"]
	for k in by:
		var g: Acc = by[k]
		if g.pos.is_empty():
			continue
		_smooth_normals(g)
		var lo: = g.pos[0]
		var hi: = g.pos[0]
		for v in g.pos:
			lo = lo.min(v)
			hi = hi.max(v)
		var a = trees.get(k)
		if a == null:
			a = Acc.new()
			trees[k] = a
		a.pos.append_array(g.pos)
		a.nrm.append_array(g.nrm)
		a.col.append_array(g.col)
		a.uv.append_array(g.uv)
		var n: = g.pos.size()
		var tag: = PackedFloat32Array()
		tag.resize(n)
		tag.fill(float(id))
		(a as Acc).ids.append_array(tag)


		var fold: bool = stood_in
		var sway: = PackedFloat32Array([(lo.x + hi.x) * 0.5, lo.y, (lo.z + hi.z) * 0.5, maxf(hi.y - lo.y, 0.5) * (-1.0 if fold else 1.0)])
		var many: = PackedFloat32Array()
		many.resize(n * 4)
		for i in n:
			many[i * 4] = sway[0]
			many[i * 4 + 1] = sway[1]
			many[i * 4 + 2] = sway[2]
			many[i * 4 + 3] = sway[3]
		(a as Acc).tree.append_array(many)




static func _proc_add(batch: Dictionary, level: int, prefix: String, placed: Array, wx: int, wy: int, kind: int) -> void :
	var lo: = Vector3(INF, INF, INF)
	var hi: = - lo
	for cat in placed:
		for v in (cat[1] as PackedVector3Array):
			lo = lo.min(v)
			hi = hi.max(v)
	if lo.x > hi.x:
		return
	if not batch[level].has("proc"):
		batch[level]["proc"] = []
	var hsh: = absi(wx * 73856093 ^ wy * 19349663)
	batch[level]["proc"].append([Vector3((lo.x + hi.x) * 0.5, lo.y, (lo.z + hi.z) * 0.5), hi.y - lo.y, int(batch[level]["ids"][prefix]), hsh, 
		maxf(hi.x - lo.x, hi.z - lo.z), kind])






const PROC_BLOCK: = 32
static func _proc_nodes(root: Node3D, trees: Array) -> void :
	var by: = {}
	for t in trees:
		var kind: int = t[5]
		var tp: Vector3 = t[0]
		var block: = int(floorf(tp.x / PROC_BLOCK)) * 8 + int(floorf( - tp.z / PROC_BLOCK))
		var k: = Vector3i(kind, int(t[3]) % ProcTrees.shapes(kind).size(), block)
		if not by.has(k):
			by[k] = []
		by[k].append(t)
	var d: float = maxf(ProcTrees.distance, 20.0)
	var reach: = PROC_BLOCK * 0.71
	for k in by:
		var shp: Array = ProcTrees.shapes(k.x)[k.y]
		var sh: float = shp[4]


		for part in [0, 1, 6]:
			if shp[part] == null or (shp[part] as ArrayMesh).get_surface_count() == 0:
				continue
			var mm: = MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = shp[part]
			mm.instance_count = (by[k] as Array).size()
			for i in mm.instance_count:
				var t: Array = by[k][i]

				var sc: = clampf(float(t[1]) / sh, 0.4, 3.0) * (0.95 + 0.1 * float((int(t[3]) >> 4) % 16) / 15.0)
				var turn: = float((int(t[3]) >> 8) % 360) * PI / 180.0
				mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(sc, sc, sc)), t[0]))
				mm.set_instance_custom_data(i, Color(float(t[2]), sh, 0, 0))
			var mmi: = MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.visibility_range_end = d + reach
			mmi.name = "proctree_%sn_%d_%d_%d" % ["s" if part == 6 else ("b" if part == 0 else "l"), k.x, k.y, k.z]
			root.add_child(mmi)


static func _special(root: Node3D, prefix: String, placed: Array, smooth: = false, meta: = {}) -> Array:
	var made: = []
	var by: = {}
	for cat in placed:
		var a = by.get(cat[0])
		if a == null:
			a = Acc.new()
			by[cat[0]] = a
		a.pos.append_array(cat[1])
		a.nrm.append_array(cat[2])
		a.col.append_array(cat[3])
		if not (cat[4] as PackedVector2Array).is_empty():
			a.uv.append_array(cat[4])
	for k in by:
		if not (by[k] as Acc).pos.is_empty():
			if smooth:
				_smooth_normals(by[k])
			var mi: = _mesh_instance(by[k], prefix + ("_n" if k == MAIN else "_t%d" % k))
			if smooth:
				mi.mesh.set_meta("smoothed", true)
			for mk in meta:
				mi.set_meta(mk, meta[mk])
			root.add_child(mi)
			made.append(mi)
	return made




func _stand_in(batches: Dictionary, links: Dictionary, visual: int, effect: Array, xf: Transform3D, meshes: Array) -> void :
	if meshes.is_empty():
		return
	if not batches.has(visual):
		batches[visual] = {}
		links[visual] = {}
	if not links.has(visual):
		links[visual] = {}
	var gfx: = int(effect[0])
	if not batches[visual].has(gfx):
		batches[visual][gfx] = []
	if not links[visual].has(gfx):
		links[visual][gfx] = []
	var indices: = []
	var parts: Array = effect[2] if effect.size() > 2 and effect[2] is Array else [null]
	for part in parts:
		indices.append((batches[visual][gfx] as Array).size())
		var p: Transform3D = model_part(part) if part != null else Transform3D(Basis.from_scale(Vector3(1, 1, -1 if effect[1] else 1)), Vector3.ZERO)
		batches[visual][gfx].append(xf * p * TO_MODEL)
	links[visual][gfx].append([indices, meshes])




static func _smooth_normals(a: Acc) -> void :
	var sums: = {}
	for i in a.pos.size():
		var key: = (a.pos[i] * 64.0).round()
		sums[key] = sums.get(key, Vector3.ZERO) + a.nrm[i]
	for i in a.pos.size():
		var s: Vector3 = sums[(a.pos[i] * 64.0).round()]
		a.nrm[i] = (s.normalized() * 0.8 + a.nrm[i] * 0.2).normalized() if s.length() > 0.01 else a.nrm[i]




const FAR_STEP: = 4





func far_mesh(key: Vector2i) -> MeshInstance3D:
	var d: = _unpack(DIR + "/sq/%d_%d.bin" % [key.x, key.y])
	if d.size() < 4 or d.slice(0, 4).get_string_from_ascii() != "WSQ1":
		return null
	var hp: = 4
	var up: = hp + 8192
	var op: = up + 8192
	var n: = 64 / FAR_STEP + 1
	var a: = Acc.new()
	for i in n:
		for j in n:
			var tx: = mini(i * FAR_STEP, 63)
			var ty: = mini(j * FAR_STEP, 63)
			var t: = tx * 64 + ty
			var h: = - d.decode_s16(hp + t * 2) / 128.0
			var col: = Color(0.3, 0.3, 0.3)
			var ov: = d.decode_u16(op + t * 2) - 1
			var un: = d.decode_u16(up + t * 2) - 1
			var shown: = false
			if ov >= 0 and _over.has(ov):
				var o: Array = _over_at(ov, key)
				if int(o[0]) != 16711935:
					col = _tex_rgb.get(int(o[1]), _rgb(WATER_RGB)) if (int(o[1]) != -1 and int(o[0]) == 0) else _rgb(int(o[0]))
					shown = true
			if not shown and un >= 0 and _under.has(un):
				col = _under[un]
			a.pos.append(Vector3(i * FAR_STEP, h, - j * FAR_STEP))
			a.nrm.append(Vector3.UP)
			a.col.append(col)
	for i in n - 1:
		for j in n - 1:
			var v: = i * n + j
			a.idx.append_array([v, v + n + 1, v + n, v, v + 1, v + n + 1])
	for i in n:
		for j in n:
			var hl: = a.pos[maxi(i - 1, 0) * n + j].y
			var hr: = a.pos[mini(i + 1, n - 1) * n + j].y
			var hd: = a.pos[i * n + maxi(j - 1, 0)].y
			var hu: = a.pos[i * n + mini(j + 1, n - 1)].y
			a.nrm[i * n + j] = Vector3( - (hr - hl) / (2.0 * FAR_STEP), 1.0, (hu - hd) / (2.0 * FAR_STEP)).normalized()
	return _mesh_instance(a, "far_%d_%d" % [key.x, key.y])





func collision(key: Vector2i) -> Dictionary:
	var sq = _square(key)
	if sq == null or sq.is_empty():
		return {}
	var out: = {}
	var flags1: PackedByteArray = sq["flags"][1]
	for lv in (sq["colflags"] as Dictionary):
		var raw: PackedByteArray = sq["colflags"][lv]
		var fl: = PackedInt32Array()
		fl.resize(4096)
		for i in 4096:
			fl[i] = raw[i]
		var hs: = PackedFloat32Array()
		hs.resize(65 * 65)
		for x in 65:
			for y in 65:
				var plane: int = lv
				if lv == 0:
					plane = 0
					for dx in [-1, 0]:
						for dy in [-1, 0]:
							var tx: int = x + dx
							var ty: int = y + dy
							if tx >= 0 and tx < 64 and ty >= 0 and ty < 64 and flags1[tx * 64 + ty] & 2:
								plane = 1
				hs[x * 65 + y] = height(key.x * 64 + x, key.y * 64 + y, plane)
		var roof: = PackedByteArray()
		roof.resize(4096)
		var floor_: = PackedByteArray()
		floor_.resize(4096)
		var fl_lv: PackedByteArray = sq["flags"][lv]
		var kind: PackedByteArray = sq["kind"][lv]
		var ceiling: = PackedByteArray()
		ceiling.resize(4096)
		var mapblock: = PackedByteArray()
		mapblock.resize(4096)
		for i in 4096:
			roof[i] = 1 if fl_lv[i] & 4 else 0
			floor_[i] = 1 if lv == 0 or ((kind[i] != 0 and kind[i] != 3 or sq.get("invisible_floor", [])[lv][i] != 0) and not (lv == 1 and flags1[i] & 2)) else 0
			ceiling[i] = floor_[i] if lv == 0 or sq.get("invisible_floor", [])[lv][i] == 0 else 0
			var settings: int = flags1[i] if lv == 0 and flags1[i] & 2 else fl_lv[i]
			mapblock[i] = 1 if settings & 1 else 0
		out[lv] = {"flags": fl, "heights": hs, "roof": roof, "floor": floor_, "ceiling": ceiling, "mapblock": mapblock}
		if lv == 0:
			var deck: = PackedByteArray()
			deck.resize(4096)
			for i in 4096:
				deck[i] = 1 if flags1[i] & 2 else 0
			out[lv]["deck"] = deck
			if deck.count(1) > 0:
				var h0: = PackedFloat32Array()
				h0.resize(65 * 65)
				for x in 65:
					for y in 65:
						h0[x * 65 + y] = height(key.x * 64 + x, key.y * 64 + y, 0)
				out[lv]["h0"] = h0
	return out
