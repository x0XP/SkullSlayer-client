extends RefCounted






const SwimWater: = preload("res://swimming.gd")
const DIRS: = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
const REACH: = 70
const MAX_NODES: = 14000
const ARRIVE: = 0.4
const STUCK_MS: = 1500

var player
var path: Array[Vector2] = []
var goal: = Vector2(-1, -1)
var _last: = Vector2.ZERO
var _moved_at: = 0
var _searching: = false
var _search_steps: = {}
var _search_centres: = {}


func active() -> bool:
	return not path.is_empty()


func cancel() -> void :
	path.clear()



func go(east: float, north: float) -> bool:
	if player.sky != null:
		return false
	var start: = Vector2i(floori(player.pos.x), floori( - player.pos.y))
	var target: = Vector2i(floori(east), floori(north))
	var route: = _search(start, target)
	if route.is_empty():
		path.clear()
		return false
	path = route
	goal = Vector2(east, north)
	_last = Vector2(player.pos.x, - player.pos.y)
	_moved_at = Time.get_ticks_msec()
	return true



func steer(cam_yaw: float) -> Vector2:
	if path.is_empty():
		return Vector2.ZERO
	var me: = Vector2(player.pos.x, - player.pos.y)
	while not path.is_empty() and me.distance_to(path[0]) < ARRIVE:
		path.remove_at(0)
	var skipped: = 0
	while path.size() > 1 and skipped < 8 and _clear(me, path[1]):
		path.remove_at(0)
		skipped += 1
	if path.is_empty():
		return Vector2.ZERO
	var now: = Time.get_ticks_msec()
	if me.distance_to(_last) > 0.25:
		_last = me
		_moved_at = now
	elif now - _moved_at > STUCK_MS:
		path.clear()
		return Vector2.ZERO
	var d: = (path[0] - me).normalized()
	var forward: = Vector2( - sin(cam_yaw), cos(cam_yaw))
	var right: = Vector2(cos(cam_yaw), sin(cam_yaw))
	return Vector2(d.dot(right), d.dot(forward))



func _clear(a: Vector2, b: Vector2, sight: = false) -> bool:
	var n: = maxi(1, int(ceil(a.distance_to(b) / 0.4)))
	var prev: = a
	for i in range(1, n + 1):
		var p: = a.lerp(b, float(i) / n)
		if _blocked(prev, p, sight):
			return false

		if not sight and player._resolve(p.x, p.y).distance_to(p) > 0.01:
			return false
		prev = p
	return true



func _free(t: Vector2i) -> bool:
	var sh: Variant = player._collision_shape(t.x, t.y)
	return sh != null and bool(sh["free"])



func _blocked(a: Vector2, b: Vector2, sight: = false) -> bool:
	var ta: = Vector2i(floori(a.x), floori(a.y))
	var tb: = Vector2i(floori(b.x), floori(b.y))
	if ta == tb:
		return false

	if not sight and not player.swimming and SwimWater.water(tb.x, tb.y, player.level):
		return true
	var fa: int = 0 if _free(ta) else player.tile_flags(ta.x, ta.y)
	var fb: int = 0 if _free(tb) else player.tile_flags(tb.x, tb.y)
	if fb & 16 and not (sight and player.map_blocked(tb.x, tb.y)):
		return true

	if tb.x > ta.x and (fa & 2 or fb & 8): return true
	if tb.x < ta.x and (fa & 8 or fb & 2): return true
	if tb.y > ta.y and (fa & 1 or fb & 4): return true
	if tb.y < ta.y and (fa & 4 or fb & 1): return true
	return false


func _centre(t: Vector2i) -> Vector2:
	return Vector2(t.x + 0.5, t.y + 0.5)



func _centre_clear(t: Vector2i) -> bool:
	if _searching and _search_centres.has(t):
		return _search_centres[t]
	var result: = _centre_probe(t)
	if _searching:
		_search_centres[t] = result
	return result


func _centre_probe(t: Vector2i) -> bool:
	var sh: Variant = player._collision_shape(t.x, t.y)
	if sh == null:
		return true
	var w: PackedFloat32Array = sh["w"]
	var c: = _centre(t)
	if sh.get("native", false):
		return player._resolve(c.x, c.y).distance_to(c) <= 0.01
	for i in range(0, w.size(), 8):
		if w[i + 5] - w[i + 4] < 1.0:
			continue
		var a: = Vector2(w[i], w[i + 1])
		var p: = Geometry2D.get_closest_point_to_segment(c, a, Vector2(w[i + 2], w[i + 3]))
		if p.distance_to(c) < player.RADIUS:
			return false
	return true


func _step_ok(a: Vector2i, b: Vector2i) -> bool:
	var key: = Vector4i(a.x, a.y, b.x, b.y)
	if _searching and _search_steps.has(key):
		return _search_steps[key]
	var result: = _step_probe(a, b)
	if _searching:
		_search_steps[key] = result
	return result


func _step_probe(a: Vector2i, b: Vector2i) -> bool:
	if not _centre_clear(b):
		return false
	var sa: Variant = player._collision_shape(a.x, a.y)
	var sb: Variant = player._collision_shape(b.x, b.y)
	if (sa != null and sa.get("native", false)) or (sb != null and sb.get("native", false)):
		if not _clear(_centre(a), _centre(b)):
			return false
	if absi(a.x - b.x) + absi(a.y - b.y) == 1:
		return not _blocked(_centre(a), _centre(b))
	var h: = Vector2i(b.x, a.y)
	var v: = Vector2i(a.x, b.y)
	return _step_ok(a, h) and _step_ok(a, v) and _step_ok(h, b) and _step_ok(v, b)


static func _octile(a: Vector2i, b: Vector2i) -> float:
	var dx: = absi(a.x - b.x)
	var dy: = absi(a.y - b.y)
	return float(maxi(dx, dy)) + 0.414 * float(mini(dx, dy))



func _search(start: Vector2i, target: Vector2i) -> Array[Vector2]:


	_search_steps.clear()
	_search_centres.clear()
	_searching = true
	var result: = _search_run(start, target)
	_searching = false
	_search_steps.clear()
	_search_centres.clear()
	return result


func _search_run(start: Vector2i, target: Vector2i) -> Array[Vector2]:
	if start == target:
		return []
	var g: = {start: 0.0}
	var from: = {}
	var closed: = {}
	var heap: Array = [[_octile(start, target), start]]
	var best: = start
	var best_h: = _octile(start, target)
	var expanded: = 0
	while not heap.is_empty() and expanded < MAX_NODES:
		var cur: Vector2i = _pop(heap)
		if closed.has(cur):
			continue
		closed[cur] = true
		expanded += 1
		var h: = _octile(cur, target)
		if h < best_h:
			best_h = h
			best = cur
		if cur == target:
			break
		for d in DIRS:
			var nxt: Vector2i = cur + d
			if closed.has(nxt) or absi(nxt.x - start.x) > REACH or absi(nxt.y - start.y) > REACH:
				continue
			if not _step_ok(cur, nxt):
				continue
			var cost: float = g[cur] + (1.0 if d.x == 0 or d.y == 0 else 1.414)
			if not g.has(nxt) or cost < g[nxt]:
				g[nxt] = cost
				from[nxt] = cur
				_push(heap, [cost + _octile(nxt, target), nxt])
	if best == start:
		return []
	var out: Array[Vector2] = []
	var t: = best
	while t != start:
		out.push_front(_centre(t))
		t = from[t]
	return out


static func _push(heap: Array, item: Array) -> void :
	heap.append(item)
	var i: = heap.size() - 1
	while i > 0:
		var p: = (i - 1) / 2
		if heap[p][0] <= heap[i][0]:
			break
		var tmp = heap[p]
		heap[p] = heap[i]
		heap[i] = tmp
		i = p


static func _pop(heap: Array) -> Vector2i:
	var top: Vector2i = heap[0][1]
	var last = heap.pop_back()
	if not heap.is_empty():
		heap[0] = last
		var i: = 0
		while true:
			var l: = 2 * i + 1
			var r: = l + 1
			var m: = i
			if l < heap.size() and heap[l][0] < heap[m][0]:
				m = l
			if r < heap.size() and heap[r][0] < heap[m][0]:
				m = r
			if m == i:
				break
			var tmp = heap[m]
			heap[m] = heap[i]
			heap[i] = tmp
			i = m
	return top
