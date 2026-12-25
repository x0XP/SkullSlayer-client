extends RefCounted






const VARIANT: = 40
const TOP: = 60

var _seen: = {}
var _seen_data: = {}
var _sum: = {}
var _left: = 6000000


static func report(root: Node, top: = TOP) -> PackedStringArray:
	return new()._report(root, top)


func _report(root: Node, top: int) -> PackedStringArray:
	var scripts: = {}
	var nodes: Array = [root]
	var i: = 0
	while i < nodes.size():
		nodes.append_array((nodes[i] as Node).get_children(true))
		var s: Script = (nodes[i] as Node).get_script()
		while s != null:
			scripts[s] = true
			s = s.get_base_script()
		i += 1

	for f in ResourceLoader.list_directory("res://"):
		var path: = "res://" + f
		if f.ends_with(".gd") and ResourceLoader.has_cached(path):
			scripts[load(path)] = true
	for s: Script in scripts:
		for p in s.get_property_list():
			if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				_walk(s.get(p["name"]), "%s static %s" % [s.resource_path.get_file(), p["name"]], 0)
	for n in nodes:
		_object(n, "")
	var total: = 0
	for k in _sum:
		total += int(_sum[k])
	var keys: = _sum.keys()
	keys.sort_custom( func(a, b): return _sum[a] > _sum[b])
	var out: = PackedStringArray(["HEAP scripts hold %.0f MB of %.0f MB static memory; video %.0f MB (textures %.0f, buffers %.0f); %d nodes, %d objects, %d resources" % [
		total / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0, 
		nodes.size(), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)]])
	for k in keys.slice(0, top):
		out.append("HEAP %8.1f MB  %s" % [_sum[k] / 1048576.0, k])
	return out


func _add(owner: String, bytes: int) -> void :
	_sum[owner] = int(_sum.get(owner, 0)) + bytes



func _object(o: Object, owner: String) -> void :
	if o == null or not is_instance_valid(o) or _seen.has(o.get_instance_id()):
		return
	_seen[o.get_instance_id()] = true
	if o is Image:
		_add(owner, (o as Image).get_data_size())
		return
	if o is Script or o is Texture or o is Mesh or o is Material:
		return
	if o is AudioStreamWAV:
		_add(owner, (o as AudioStreamWAV).data.size())
		return
	var s: Script = o.get_script()
	if s == null:
		return
	var file: = s.resource_path.get_file()
	for p in o.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			_walk(o.get(p["name"]), "%s %s" % [file, p["name"]], 1)


func _walk(v: Variant, owner: String, depth: int) -> void :
	_left -= 1
	if _left < 0 or depth > 24:
		return
	match typeof(v):
		TYPE_OBJECT:
			if v is Node:
				return
			_object(v, owner)
		TYPE_STRING, TYPE_STRING_NAME:
			_add(owner, 16 + 4 * str(v).length())
		TYPE_ARRAY:
			var a: Array = v
			if a.is_empty() or _known(a):
				return
			_add(owner, 16 * a.size() + 32)
			for x in a:
				if typeof(x) >= TYPE_OBJECT or typeof(x) == TYPE_STRING:
					_walk(x, owner, depth + 1)
		TYPE_DICTIONARY:
			var d: Dictionary = v
			if d.is_empty() or _known(d):
				return
			_add(owner, 2 * VARIANT * d.size() + 64)
			for k in d:
				if typeof(k) == TYPE_STRING:
					_add(owner, 16 + 4 * (k as String).length())
				elif typeof(k) == TYPE_OBJECT:
					_walk(k, owner, depth + 1)
				var x: Variant = d[k]
				if typeof(x) >= TYPE_OBJECT or typeof(x) == TYPE_STRING:
					_walk(x, owner, depth + 1)
		TYPE_PACKED_BYTE_ARRAY:
			_add(owner, (v as PackedByteArray).size())
		TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_FLOAT32_ARRAY:
			_add(owner, 4 * v.size())
		TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_VECTOR2_ARRAY:
			_add(owner, 8 * v.size())
		TYPE_PACKED_VECTOR3_ARRAY:
			_add(owner, 12 * v.size())
		TYPE_PACKED_COLOR_ARRAY, TYPE_PACKED_VECTOR4_ARRAY:
			_add(owner, 16 * v.size())
		TYPE_PACKED_STRING_ARRAY:
			for x in v:
				_add(owner, 24 + 4 * (x as String).length())




func _known(c: Variant) -> bool:
	var first: Variant = null
	if c is Array:
		first = c[0]
	else:
		for k in c:
			first = k
			break
	var b: = [typeof(c), c.size(), first.get_instance_id() if typeof(first) == TYPE_OBJECT and first != null else (hash(first) if typeof(first) < TYPE_ARRAY else 0)]
	var bucket: Array = _seen_data.get_or_add(b, [])
	for x in bucket:
		if is_same(x, c):
			return true
	if bucket.size() < 400:
		bucket.append(c)
	return false
