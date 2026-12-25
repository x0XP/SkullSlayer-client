extends RefCounted





var base: = Vector2i.ZERO
var keys: Array[Vector2i] = []
var _chunks: = {}
var _collision: Array[PackedByteArray] = []
var _sources: = {}
var _placements: = {}
var _heights: = {}
var _mutex: = Mutex.new()

func configure(data: Dictionary) -> bool:
	var origin = data.get("base", [])
	if not origin is Array or origin.size() != 2:
		return false
	base = Vector2i(int(origin[0]), int(origin[1]))
	if base.x < 8192 or base.y < 0 or base.x % 64 != 0 or base.y % 64 != 0:
		return false
	for row in data.get("chunks", []):
		if not row is Array or row.size() != 7:
			return false
		var at: = Vector3i(int(row[0]), int(row[1]), int(row[2]))
		if at.x < 0 or at.x >= 16 or at.y < 0 or at.y >= 16 or at.z < 0 or at.z > 3 or _chunks.has(at):
			return false
		if int(row[3]) < 0 or int(row[4]) < 0 or int(row[5]) < 0 or int(row[5]) > 3 or int(row[6]) < 0 or int(row[6]) > 3:
			return false
		_chunks[at] = row.duplicate()
	var cols = data.get("collision", [])
	if not cols is Array or cols.size() != 4 or _chunks.is_empty():
		return false
	for value in cols:
		var raw: = Marshalls.base64_to_raw(str(value))
		if raw.size() != 128 * 128:
			return false
		_collision.append(raw)
	for x in 2:
		for y in 2:
			keys.append((base / 64) + Vector2i(x, y))
	return true

func owns(key: Vector2i) -> bool:
	return key in keys

static func turn(x: int, y: int, rotation: int, width: = 1, length: = 1, size: = 8) -> Vector2i:
	match rotation:
		0: return Vector2i(x, y)
		1: return Vector2i(y, size - x - width)
		2: return Vector2i(size - x - width, size - y - length)
		_: return Vector2i(size - y - length, x)

func _source(key: Vector2i, read: Callable) -> Dictionary:
	if not _sources.has(key):
		var sq: Dictionary = read.call(key)
		_sources[key] = sq
		if sq.is_empty():
			return sq
		var pl: PackedByteArray = sq["pl"]
		var p: = 0
		for _i in int(sq["pl_n"]):
			var size: = 11 if pl[p + 7] in [1, 2] else 8
			var chunk: = Vector3i(key.x * 8 + int(pl[p + 2]) / 8, key.y * 8 + int(pl[p + 3]) / 8, int(pl[p + 4]) & 3)
			if not _placements.has(chunk):
				_placements[chunk] = []
			(_placements[chunk] as Array).append(pl.slice(p, p + size))
			p += size
	return _sources[key]

func _source_height(x: int, y: int, plane: int, read: Callable) -> float:
	var sq: = _source(Vector2i(x >> 6, y >> 6), read)
	return float(sq["h"][plane][(x & 63) * 64 + (y & 63)]) if not sq.is_empty() else 0.0

func _height(x: int, y: int, plane: int, read: Callable) -> float:
	var at: = Vector3i(x, y, plane)
	if _heights.has(at):
		return _heights[at]
	var below: = _height(x, y, plane - 1, read) if plane > 0 else 0.0

	var cx: = clampi(x, 0, 127) / 8
	var cy: = clampi(y, 0, 127) / 8
	var row: Array = _chunks.get(Vector3i(cx, cy, plane), [])
	var value: = below + (240.0 / 128.0 if plane > 0 else 0.0)
	if not row.is_empty():
		var local: = turn(x - cx * 8, y - cy * 8, (4 - int(row[6])) & 3, 0, 0)
		var sx: = int(row[3]) * 8 + local.x
		var sy: = int(row[4]) * 8 + local.y
		var sp: = int(row[5])
		value = below + _source_height(sx, sy, sp, read) - (_source_height(sx, sy, sp - 1, read) if sp > 0 else 0.0)
	_heights[at] = value
	return value

func square(key: Vector2i, read: Callable, defs: Dictionary) -> Dictionary:
	_mutex.lock()
	var result: = _square(key, read, defs)
	_mutex.unlock()
	return result

func _square(key: Vector2i, read: Callable, defs: Dictionary) -> Dictionary:
	var out: = {"h": [], "col": [], "kind": [], "under": [], "tex": [], "shape": [], "rot": [], "flags": [], "invisible_floor": [], "colflags": {}, "pl": PackedByteArray(), "pl_n": 0}
	var origin: = key * 64 - base
	for plane in 4:
		for field in ["h", "col", "kind", "under", "tex", "shape", "rot", "flags", "invisible_floor"]:
			var values: Variant
			if field == "h": values = PackedFloat32Array()
			elif field == "col": values = PackedColorArray()
			elif field in ["under", "tex"]: values = PackedInt32Array()
			else: values = PackedByteArray()
			values.resize(4096)
			if field in ["under", "tex"]: values.fill(-1)
			out[field].append(values)
		var collision: = PackedByteArray()
		collision.resize(4096)
		for x in 64:
			for y in 64:
				var ax: = origin.x + x
				var ay: = origin.y + y
				var i: = x * 64 + y
				collision[i] = _collision[plane][ax * 128 + ay]
				out["h"][plane][i] = _height(ax, ay, plane, read)
				var row: Array = _chunks.get(Vector3i(ax / 8, ay / 8, plane), [])
				if row.is_empty(): continue
				var local: = turn(ax & 7, ay & 7, (4 - int(row[6])) & 3)
				var sx: = int(row[3]) * 8 + local.x
				var sy: = int(row[4]) * 8 + local.y
				var source: = _source(Vector2i(sx >> 6, sy >> 6), read)
				if source.is_empty(): continue
				var at: = (sx & 63) * 64 + (sy & 63)
				for field in ["col", "kind", "under", "tex", "shape", "flags", "invisible_floor"]:
					out[field][plane][i] = source[field][int(row[5])][at]
				out["rot"][plane][i] = (int(source["rot"][int(row[5])][at]) + int(row[6])) & 3
		out["colflags"][plane] = collision
	var placements: = PackedByteArray()
	var count: = 0

	for row: Array in _chunks.values():
		var source_chunk: = Vector3i(int(row[3]), int(row[4]), int(row[5]))
		_source(Vector2i(source_chunk.x >> 3, source_chunk.y >> 3), read)
		for original: PackedByteArray in _placements.get(source_chunk, []):
			var id: = original.decode_u16(0)
			var def: PackedFloat32Array = defs.get(id, PackedFloat32Array([1, 1]))
			var angle: = int(original[6])
			var width: = int(def[1 if angle & 1 else 0])
			var length: = int(def[0 if angle & 1 else 1])
			var rotated: = turn(int(original[2]) & 7, int(original[3]) & 7, int(row[6]), width, length)
			var at: = Vector2i(int(row[0]) * 8, int(row[1]) * 8) + rotated
			if at.x < 0 or at.x >= 128 or at.y < 0 or at.y >= 128: continue
			var plane: = int(row[2])
			var bridge_row: Array = _chunks.get(Vector3i(at.x / 8, at.y / 8, 1), [])
			var bridge: = false
			if not bridge_row.is_empty():

				var b: = turn(at.x & 7, at.y & 7, (4 - int(bridge_row[6])) & 3)
				var bsx: = int(bridge_row[3]) * 8 + b.x
				var bsy: = int(bridge_row[4]) * 8 + b.y
				var bs: = _source(Vector2i(bsx >> 6, bsy >> 6), read)
				bridge = not bs.is_empty() and (int(bs["flags"][int(bridge_row[5])][(bsx & 63) * 64 + (bsy & 63)]) & 2) != 0
			if bridge: plane -= 1
			if plane < 0 or at.x < origin.x or at.y < origin.y or at.x >= origin.x + 64 or at.y >= origin.y + 64: continue
			var entry: = original.duplicate()
			entry[2] = at.x - origin.x
			entry[3] = at.y - origin.y
			entry[4] = plane | (plane << 2)
			entry[6] = (angle + int(row[6])) & 3
			if entry[7] == 1:
				var delta: = turn(entry.decode_s8(8), entry.decode_s8(9), int(row[6]), 0, 0, 0)
				entry[8] = delta.x & 255
				entry[9] = delta.y & 255
				entry[10] = (int(entry[10]) + int(row[6])) & 3
			placements.append_array(entry)
			count += 1
	out["pl"] = placements
	out["pl_n"] = count
	return out
