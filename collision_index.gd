extends RefCounted

const CACHE_LIMIT: = 8

static func walls(shape: Dictionary, feet: float) -> Array:
	var w: PackedFloat32Array = shape["w"]
	if w.is_empty():
		return []
	var band: = floori(feet * 2.0)


	if not shape.has("wall_bands"):
		shape["wall_bands"] = {}
	var cache: Dictionary = shape["wall_bands"]
	if not cache.has(band):
		var refs: Dictionary = shape.get("wall_refs", {})
		var candidates: = []
		for i in range(0, w.size(), 8):
			if w[i + 5] > band * 0.5 + 0.3 and w[i + 4] < (band + 1) * 0.5 + 1.75:
				if not refs.has(i):
					refs[i] = [w[i], w[i + 1], w[i + 2], w[i + 3], w[i + 4], w[i + 5], w[i + 6], w[i + 7]]
				candidates.append(refs[i])
		shape["wall_refs"] = refs
		if cache.size() >= CACHE_LIMIT:
			cache.erase(cache.keys()[0])
		cache[band] = candidates
	return cache[band]

static func tops(shape: Dictionary, east: float, north: float) -> PackedInt32Array:
	var t: PackedFloat32Array = shape["t"]
	if t.is_empty():
		return PackedInt32Array()
	var cell: = Vector2i(floori(east * 4.0), floori(north * 4.0))
	if not shape.has("top_cells"):
		shape["top_cells"] = {}
	var cache: Dictionary = shape["top_cells"]
	if not cache.has(cell):
		var candidates: = PackedInt32Array()
		for i in range(0, t.size(), 9):
			var x0: = minf(t[i], minf(t[i + 3], t[i + 6]))
			var x1: = maxf(t[i], maxf(t[i + 3], t[i + 6]))
			var z0: = minf(t[i + 1], minf(t[i + 4], t[i + 7]))
			var z1: = maxf(t[i + 1], maxf(t[i + 4], t[i + 7]))
			var ex: = (x1 - x0) * 0.04 + 1e-06
			var ez: = (z1 - z0) * 0.04 + 1e-06
			if x1 + ex >= cell.x * 0.25 and x0 - ex <= (cell.x + 1) * 0.25 and z1 + ez >= cell.y * 0.25 and z0 - ez <= (cell.y + 1) * 0.25:
				candidates.append(i)
		if cache.size() >= CACHE_LIMIT:
			cache.erase(cache.keys()[0])
		cache[cell] = candidates
	return cache[cell]
