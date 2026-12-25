extends RefCounted





const LOW: = 1.35 * 64.0
const FAR: = 8
const KEEP_MS: = 250
const STEP: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1)]
const OUT: Array[int] = [8, 1, 2, 4]
const INTO: Array[int] = [2, 4, 8, 1]

static var _sides: = {}
static var _any: = {}
const ANY: = -2
static var _pieces: = {}
static var _diagonals: = {}
static var _read: = false
static var _kept: = {}
static var _kept_at: = - KEEP_MS
static var _kept_tile: = Vector3i(-1, -1, -1)




const ENABLED: = false


static func _load() -> void :
	_read = true
	var b: = FileAccess.get_file_as_bytes("res://assets/world/diagonals.bin").to_int32_array()
	for v in b:
		_diagonals[v >> 1] = v & 1
	var f: = FileAccess.open("res://assets/wall_locs.json", FileAccess.READ)
	if f == null:
		return
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	for id in d:
		var rows: Array = d[id]
		var at: = {}
		for i in range(0, rows.size(), 4):
			var t: = Vector3i(int(rows[i]), int(rows[i + 1]), int(rows[i + 2]))
			at[t] = int(rows[i + 3])
			_any[t] = int(_any.get(t, 0)) | int(rows[i + 3])
		_sides[int(id)] = at



static func know(rows: Array) -> void :
	for row in rows:
		if int(row[4]) == 1 and int(row[5]) == 1:
			_pieces.get_or_add(Vector3i(int(row[0]), int(row[1]), int(row[2])), []).append(int(row[3]))



static func spawned(id: int, x: int, z: int, level: int, shape: int, angle: int) -> void :
	if not _read:
		_load()
	if shape > 3:
		return
	if not _sides.has(id):
		_sides[id] = {}
	var t: = Vector3i(x, z, level)
	_sides[id][t] = 1 << (angle & 3) | (0 if shape == 0 else 1 << ((angle + 1) & 3))
	_any[t] = int(_any.get(t, 0)) | int(_sides[id][t])



static func clear(player: Node, me: Vector2, x: int, z: int, w: = 1, l: = 1, id: = -1) -> bool:
	if not ENABLED or player == null:
		return true
	var from: = Vector2i(floori(me.x), floori( - me.y))
	var away: = maxi(maxi(x - from.x, 0), from.x - (x + w - 1)) + maxi(maxi(z - from.y, 0), from.y - (z + l - 1))
	if away == 0 or away > FAR:
		return true
	var level: int = player.level
	var now: = Time.get_ticks_msec()
	if now - _kept_at > KEEP_MS or _kept_tile != Vector3i(from.x, from.y, level):
		_kept.clear()
		_kept_at = now
		_kept_tile = Vector3i(from.x, from.y, level)
	var key: = [x, z, w, l, id]
	if not _kept.has(key):
		_kept[key] = _search(player, from, Vector2(me.x, - me.y), level, Rect2i(x, z, w, l), id, away)
	return _kept[key]


static func _search(player: Node, from: Vector2i, at_point: Vector2, level: int, thing: Rect2i, id: int, steps: int) -> bool:
	if not _read:
		_load()
	var ends: = {}
	var at_tile: Dictionary = _any if id == ANY else _sides.get(id, {})
	var sides: int = int(at_tile.get(Vector3i(thing.position.x, thing.position.y, level), 0))
	for d in 4:
		if sides & (1 << d):
			ends[thing.position + STEP[d]] = true
	if ends.has(from):
		return true
	var one: = id >= 0 and thing.size == Vector2i.ONE
	var seen: = {from: _half(from, level, at_point - Vector2(from))}
	var ring: Array[Vector2i] = [from]
	for _i in steps:
		var next: Array[Vector2i] = []
		for at in ring:
			for d in 4:
				var to: = at + STEP[d]
				if seen.has(to) or _walled(player, at, to, d, level):
					continue
				if _side(at, level, d) != seen[at] and _tall(player, at, level):
					continue
				if thing.has_point(to) or ends.has(to):
					return true
				if _solid(player, to, level) and not (one and id in _pieces.get(Vector3i(to.x, to.y, level), [])):
					continue
				seen[to] = _side(to, level, (d + 2) & 3)
				next.append(to)
		if next.is_empty():
			return false
		ring = next
	return false


static func _top(player: Node, t: Vector2i, level: int) -> float:
	return float(player.low_tops.at((t.x * 16384 + t.y) * 4 + level, INF))


static func _walled(player: Node, a: Vector2i, b: Vector2i, d: int, level: int) -> bool:
	if player.tile_flags(a.x, a.y) & OUT[d] == 0 and player.tile_flags(b.x, b.y) & INTO[d] == 0:
		return false
	return minf(_top(player, a, level), _top(player, b, level)) > LOW



static func _side(t: Vector2i, level: int, d: int) -> int:
	match int(_diagonals.get((t.x << 14 | t.y) << 2 | level, -1)):
		0:
			return 0 if d < 2 else 1
		1:
			return 0 if d == 0 or d == 3 else 1
	return 0


static func _half(t: Vector2i, level: int, f: Vector2) -> int:
	match int(_diagonals.get((t.x << 14 | t.y) << 2 | level, -1)):
		0:
			return 0 if f.y > f.x else 1
		1:
			return 0 if f.x + f.y < 1.0 else 1
	return 0


static func _tall(player: Node, t: Vector2i, level: int) -> bool:
	return player.tile_flags(t.x, t.y) & 16 != 0 and not player.map_blocked(t.x, t.y) and _top(player, t, level) > LOW


static func _solid(player: Node, t: Vector2i, level: int) -> bool:
	if player.tile_flags(t.x, t.y) & 16 == 0 or player.map_blocked(t.x, t.y):
		return false
	if _top(player, t, level) <= LOW:
		return false
	var shape: Variant = player._collision_shape(t.x, t.y)
	return shape == null or not bool(shape["free"])
