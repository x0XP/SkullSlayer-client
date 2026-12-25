extends RefCounted



static func find(mesh: ArrayMesh) -> Vector3:
	var faces: = []
	var levels: = {}
	var red_levels: = {}
	for surface in mesh.get_surface_count():
		var arrays: = mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		for i in range(0, vertices.size() - 2, 3):
			var a: = vertices[i]
			var b: = vertices[i + 1]
			var c: = vertices[i + 2]
			var cross: = (b - a).cross(c - a)
			var up: = (normals[i] + normals[i + 1] + normals[i + 2]).normalized().y if normals.size() == vertices.size() else absf(cross.normalized().y)
			var area: = cross.length() * 0.5 if up >= 0.9 else 0.0
			var centre: = (a + b + c) / 3.0
			var bucket: = roundi(centre.y * 32)
			var red: = false
			if not colours.is_empty():
				var col: = colours[i]
				red = (col.h <= 2.0 / 64 or col.h >= 62.0 / 64) and col.s >= 4.0 / 7
			faces.append({"a": a, "b": b, "c": c, "at": centre, "area": area, "bucket": bucket, "red": red})
			if area > 0:
				levels[bucket] = float(levels.get(bucket, 0)) + area
				if red: red_levels[bucket] = float(red_levels.get(bucket, 0)) + area
	if faces.is_empty(): return Vector3.INF
	if not red_levels.is_empty(): return _hob(faces, red_levels)
	var largest: = 0.0
	for area in levels.values(): largest = maxf(largest, float(area))
	if largest < 1000.0 / (128 * 128):
		var low: = Vector3.INF
		var high: = - Vector3.INF
		for f in faces:
			for v in [f.a, f.b, f.c]:
				low = low.min(v)
				high = high.max(v)
		return Vector3((low.x + high.x) / 2, low.y + 20.0 / 128, (low.z + high.z) / 2)
	var top: = -2147483648
	for key in levels:
		if float(levels[key]) >= largest / 4: top = maxi(top, int(key))
	var total: = 0.0
	var point: = Vector3.ZERO
	for f in faces:
		if int(f.bucket) == top:
			total += float(f.area)
			point += (f.at as Vector3) * float(f.area)
	point /= total
	point.y = top / 32.0 + 8.0 / 128
	return point

static func _hob(faces: Array, levels: Dictionary) -> Vector3:
	var bucket: = 0
	var largest: = 0.0
	for key in levels:
		if float(levels[key]) > largest:
			largest = float(levels[key])
			bucket = int(key)
	var total: = 0.0
	var point: = Vector3.ZERO
	var low: = Vector3.INF
	var high: = - Vector3.INF
	for f in faces:
		if not f.red or abs(int(f.bucket) - bucket) > 1 or float(f.area) <= 0: continue
		total += float(f.area)
		point += (f.at as Vector3) * float(f.area)
		for v in [f.a, f.b, f.c]:
			low = low.min(v)
			high = high.max(v)
	point /= total
	var on_total: = 0.0
	var on_point: = Vector3.ZERO
	var top: = point.y
	var occupied: = []
	for f in faces:
		var at: Vector3 = f.at
		if at.x < low.x or at.x > high.x or at.z < low.z or at.z > high.z: continue
		var face_top: = maxf(f.a.y, maxf(f.b.y, f.c.y))
		if face_top > point.y + 2.0 / 128: top = maxf(top, face_top)
		if face_top > point.y + 8.0 / 128: occupied.append(f)
		if minf(f.a.y, minf(f.b.y, f.c.y)) > point.y + 2.0 / 128:
			on_total += float(f.area)
			on_point += at * float(f.area)

	if not occupied.is_empty() and top - point.y > 0.3:
		var best: = - INF
		var chosen: = point
		for x in range(int(ceil((high.x - low.x) * 32)) + 1):
			for z in range(int(ceil((high.z - low.z) * 32)) + 1):
				var candidate: = Vector3(low.x + x / 32.0, point.y + 4.0 / 128, low.z + z / 32.0)
				var nearest: = INF
				for f in occupied:
					var lo: = (f.a as Vector3).min(f.b).min(f.c)
					var hi: = (f.a as Vector3).max(f.b).max(f.c)
					nearest = minf(nearest, Vector2(maxf(lo.x - candidate.x, maxf(0, candidate.x - hi.x)), maxf(lo.z - candidate.z, maxf(0, candidate.z - hi.z))).length())
				var edge: = minf(minf(candidate.x - low.x, high.x - candidate.x), minf(candidate.z - low.z, high.z - candidate.z))
				var score: = minf(nearest, edge + 8.0 / 128)
				if score > best:
					best = score
					chosen = candidate
		if best > 0: return chosen
	if on_total > 0:
		on_point /= on_total
		point.x = on_point.x
		point.z = on_point.z
	point.y = maxf(point.y + 4.0 / 128, top)
	return point
