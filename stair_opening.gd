extends RefCounted

static var stair_ids: = {}
static var loaded: = false

static func load_data() -> void :
	if loaded:
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(preload("res://asset_path.gd").of("res://assets/climbs.json")))
	if data is Dictionary:
		for c: Dictionary in data.values():
			if String(c["n"]).to_lower().contains("stair"):
				stair_ids[int(c["id"])] = true
	loaded = true




static func placed(categories: Array, floor_height: float) -> Array:
	var out: = []
	for cat: Array in categories:
		var source: PackedVector3Array = cat[1]
		var normals: PackedVector3Array = cat[2]
		var colors: PackedColorArray = cat[3]
		var uvs: PackedVector2Array = cat[4]
		var pos: = PackedVector3Array()
		var nrm: = PackedVector3Array()
		var col: = PackedColorArray()
		var uv: = PackedVector2Array()
		for i in range(0, source.size(), 3):
			var a: = source[i]
			var b: = source[i + 1]
			var c: = source[i + 2]
			if is_cap(a, b, c, floor_height):
				continue
			for j in range(i, i + 3):
				pos.append(source[j])
				nrm.append(normals[j])
				col.append(colors[j])
				if not uvs.is_empty():
					uv.append(uvs[j])
		if not pos.is_empty():
			out.append([cat[0], pos, nrm, col, uv])
	return out

static func is_cap(a: Vector3, b: Vector3, c: Vector3, floor_height: float) -> bool:
	return maxf(a.y, maxf(b.y, c.y)) - minf(a.y, minf(b.y, c.y)) <= 0.01 and absf(a.y - floor_height) <= 0.05
