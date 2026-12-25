extends RefCounted


static var strips: Array = []
static var loaded: = false
static var cells: = {}
var active: Dictionary = {}

static func load_data() -> void :
	if loaded:
		return
	loaded = true
	_read("stairs.bin", false)
	_read("steps.bin", true)

static func _read(file: String, flat: bool) -> void :
	var b: = FileAccess.get_file_as_bytes(preload("res://asset_path.gd").of("res://assets/world/" + file))
	if b.size() < 8 or b.decode_u32(0) != 843142227:
		return
	var o: = 8
	for _i in b.decode_u32(4):
		var x: = b.decode_s32(o)
		var z: = b.decode_s32(o + 4)
		var lv: = int(b[o + 8])
		var rot: = int(b[o + 9]) & 3
		var exits: = int(b[o + 9]) >> 2
		var size: = Vector2(b[o + 10], b[o + 11])
		var count: = b.decode_u32(o + 12)
		o += 16
		var axis: Vector2 = [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)][rot]
		var span: = size.x if rot & 1 else size.y
		var rows: = PackedVector3Array()
		for _j in count:
			rows.append(Vector3(b.decode_float(o), b.decode_float(o + 4), b.decode_float(o + 8)))
			o += 12
		var s: = {"x": x, "z": z, "lv": lv, "size": size, "axis": axis, "span": span, 
			"foot": Vector2(x, z) + size / 2.0 - axis * span / 2.0, "rows": rows, "exits": exits, 
			"half": (size.y if rot & 1 else size.x) / 2.0, "top": lv if flat else lv + 1, "flat": flat}
		if flat:
			var peak: = - INF
			for r in rows:
				peak = maxf(peak, r.x)
			s["peak"] = peak
		strips.append(s)
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var key: = Vector2i((x >> 4) + dx, (z >> 4) + dz)
				if not cells.has(key):
					cells[key] = []
				cells[key].append(s)

static func sample(s: Dictionary, at: Vector2) -> Vector3:
	var along: float = (at - s["foot"]).dot(s["axis"])
	var rows: PackedVector3Array = s["rows"]
	return rows[clampi(roundi(along * 32.0), 0, rows.size() - 1)]


static func at_top(s: Dictionary, along: float) -> bool:
	return int(s["exits"]) != 0 and along >= s["span"] - 1.0 and along <= s["span"] + 0.2

static func opens(s: Dictionary, sign: int) -> bool:
	return int(s["exits"]) & (1 if sign < 0 else 2) != 0


static func beside(s: Dictionary, sign: int) -> Array:
	var axis: Vector2 = s["axis"]
	var side: = Vector2(axis.y, - axis.x)
	var c: Vector2 = s["foot"] + axis * (s["span"] - 0.5) + side * (sign * (s["half"] - 0.5))
	var last: = Vector2i(floori(c.x), floori(c.y))
	return [last + Vector2i(roundi(side.x) * sign, roundi(side.y) * sign), last]

static func coordinates(s: Dictionary, at: Vector2) -> Vector2:
	var axis: Vector2 = s["axis"]
	var delta: Vector2 = at - s["foot"]
	return Vector2(delta.dot(axis), delta.dot(Vector2(axis.y, - axis.x)))

func clear(p) -> void :
	active = {}
	p.jump_h = 0.0
	p.perch = 0.0

func move(p, from: Vector2, to: Vector2) -> Vector2:
	load_data()
	if p.fly_mode or p.dead or p.watching or p.swimming or p.cross_left > 0.0 or p.sailing_driven or p.deck_boat != null:
		if not active.is_empty():
			clear(p)
		return to
	if active.is_empty() and not p.airborne and p.perch <= 0.0:
		for s in cells.get(Vector2i(floori(from.x) >> 4, floori(from.y) >> 4), []):
			var a: = coordinates(s, from)
			var b: = coordinates(s, to)
			var row: = sample(s, from)


			var h: float = s["half"]

			var side_in: bool = p.level == s["lv"] + 1 and at_top(s, a.x) and a.x <= s["span"] and ((opens(s, 1) and a.y >= h - 0.05 and a.y <= h + 0.65 and b.y < a.y) or (opens(s, -1) and a.y <= - h + 0.05 and a.y >= - h - 0.65 and b.y > a.y))
			if (a.y < row.y or a.y > row.z) and not side_in:
				continue
			var entering: bool = side_in or (p.level == s["lv"] and a.x >= -0.65 and a.x <= 0.15 and b.x > a.x) or (p.level == s["top"] and a.x >= s["span"] - 0.15 and a.x <= s["span"] + 0.65 and b.x < a.x)
			if entering:
				active = s
				break
	if active.is_empty():
		return to
	var a: = coordinates(active, from)
	if p.level < active["lv"] or p.level > active["top"] or a.x < -0.8 or a.x > active["span"] + 0.8 or absf(a.y) > 2.0:
		clear(p)
		return to
	var b: = coordinates(active, to)

	if (b.x < -0.2 and b.x < a.x and p.level == active["lv"]) or (b.x > active["span"] + 0.2 and b.x > a.x and p.level == active["top"]):
		clear(p)
		return to
	var h: float = active["half"]
	var top: = at_top(active, b.x)
	if p.level == active["lv"] + 1 and top and ((b.y > h + 0.2 and b.y > a.y) or (b.y < - h - 0.2 and b.y < a.y)):
		clear(p)
		return to
	var row: = sample(active, to)
	var across: = clampf(b.y, - h - 0.65 if top and opens(active, -1) else row.y + p.RADIUS, h + 0.65 if top and opens(active, 1) else row.z - p.RADIUS)
	var axis: Vector2 = active["axis"]
	var result: Vector2 = active["foot"] + axis * b.x + Vector2(axis.y, - axis.x) * across
	if not p.airborne:
		p.jump_h = row.x - p.height_at(result.x, result.y)
		p.perch = maxf(p.jump_h, 0.001)
		p.falling = false
	return result

func refresh(p, delta: = 0.0) -> bool:
	if active.is_empty():
		return false
	var at: = Vector2(p.pos.x, - p.pos.y)
	move(p, at, at)
	if not active.is_empty() and p.airborne and delta > 0.0:

		var previous: float = p.jump_h
		p.jump_v -= p.GRAVITY * delta * (1.8 if p.plunging else 1.0)
		p.jump_h += p.jump_v * delta
		var roof: float = p.roof_at(at.x, at.y)
		if not is_nan(roof) and p._jump_indoors and p.jump_v > 0.0 and previous < roof - 0.05 and p.jump_h > roof - 0.05:
			p.jump_h = roof - 0.05
			p.jump_v = 0.0
		var base: float = sample(active, at).x - p.height_at(at.x, at.y)
		if p.jump_h <= base and p.jump_v < 0.0:
			p.jump_h = base
			p.perch = maxf(base, 0.001)
			p.jump_v = 0.0
			p.airborne = false
			p.falling = false
			if p.plunging:
				p.plunging = false
				p._land_slam()
	return not active.is_empty()

func owns_tile(tx: int, tz: int, lv: int) -> bool:
	return not active.is_empty() and lv >= active["lv"] and lv <= active["top"] and tx >= active["x"] and tz >= active["z"] and tx < active["x"] + active["size"].x and tz < active["z"] + active["size"].y



func tile_flags(tx: int, tz: int, lv: int, fl: int) -> int:
	if active.is_empty():
		return fl
	if owns_tile(tx, tz, lv):
		fl &= ~ 16
	if lv == int(active["lv"]):
		for sign in [-1, 1]:
			if opens(active, sign):
				var t: Array = beside(active, sign)
				var d: Vector2i = t[0] - t[1]
				var out_bit: = 1 if d.y > 0 else 4 if d.y < 0 else 2 if d.x > 0 else 8
				var in_bit: int = {1: 4, 4: 1, 2: 8, 8: 2}[out_bit]
				if Vector2i(tx, tz) == t[0]:
					fl &= ~ (16 | in_bit)
				elif Vector2i(tx, tz) == t[1]:
					fl &= ~ out_bit
	return fl



func clears_wall(w: PackedFloat32Array, i: int) -> bool:
	if active.is_empty():
		return false
	var a: = Vector2(w[i], w[i + 1])
	var b: = Vector2(w[i + 2], w[i + 3])
	var axis: Vector2 = active["axis"]
	if active["flat"]:

		var box: = Rect2(Vector2(active["x"], active["z"]), active["size"]).grow(0.02)
		return box.has_point(a) and box.has_point(b) and w[i + 5] <= float(active["peak"]) + 0.05


	if absf((b - a).dot(axis)) > maxf(0.02, 0.1 * a.distance_to(b)) and w[i + 5] - w[i + 4] >= 0.05:
		return false
	var bounds: = Rect2(Vector2(active["x"], active["z"]), active["size"]).grow(0.02)
	if not bounds.has_point(a) or not bounds.has_point(b):
		return false

	return w[i + 5] <= sample(active, (a + b) / 2.0 + axis * 0.05).x + 0.05
