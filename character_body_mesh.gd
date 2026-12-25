extends RefCounted

static var enabled: = true
static var merge_visible: = true
static var cache: = {}
const LIMIT: = 256

static func source(mesh: ArrayMesh) -> ArrayMesh:
	return mesh.get_meta("body_surface_source", mesh)

static func visible_mesh(mesh: ArrayMesh, hidden: Array) -> ArrayMesh:
	var original: = source(mesh)
	if not enabled or original.get_blend_shape_count() > 0: return original
	var parts: Dictionary = original.get_meta("parts", {})
	var omitted: Array[int] = []
	for part in hidden:
		if parts.has(part) and int(parts[part]) not in omitted: omitted.append(int(parts[part]))

	if not parts.has("torso") and not parts.has("legs"): return original
	if omitted.is_empty() and not merge_visible: return original
	omitted.sort()
	var key: = [original, omitted, merge_visible]
	if cache.has(key): return cache[key]
	var result: = ArrayMesh.new()
	for meta in original.get_meta_list(): result.set_meta(meta, original.get_meta(meta))
	result.custom_aabb = original.custom_aabb
	var groups: = {}
	var old_to_new: = {}
	for surface in original.get_surface_count():
		if surface in omitted: continue
		var material: Material = original.surface_get_material(surface)
		var format: = original.surface_get_format(surface)
		var signature: Array = [surface]

		if merge_visible and surface != int(parts.get("head", -1)) and material is ShaderMaterial and material.next_pass == null and not (format & (Mesh.ARRAY_FORMAT_BONES | Mesh.ARRAY_FORMAT_WEIGHTS | Mesh.ARRAY_FORMAT_CUSTOM0 | Mesh.ARRAY_FORMAT_CUSTOM1)):
			signature = [material.shader, format]
			for uniform in material.shader.get_shader_uniform_list():
				signature.append(material.get_shader_parameter(uniform.name))
		if not groups.has(signature): groups[signature] = []
		groups[signature].append(surface)
	for surfaces in groups.values():
		var first: int = surfaces[0]
		var arrays: Array = original.surface_get_arrays(first)
		for i in range(1, surfaces.size()):
			var next: Array = original.surface_get_arrays(surfaces[i])
			var offset: int = arrays[Mesh.ARRAY_VERTEX].size()
			var indices: PackedInt32Array = next[Mesh.ARRAY_INDEX]
			for index in indices: arrays[Mesh.ARRAY_INDEX].append(index + offset)
			for attribute in Mesh.ARRAY_MAX:
				if attribute != Mesh.ARRAY_INDEX and arrays[attribute] != null:
					arrays[attribute].append_array(next[attribute])
		var index: = result.get_surface_count()
		result.add_surface_from_arrays(original.surface_get_primitive_type(first), arrays, [], {}, original.surface_get_format(first) & ~ Mesh.ARRAY_FORMAT_INDEX)
		result.surface_set_material(index, original.surface_get_material(first))
		for old in surfaces: old_to_new[old] = index
	var remapped: = {}
	for part in parts:
		var old: int = parts[part]
		if old in omitted: continue
		remapped[part] = old_to_new[old]
	result.set_meta("parts", remapped)
	result.set_meta("body_surface_source", original)
	if cache.size() >= LIMIT: cache.erase(cache.keys()[0])
	cache[key] = result
	return result
