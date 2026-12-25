extends RefCounted

static var _squares: = {}
static var _loaded: = false
static var _shore: = {}


static func cave(x: int, y: int) -> bool:
	return y >= 6400 and not (x >= 6656 and x <= 6783 and y >= 6656 and y <= 6911)


static func water(x: int, y: int, level: int) -> bool:
	if not _loaded:
		_loaded = true
		var f: = FileAccess.open("res://assets/world/swimming.bin", FileAccess.READ)
		if f != null and f.get_buffer(5).get_string_from_ascii() == "SWIM2":
			f.big_endian = true
			var count: = f.get_16()
			for _i in count:
				var rx: = f.get_8()
				var ry: = f.get_8()
				var lv: = f.get_8()
				_squares[Vector3i(rx, ry, lv)] = f.get_buffer(512)
				var edges: = {}
				for _j in f.get_16():
					var index: = f.get_16()
					edges[index] = f.get_8()
				_shore[Vector3i(rx, ry, lv)] = edges
	if x < 0 or y < 0 or level < 0 or level > 3 or cave(x, y):
		return false
	var bits: PackedByteArray = _squares.get(Vector3i(x >> 6, y >> 6, level), PackedByteArray())
	var i: = (x & 63) * 64 + (y & 63)
	return bits.size() == 512 and (bits[i >> 3] & (1 << (i & 7))) != 0





const WET_DEPTH: = 0.1




static func surface(a: float, b: float, c: float, d: float, fx: float, fy: float) -> float:
	var low: = minf(minf(a, b), minf(c, d))
	var ground: = (a * (1.0 - fx) + b * fx) * (1.0 - fy) + (c * (1.0 - fx) + d * fx) * fy
	return low if ground <= low + WET_DEPTH else NAN



static func under(x: int, y: int) -> bool:
	if not _loaded:
		water(0, 0, 0)
	if x < 0 or y < 0:
		return false
	var edges: Dictionary = _shore.get(Vector3i(x >> 6, y >> 6, 0), {})
	return int(edges.get((x & 63) * 64 + (y & 63), 0)) & 128 != 0




static func under_flags(fl: int, x: int, y: int, fx: int, fy: int) -> int:
	if fl == -1:
		return fl
	if under(x, y):
		return 0
	if under(fx, fy) and not water(x, y, 0):
		return fl | 16
	for side in [[1, 0, 1], [2, 1, 0], [4, 0, -1], [8, -1, 0]]:
		if fl & side[0] and under(x + side[1], y + side[2]):
			fl &= ~ side[0]
	return fl



static func wilderness_tile(x: int, y: int) -> bool:
	if y >= 1216 + 6400:
		y -= 6400
	return x >= 2944 and x < 3392 and y >= 3520 and y < 3968

static func fenced(fl: int, fence: int, x: int, y: int, level: int) -> int:
	if fence == 0 or fl == -1 or wilderness_tile(x, y) or (fence == 1 and not water(x, y, level)):
		return fl
	return fl | 16

static func flags(raw: int, x: int, y: int, level: int) -> int:
	if cave(x, y):
		return raw
	var wet: = water(x, y, level)
	var edges: Dictionary = _shore.get(Vector3i(x >> 6, y >> 6, level), {})
	var mask: = int(edges.get((x & 63) * 64 + (y & 63), 0))
	return raw & ~ ((mask & 15) | (16 if wet or mask & 64 else 0))
