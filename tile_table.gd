extends RefCounted





enum {BYTE, ROOF, SHAPE}
const KEPT: = 3000

var _kind: = BYTE
var _keys: = PackedInt32Array()
var _vals: = PackedByteArray()
var _at: = PackedInt32Array()
var _blob: = PackedByteArray()
var bare: = {}
var _over: = {}
var _open: = {}


func at(key: int, default: Variant = null) -> Variant:
	if not _over.is_empty() and _over.has(key):
		return _over[key] if _over[key] != null else default
	var i: = _keys.bsearch(key)
	if i >= _keys.size() or _keys[i] != key:
		return default
	if _kind == BYTE:
		return _vals[i]
	if _kind == SHAPE and _at[i] < 0:
		return bare[_vals[i]]
	var e: Variant = _open.get(key)
	if e == null:
		if _open.size() >= KEPT:
			_open.clear()
		e = _roof(i) if _kind == ROOF else _shape(i)
		_open[key] = e
	return e


func put(key: int, value: Variant) -> void :
	_over[key] = value



func drop(key: int) -> void :
	_over.erase(key)


func size() -> int:
	return _keys.size() + _over.size()


func is_empty() -> bool:
	return _keys.is_empty() and _over.is_empty()


func _roof(i: int) -> PackedInt32Array:
	var hs: = PackedInt32Array()
	hs.resize(9)
	for k in 9:
		hs[k] = _vals.decode_s16(i * 18 + k * 2)
	return hs


func _shape(i: int) -> Dictionary:
	var code: int = _vals[i]
	var o: int = _at[i]
	var w: = o + 4
	var t: = w + _blob.decode_u16(o) * 32
	return {"free": code > 0, "w": _blob.slice(w, t).to_float32_array(), 
		"t": _blob.slice(t, t + _blob.decode_u16(o + 2) * 36).to_float32_array(), "native": false}



static func rows(path: String, magic: int, kind: int) -> RefCounted:
	var out: = new()
	out._kind = kind
	var d: = FileAccess.get_file_as_bytes(path)
	if d.size() < 8 or d.decode_u32(0) != magic:
		return out
	var width: = 1 if kind == BYTE else 18
	var n: = d.decode_u32(4)
	var order: = PackedInt64Array()
	order.resize(n)
	var o: = 8
	for i in n:
		order[i] = (((d.decode_s32(o) * 16384 + d.decode_s32(o + 4)) * 4 + d[o + 8]) << 24) | i
		o += 9 + width
	order.sort()
	out._keys.resize(n)
	out._vals.resize(n * width)
	var m: = 0
	for i in n:
		var key: = order[i] >> 24
		if i + 1 < n and order[i + 1] >> 24 == key:
			continue
		var row: = 8 + (order[i] & 16777215) * (9 + width) + 9
		out._keys[m] = key
		if width == 1:
			out._vals[m] = d[row]
		else:
			out._vals.encode_s64(m * 18, d.decode_s64(row))
			out._vals.encode_s64(m * 18 + 8, d.decode_s64(row + 8))
			out._vals.encode_s16(m * 18 + 16, d.decode_s16(row + 16))
		m += 1
	out._keys.resize(m)
	out._vals.resize(m * width)
	return out




static func shapes(path: String) -> RefCounted:
	var out: = new()
	out._kind = SHAPE
	var f: = FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() < 8 or f.get_32() != 844122195:
		return out
	var n: = f.get_32()
	out._keys.resize(n)
	out._vals.resize(n)
	out._at.resize(n)
	var m: = 0
	var last: = -1
	var sorted: = true
	for _i in n:
		var h: = f.get_buffer(14)
		var code: int = h[9]
		var nw: = h.decode_u16(10)
		var nt: = h.decode_u16(12)
		var floats: = nw * 32 + nt * 36
		if code >= 254:
			if floats > 0:
				f.seek(f.get_position() + floats)
			continue
		var key: = (h.decode_s32(0) * 16384 + h.decode_s32(4)) * 4 + h[8]
		sorted = sorted and key > last
		last = key
		out._keys[m] = key
		out._vals[m] = code
		if floats == 0:
			out._at[m] = -1
			if not out.bare.has(code):
				out.bare[code] = {"free": code == 1, "w": PackedFloat32Array(), "t": PackedFloat32Array(), "native": false}
		else:
			out._at[m] = out._blob.size()
			out._blob.append_array(h.slice(10, 14))
			out._blob.append_array(f.get_buffer(floats))
		m += 1
	if not sorted:
		push_error("tile_table: %s is not sorted by tile" % path)
	out._keys.resize(m)
	out._vals.resize(m)
	out._at.resize(m)
	return out
