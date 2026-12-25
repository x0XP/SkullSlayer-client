@tool
extends RefCounted






const C: = preload("res://world/wb_coords.gd")



static func brush_corners(level, centre: Vector2, radius: float, hardness: = 0.0) -> Array:
	var out: = []
	var c: Vector2i = level.corners()
	var r: = maxf(radius, 0.5)
	for cx in range(maxi(floori(centre.x - r), 0), mini(ceili(centre.x + r), c.x - 1) + 1):
		for cy in range(maxi(floori(centre.y - r), 0), mini(ceili(centre.y + r), c.y - 1) + 1):
			var d: = Vector2(cx, cy).distance_to(centre) / r
			if d > 1.0:
				continue
			var w: = 1.0 - d
			w = lerpf(w * w * (3.0 - 2.0 * w), 1.0, clampf(hardness, 0.0, 1.0))
			out.append([Vector2i(cx, cy), w])
	return out



static func raise(level, centre: Vector2, radius: float, amount: float, hardness: = 0.0) -> Array:
	var out: = []
	for e in brush_corners(level, centre, radius, hardness):
		var k: Vector2i = e[0]
		out.append([k.x, k.y, snappedf(level.corner_h(k.x, k.y) + amount * float(e[1]), 0.001)])
	return out



static func flatten(level, centre: Vector2, radius: float, target: float, hardness: = 1.0) -> Array:
	var out: = []
	for e in brush_corners(level, centre, radius, hardness):
		var k: Vector2i = e[0]
		out.append([k.x, k.y, snappedf(lerpf(level.corner_h(k.x, k.y), target, float(e[1])), 0.001)])
	return out



static func smooth(level, centre: Vector2, radius: float, strength: = 0.5) -> Array:
	var out: = []
	for e in brush_corners(level, centre, radius, 0.0):
		var k: Vector2i = e[0]
		var s: = 0.0
		var n: = 0
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = k + d
			if q.x >= 0 and q.y >= 0 and q.x < level.corners().x and q.y < level.corners().y:
				s += level.corner_h(q.x, q.y)
				n += 1
		var avg: = s / maxi(n, 1)
		out.append([k.x, k.y, snappedf(lerpf(level.corner_h(k.x, k.y), avg, clampf(strength, 0.0, 1.0) * float(e[1])), 0.001)])
	return out




static func slope(level, a: Vector2i, b: Vector2i, width: int) -> Array:
	var ha: float = level.corner_h(a.x, a.y)
	var hb: float = level.corner_h(b.x, b.y)
	var d: = Vector2(b - a)
	var ln: = d.length()
	if ln < 0.5:
		return []
	var u: = d / ln
	var side: = Vector2( - u.y, u.x)
	var half: = maxf(width, 1) * 0.5
	var out: = {}
	var c: Vector2i = level.corners()
	var lo: = Vector2i(mini(a.x, b.x) - ceili(half) - 1, mini(a.y, b.y) - ceili(half) - 1)
	var hi: = Vector2i(maxi(a.x, b.x) + ceili(half) + 1, maxi(a.y, b.y) + ceili(half) + 1)
	for cx in range(maxi(lo.x, 0), mini(hi.x, c.x - 1) + 1):
		for cy in range(maxi(lo.y, 0), mini(hi.y, c.y - 1) + 1):
			var p: = Vector2(cx, cy) - Vector2(a)
			var along: = p.dot(u)
			var across: = absf(p.dot(side))
			if along < -0.01 or along > ln + 0.01 or across > half + 0.01:
				continue
			out[Vector2i(cx, cy)] = snappedf(lerpf(ha, hb, clampf(along / ln, 0.0, 1.0)), 0.001)
	var res: = []
	for k in out:
		res.append([k.x, k.y, out[k]])
	return res



static func paint_ground(level, centre: Vector2, radius: float, value: int) -> Array:
	var out: = []
	var t: Vector2i = level.tiles()
	var r: = maxf(radius, 0.5)
	for x in range(maxi(floori(centre.x - r), 0), mini(ceili(centre.x + r), t.x)):
		for y in range(maxi(floori(centre.y - r), 0), mini(ceili(centre.y + r), t.y)):
			if Vector2(x + 0.5, y + 0.5).distance_to(centre) <= r and level.ground_at(Vector2i(x, y)) != value:
				out.append([x, y, value])
	return out




static func scatter_tiles(level, centre: Vector2, radius: float, density: float, seed_: int) -> Array:
	var rng: = RandomNumberGenerator.new()
	rng.seed = seed_
	var out: = []
	var t: Vector2i = level.tiles()
	var r: = maxf(radius, 0.5)
	for x in range(maxi(floori(centre.x - r), 0), mini(ceili(centre.x + r), t.x)):
		for y in range(maxi(floori(centre.y - r), 0), mini(ceili(centre.y + r), t.y)):
			if Vector2(x + 0.5, y + 0.5).distance_to(centre) <= r and rng.randf() < density:
				out.append(Vector2i(x, y))
	return out
