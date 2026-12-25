@tool
extends RefCounted








const Bundle: = preload("res://asset_bundle.gd")
const INST: = preload("res://instanced.gd")
const C: = preload("res://world/wb_coords.gd")
const LIB_DIR: = "res://assets/lml"
const MAIN: = 2147483647

static var _meshes: = {}
static var _mats: = {}



static func loc_transform(w: int, l: int, resize: Array, offset: Array, tx: int, ty: int, rot: int, h: = 0.0) -> Transform3D:
	var fp: = C.footprint(w, l, rot)
	var cx: = tx * 128.0 + fp.x * 64.0
	var cz: = ty * 128.0 + fp.y * 64.0
	var s: = Vector3(float(resize[0]), float(resize[1]), float(resize[2])) / 128.0
	var o: = _pt(Vector3.ZERO, s, offset, rot, cx, cz, h)
	var bx: = _pt(Vector3(1, 0, 0), s, offset, rot, cx, cz, h) - o
	var by: = _pt(Vector3(0, 1, 0), s, offset, rot, cx, cz, h) - o
	var bz: = _pt(Vector3(0, 0, 1), s, offset, rot, cx, cz, h) - o
	return Transform3D(Basis(bx, by, bz), o)


static func _pt(m: Vector3, s: Vector3, offset: Array, rot: int, cx: float, cz: float, h: float) -> Vector3:
	var x: = m.x * s.x
	var y: = m.y * s.y
	var z: = m.z * s.z
	for i in wrapi(rot, 0, 4):
		var t: = x
		x = z
		z = - t
	x += float(offset[0])
	z += float(offset[2])
	y += float(offset[1])
	return Vector3((cx + x) / 128.0, h - y / 128.0, - ((cz + z) / 128.0))



static func has_loc(loc: int, shape: int) -> bool:
	return Bundle.has(LIB_DIR + "/%d_%d.lm" % [loc, shape])



static func loc_mesh(loc: int, shape: int) -> Mesh:
	var key: = "loc:%d:%d" % [loc, shape]
	if _meshes.has(key):
		return _meshes[key]
	if not has_loc(loc, shape):
		return null
	var cats: Array = INST._entry(LIB_DIR, loc, shape)
	var mesh: = ArrayMesh.new()
	for cat in cats:
		var arrays: = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = cat["pos"]
		arrays[Mesh.ARRAY_NORMAL] = cat["nrm"]
		arrays[Mesh.ARRAY_COLOR] = cat["col"]
		if not (cat["uv"] as PackedVector2Array).is_empty():
			arrays[Mesh.ARRAY_TEX_UV] = cat["uv"]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var k: = int(cat["key"])
		mesh.surface_set_name(mesh.get_surface_count() - 1, "cat_%d" % k)
		mesh.surface_set_material(mesh.get_surface_count() - 1, category_material(k))
	_meshes[key] = mesh
	return mesh



static func clear_cache() -> void :
	_meshes.clear()
	for hit in _glb_cache.values():
		if is_instance_valid(hit[1]):
			(hit[1] as Node).free()
	_glb_cache.clear()



static func category_material(k: int) -> Material:
	var mk: = "cat:%d" % k
	if _mats.has(mk):
		return _mats[mk]
	var m: = StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if k == MAIN:
		pass
	elif k >= 0:
		var tex: = cache_texture(k)
		if tex != null:
			m.albedo_texture = tex
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.5
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	elif k <= -1000:
		m.emission_enabled = true
		m.emission_energy_multiplier = 1.5
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(1, 1, 1, 1.0 - clampf( - k / 255.0, 0.0, 1.0))
	_mats[mk] = m
	return m



static func cache_texture(tid: int) -> Texture2D:
	var mk: = "tex:%d" % tid
	if _mats.has(mk):
		return _mats[mk]
	var path: = "res://assets/tex/%d.png" % tid
	var t: Texture2D = null
	if FileAccess.file_exists(path):
		var img: = Image.load_from_file(preload("res://asset_path.gd").of(path))
		if img != null:
			img.generate_mipmaps()
			t = ImageTexture.create_from_image(img)
	_mats[mk] = t
	return t



static var _glb_cache: = {}




static func glb_scene(path: String) -> Node3D:
	if not FileAccess.file_exists(path) and path.begins_with("res://"):
		path = preload("res://asset_path.gd").of(path)
	if not FileAccess.file_exists(path):
		return null
	var t: = FileAccess.get_modified_time(path)
	var hit: Array = _glb_cache.get(path, [])
	if hit.is_empty() or int(hit[0]) != t or not is_instance_valid(hit[1]):
		var parsed: = _parse_glb(path)
		if parsed == null:
			return null
		if not hit.is_empty() and is_instance_valid(hit[1]):
			(hit[1] as Node).free()
		hit = [t, parsed]
		_glb_cache[path] = hit
	return (hit[1] as Node3D).duplicate() as Node3D


static func _parse_glb(path: String) -> Node3D:
	var doc: = GLTFDocument.new()
	var state: = GLTFState.new()
	var bytes: = FileAccess.get_file_as_bytes(path)
	if doc.append_from_buffer(bytes, path.get_base_dir(), state) != OK:
		return null
	var scene: = doc.generate_scene(state) as Node3D
	if scene == null:
		return null
	for n in scene.find_children("*", "", true, false):
		if String(n.name).contains("colonly"):
			n.get_parent().remove_child(n)
			n.free()


	for n in scene.find_children("*", "ImporterMeshInstance3D", true, false):
		var imi: = n as ImporterMeshInstance3D
		var mi: = MeshInstance3D.new()
		mi.name = imi.name
		mi.transform = imi.transform
		if imi.mesh != null:
			mi.mesh = imi.mesh.get_mesh()
		mi.skin = imi.skin
		var parent: = imi.get_parent()
		var idx: = imi.get_index()
		parent.remove_child(imi)
		parent.add_child(mi)
		parent.move_child(mi, idx)
		for c in imi.get_children():
			imi.remove_child(c)
			mi.add_child(c)
		imi.free()
	return scene



static func node_bounds(root: Node3D) -> AABB:
	var out: = AABB()
	var first: = true
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi: = n as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf: = root.global_transform.affine_inverse() * mi.global_transform if root.is_inside_tree() else _rel(root, mi)
		var b: = xf * mi.mesh.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


static func _rel(root: Node3D, n: Node3D) -> Transform3D:
	var xf: = Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != root:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf



static func baked(mesh: Mesh, xf: Transform3D, into: ArrayMesh = null) -> ArrayMesh:
	var out: = into if into != null else ArrayMesh.new()
	var nb: = xf.basis.inverse().transposed()
	for s in mesh.get_surface_count():
		var arr: = mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		arr[Mesh.ARRAY_VERTEX] = xf * v
		if arr[Mesh.ARRAY_NORMAL] != null:
			var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			for i in nn.size():
				nn[i] = (nb * nn[i]).normalized()
			arr[Mesh.ARRAY_NORMAL] = nn
		arr[Mesh.ARRAY_TANGENT] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(s))
	return out



static func merged(root: Node3D) -> ArrayMesh:
	var out: = ArrayMesh.new()
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi: = n as MeshInstance3D
		if mi.mesh != null:
			baked(mi.mesh, _rel(root, mi), out)
	return out
