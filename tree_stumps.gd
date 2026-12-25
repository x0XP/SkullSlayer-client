extends RefCounted






const TOPS: = {"Tree": 0.156, "Evergreen tree": 0.156, "Dead tree": 0.727, "Dying tree": 0.266, "Oak tree": 0.5, "Willow tree": 0.25, 
	"Yew tree": 0.406, "Maple tree": 0.312, "Magic tree": 0.391, "Teak tree": 0.398, "Mahogany tree": 0.586, "Burnt tree": 0.453}
const STEP: = 0.35

static var _laid: = {}


static func set_down(p: Node, key: String, tree_name: String, down: bool) -> void :
	if not down:
		for k in _laid.get(key, []):
			p.shape_tiles.drop(k)
		_laid.erase(key)
		return
	if _laid.has(key) or not TOPS.has(tree_name) or not key.ends_with(",0"):
		return
	var x: = int(key.get_slice(",", 0))
	var z: = int(key.get_slice(",", 1))

	var best: = Vector2i.ZERO
	var most: = 3
	for w in range(1, 4):
		for l in range(1, 4):
			var n: = 0
			for tx in range(x - 1, x + w + 1):
				for tz in range(z - 1, z + l + 1):
					var sh: Variant = p.shape_tiles.at((tx * 16384 + tz) * 4)
					if sh == null:
						continue
					var ws: PackedFloat32Array = sh["w"]
					for i in range(0, ws.size(), 8):
						if _trunk(ws, i, x + w / 2.0, z + l / 2.0, maxf(w, l) / 2.0):
							n += 1
			if n > most:
				most = n
				best = Vector2i(w, l)
	if best == Vector2i.ZERO:
		return
	var cx: = x + best.x / 2.0
	var cz: = z + best.y / 2.0
	var x1: = x + best.x
	var z1: = z + best.y
	var ground: = maxf(maxf(p.height_at(x, z, 0), p.height_at(x1, z, 0)), maxf(p.height_at(x, z1, 0), p.height_at(x1, z1, 0)))
	var top: float = ground + maxf(float(TOPS[tree_name]), STEP)

	var half: = 0.0
	for tx in range(x - 1, x1 + 1):
		for tz in range(z - 1, z1 + 1):
			var sh: Variant = p.shape_tiles.at((tx * 16384 + tz) * 4)
			if sh == null or bool(sh.get("native", false)):
				continue
			var w0: PackedFloat32Array = sh["w"]
			for i in range(0, w0.size(), 8):
				if _trunk(w0, i, cx, cz, maxf(best.x, best.y) / 2.0):
					half = maxf(half, maxf(maxf(absf(w0[i] - cx), absf(w0[i + 2] - cx)), maxf(absf(w0[i + 1] - cz), absf(w0[i + 3] - cz))))
	var lid: = PackedFloat32Array([cx - half, cz - half, top, cx + half, cz - half, top, cx + half, cz + half, top, 
		cx - half, cz - half, top, cx + half, cz + half, top, cx - half, cz + half, top])
	var keys: = []
	for tx in range(x - 1, x1 + 1):
		for tz in range(z - 1, z1 + 1):
			var k: = (tx * 16384 + tz) * 4
			var sh: Variant = p.shape_tiles.at(k)
			if sh == null or bool(sh.get("native", false)):
				continue
			var ws: PackedFloat32Array = (sh["w"] as PackedFloat32Array).duplicate()
			var hit: = false
			for i in range(0, ws.size(), 8):
				if _trunk(ws, i, cx, cz, maxf(best.x, best.y) / 2.0):
					ws[i + 5] = top
					hit = true
			var ts: = PackedFloat32Array()
			var t: PackedFloat32Array = sh["t"]
			for i in range(0, t.size(), 9):
				var mx: = (t[i] + t[i + 3] + t[i + 6]) / 3.0
				var mz: = (t[i + 1] + t[i + 4] + t[i + 7]) / 3.0
				if mx > x and mx < x1 and mz > z and mz < z1:
					hit = true
					continue
				ts.append_array(t.slice(i, i + 9))
			if hit and cx - half < tx + 1 and cx + half > tx and cz - half < tz + 1 and cz + half > tz:
				ts.append_array(lid)
			if hit:
				p.shape_tiles.put(k, {"free": sh["free"], "w": ws, "t": ts, "native": false})
				keys.append(k)
	if not keys.is_empty():
		_laid[key] = keys



static func _trunk(w: PackedFloat32Array, i: int, cx: float, cz: float, radius: float) -> bool:
	if w[i + 4] > -50.0:
		return false
	var mx: = (w[i] + w[i + 2]) / 2.0 - cx
	var mz: = (w[i + 1] + w[i + 3]) / 2.0 - cz
	return mx * w[i + 6] + mz * w[i + 7] > 0.0 and absf(mx * w[i + 7] - mz * w[i + 6]) < 0.01 and Vector2(mx, mz).length() < radius
