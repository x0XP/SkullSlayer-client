extends Node3D


const MIN_LOD_TRIANGLES: = 256
const SHADOW_NEAR: = 36.0
const SHADOW_FAR: = 44.0
static var exact_indexing: = false
static var mesh_jobs: = false
static var enabled: = true
var _rows: Array = []
var _wait: = 0.0


static func lod_mesh(src: ArrayMesh) -> ArrayMesh:
	if src.get_blend_shape_count() > 0:
		return src
	var count: = 0
	for s in src.get_surface_count():
		var flags: = src.surface_get_format(s)
		if flags & (Mesh.ARRAY_FORMAT_BONES | Mesh.ARRAY_FORMAT_WEIGHTS | Mesh.ARRAY_FORMAT_CUSTOM0 | Mesh.ARRAY_FORMAT_CUSTOM1):
			return src
		if src.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			return src
		count += maxi(src.surface_get_array_index_len(s), src.surface_get_array_len(s)) / 3
	if count < MIN_LOD_TRIANGLES:
		return src
	var im: = ImporterMesh.new()
	for s in src.get_surface_count():
		var arrays: Array
		if src.surface_get_array_index_len(s) > 0:
			arrays = src.surface_get_arrays(s)
		else:
			var st: = SurfaceTool.new()
			st.create_from(src, s)
			st.index()
			arrays = st.commit_to_arrays()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, src.surface_get_material(s), src.surface_get_name(s), src.surface_get_format(s))
	im.generate_lods(25.0, 60.0, [])
	var levels: = 0
	for s in im.get_surface_count():
		levels += im.get_surface_lod_count(s)
	if levels == 0:
		return src
	var result: = im.get_mesh()
	for key in src.get_meta_list():
		result.set_meta(key, src.get_meta(key))
	result.set_meta("scenery_lod_levels", levels)
	return result


static func indexed_mesh(src: ArrayMesh) -> ArrayMesh:
	if src.get_blend_shape_count() > 0: return src
	var surfaces: Array = src.get("_surfaces")
	var saved: = 0
	for surface in src.get_surface_count():
		var format: = src.surface_get_format(surface)
		if src.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES or format & (Mesh.ARRAY_FORMAT_BONES | Mesh.ARRAY_FORMAT_WEIGHTS | Mesh.ARRAY_FORMAT_CUSTOM0 | Mesh.ARRAY_FORMAT_CUSTOM1 | Mesh.ARRAY_FORMAT_CUSTOM2 | Mesh.ARRAY_FORMAT_CUSTOM3): return src
		if src.surface_get_array_index_len(surface) > 0: return src
		var tool: = SurfaceTool.new()
		tool.create_from(src, surface)
		tool.index()
		var arrays: = tool.commit_to_arrays()
		var count: = src.surface_get_array_len(surface)
		var representatives: = PackedInt32Array()
		representatives.resize(arrays[Mesh.ARRAY_VERTEX].size())
		representatives.fill(-1)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for corner in indices.size():
			var key: int = indices[corner]
			if representatives[key] < 0: representatives[key] = corner
		var unique_count: = representatives.size()
		saved += count - unique_count
		var data: Dictionary = surfaces[surface]
		var vertex_stride: = RenderingServer.mesh_surface_get_format_vertex_stride(format, count)
		var normal_stride: = RenderingServer.mesh_surface_get_format_normal_tangent_stride(format, count)
		var attribute_stride: = RenderingServer.mesh_surface_get_format_attribute_stride(format, count)
		var original_vertices: PackedByteArray = data["vertex_data"]
		var original_attributes: PackedByteArray = data.get("attribute_data", PackedByteArray())
		if original_vertices.size() != count * (vertex_stride + normal_stride) or original_attributes.size() != count * attribute_stride: return src
		var positions: = _gather(original_vertices.slice(0, count * vertex_stride), vertex_stride, representatives)
		if normal_stride > 0: positions.append_array(_gather(original_vertices.slice(count * vertex_stride), normal_stride, representatives))
		var attributes: PackedByteArray = _gather(original_attributes, attribute_stride, representatives) if attribute_stride > 0 else PackedByteArray()
		surfaces[surface]["vertex_data"] = positions
		surfaces[surface]["vertex_count"] = unique_count
		if attribute_stride > 0: surfaces[surface]["attribute_data"] = attributes
		var bytes: = indices.to_byte_array()
		if unique_count <= 65536:
			bytes.resize(indices.size() * 2)
			for corner in indices.size(): bytes.encode_u16(corner * 2, indices[corner])
		surfaces[surface]["format"] = format | Mesh.ARRAY_FORMAT_INDEX
		surfaces[surface]["index_count"] = indices.size()
		surfaces[surface]["index_data"] = bytes
	if saved <= 0: return src

	var result: = ArrayMesh.new()
	result.set("_surfaces", surfaces)
	for key in src.get_meta_list(): result.set_meta(key, src.get_meta(key))
	result.custom_aabb = src.custom_aabb
	result.set_meta("exact_index_vertices_saved", saved)
	return result


static func _gather(bytes: PackedByteArray, stride: int, rows: PackedInt32Array) -> PackedByteArray:
	var n: = rows.size()
	if stride % 8 == 0:
		var w: = stride / 8
		var src: = bytes.to_int64_array()
		var out: = PackedInt64Array()
		out.resize(n * w)
		if w == 1:
			for i in n: out[i] = src[rows[i]]
		else:
			for i in n:
				for k in w: out[i * w + k] = src[rows[i] * w + k]
		return out.to_byte_array()
	if stride % 4 == 0:
		var w: = stride / 4
		var src: = bytes.to_int32_array()
		var out: = PackedInt32Array()
		out.resize(n * w)
		if w == 1:
			for i in n: out[i] = src[rows[i]]
		else:
			for i in n:
				for k in w: out[i * w + k] = src[rows[i] * w + k]
		return out.to_byte_array()
	var out: = PackedByteArray()
	for row in rows: out.append_array(bytes.slice(row * stride, (row + 1) * stride))
	return out



static func _mesh_later(mi: MeshInstance3D, make: Callable) -> void :
	var source: ArrayMesh = mi.mesh
	var ref: WeakRef = weakref(mi)
	var job: = func() -> void :
		var done: ArrayMesh = make.call(source)
		if done != source: _swap_indexed.call_deferred(ref, source, done)
	WorkerThreadPool.add_task(job, false, "Scenery mesh")

static func _swap_indexed(ref: WeakRef, source: ArrayMesh, done: ArrayMesh) -> void :
	var mi = ref.get_ref()
	if mi != null and mi.mesh == source: mi.mesh = done



static func wall_occluder(mesh: Mesh, world_scale: = 1.0, cache_marks: = false, surfaces: Array = []) -> ArrayOccluder3D:
	var points: = PackedVector3Array()
	var indices: = PackedInt32Array()
	var area: = 0.0
	for s in mesh.get_surface_count():
		if ( not surfaces.is_empty() and s not in surfaces) or mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var a: = mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var colors: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var n: = ix.size() if not ix.is_empty() else v.size()
		if cache_marks and colors.is_empty() or normals.is_empty():
			continue
		var indexed: = not ix.is_empty()
		var min_area: = 0.25 if cache_marks else 1.0
		var inset: = 0.03 / maxf(world_scale, 0.001)

		for t in range(0, n - 2, 3):
			var i0: int = ix[t] if indexed else t
			var i1: int = ix[t + 1] if indexed else t + 1
			var i2: int = ix[t + 2] if indexed else t + 2
			if cache_marks and (colors[i0].a < 0.99 or colors[i1].a < 0.99 or colors[i2].a < 0.99):
				continue
			var p: Vector3 = v[i0]
			var q: Vector3 = v[i1]
			var r: Vector3 = v[i2]
			var cross: = (q - p).cross(r - p)
			var face_area: = cross.length() * 0.5 * world_scale * world_scale
			if face_area < min_area:
				continue
			var cn: = cross.normalized()
			if absf(cn.y) > 0.05:
				continue
			if absf(normals[i0].normalized().dot(cn)) < 0.995 or absf(normals[i1].normalized().dot(cn)) < 0.995 or absf(normals[i2].normalized().dot(cn)) < 0.995:
				continue
			var c: = (p + q + r) / 3.0
			var start: = points.size()
			points.append(p.move_toward(c, inset))
			points.append(q.move_toward(c, inset))
			points.append(r.move_toward(c, inset))
			indices.append(start)
			indices.append(start + 1)
			indices.append(start + 2)
			area += face_area
	if area < 8.0:
		return null
	var out: = ArrayOccluder3D.new()
	out.set_arrays(points, indices)
	return out


static func prepare_world(roots: Dictionary, later: = false) -> void :
	preload("res://detailed_tree_cull.gd").prepare(roots)
	preload("res://world_impostors.gd").prepare(roots)
	if not enabled:
		return
	for floor_id in roots:
		for mi in roots[floor_id].find_children("*", "MeshInstance3D", true, false):
			var nm: = str(mi.name)
			if not (nm.begins_with("objects_") or nm.begins_with("objtex_")) or not mi.mesh is ArrayMesh:
				continue
			var shape: ArrayOccluder3D
			if int(floor_id) == 0 and nm.begins_with("objects_"):
				shape = wall_occluder(mi.mesh, 1.0, true)
			if shape != null:
				mi.set_meta("wall_occluder", shape)
				if not exact_indexing or OS.has_feature("web"): pass
				elif later: _mesh_later(mi, indexed_mesh)
				else: mi.mesh = indexed_mesh(mi.mesh)
			elif later and mesh_jobs and not OS.has_feature("web"):
				_mesh_later(mi, lod_mesh)
			else:
				mi.mesh = lod_mesh(mi.mesh)

static func attach_world(root_node: Node3D) -> void :
	preload("res://detailed_tree_cull.gd").attach(root_node)
	preload("res://world_impostors.gd").attach(root_node)
	if not enabled:
		return
	var controller: = new()
	root_node.add_child(controller)
	for mi in root_node.find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("wall_occluder"):
			controller.track(mi, mi.get_meta("wall_occluder"), false)
	if controller._rows.is_empty():
		controller.queue_free()

static func imported(root_node: Node3D, solid_shader: Shader) -> void :
	if not enabled:
		return
	var controller: = new()
	root_node.add_child(controller)
	var done: = {}
	for mi: MeshInstance3D in root_node.find_children("*", "MeshInstance3D", true, false):
		if not mi.mesh is ArrayMesh or not mi.is_visible_in_tree() or mi.skin != null:
			continue
		var surfaces: Array = []
		var opaque: = false
		for s in mi.mesh.get_surface_count():
			var mat: = mi.get_active_material(s)
			if mat is ShaderMaterial and mat.shader == solid_shader:
				opaque = true
				surfaces.append(s)
			elif mat is BaseMaterial3D and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
				opaque = true
				if mat.cull_mode == BaseMaterial3D.CULL_DISABLED and mat.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED and not mat.grow and not mat.proximity_fade_enabled and mat.distance_fade_mode == BaseMaterial3D.DISTANCE_FADE_DISABLED:
					surfaces.append(s)
		if not opaque:
			continue
		var scale: = mi.global_basis.get_scale().abs()
		var shape: ArrayOccluder3D = wall_occluder(mi.mesh, minf(scale.x, minf(scale.y, scale.z)), false, surfaces) if not surfaces.is_empty() else null

		if shape == null:
			var key: = mi.mesh.get_instance_id()
			if not done.has(key):
				done[key] = lod_mesh(mi.mesh)
			mi.mesh = done[key]
		var bounds: = mi.mesh.get_aabb()
		var extent: Vector3 = bounds.size * mi.global_basis.get_scale().abs()
		var small: = maxf(extent.x, maxf(extent.y, extent.z)) < 4.0
		if small:

			var end: = clampf(extent.length() * 60.0, 80.0, 240.0)
			mi.visibility_range_end = minf(mi.visibility_range_end, end) if mi.visibility_range_end > 0.0 else end
			mi.visibility_range_end_margin = 5.0
		controller.track(mi, shape, small)
	if controller._rows.is_empty():
		controller.queue_free()

func track(mi: MeshInstance3D, shape: ArrayOccluder3D, shadow_lod: bool) -> void :
	if shape == null and not shadow_lod:
		return
	var oc: OccluderInstance3D
	if shape != null and not OS.has_feature("web"):
		oc = OccluderInstance3D.new()
		oc.occluder = shape
		mi.add_child(oc)
		get_viewport().use_occlusion_culling = true
	var box: = mi.mesh.get_aabb() if mi.custom_aabb.size == Vector3.ZERO else mi.custom_aabb


	var tiny: = shadow_lod and OS.has_feature("windows") and (mi.global_transform * box).size.length() < 1.5
	_rows.append({"mesh": mi, "oc": oc, "shadow": mi.cast_shadow, "lod": shadow_lod, "far": false, "center": box.get_center(), 
		"near_limit": 24.0 if tiny else SHADOW_NEAR, "far_limit": 30.0 if tiny else SHADOW_FAR})

func _process(delta: float) -> void :
	_wait -= delta
	var shadows: = _wait <= 0.0
	if shadows:
		_wait = 0.2
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	for row in _rows:
		if row.oc == null and not shadows:
			continue
		var mi: MeshInstance3D = row.mesh
		if not is_instance_valid(mi):
			continue
		var at: Vector3 = mi.global_transform * row.center
		var distance: = cam.global_position.distance_to(at)
		if row.oc != null:

			row.oc.visible = mi.visibility_range_end <= 0.0 or distance < mi.visibility_range_end - mi.visibility_range_end_margin - 8.0
		if shadows and row.lod:
			var far: bool = distance > (row.near_limit if row.far else row.far_limit)
			if far != row.far:
				row.far = far
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if far else row.shadow
