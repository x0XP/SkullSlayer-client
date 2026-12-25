extends RefCounted



const Bundle: = preload("res://asset_bundle.gd")
const REFRESH_MS: = 120
const NO_MODEL: = -2.0

static var _surfaces: = {}
static var _faces: = {}
static var _rows: = {}
static var _images: = {}



static func ray(body: Variant, from: Vector3, dir: Vector3) -> float:
	if body == null or not is_instance_valid(body) or not (body as Node3D).is_visible_in_tree():
		return NO_MODEL
	var f: = _local_faces(body)
	if f.is_empty():
		return NO_MODEL
	var xf: = (body as Node3D).global_transform
	var inv: = xf.affine_inverse()
	var o: = inv * from
	var dl: = inv.basis * dir
	var best: = -1.0
	var n: = f.size()
	var i: = 0
	while i + 2 < n:
		var hit: Variant = Geometry3D.ray_intersects_triangle(o, dl, f[i], f[i + 1], f[i + 2])
		i += 3
		if hit != null:
			var d: = from.distance_to(xf * (hit as Vector3))
			if best < 0.0 or d < best:
				best = d
	return best



static func faces(body: Node3D) -> PackedVector3Array:
	return body.global_transform * _local_faces(body)



static func _local_faces(body: Node3D) -> PackedVector3Array:
	var id: = body.get_instance_id()
	var now: = Time.get_ticks_msec()
	var kept: Variant = _faces.get(id)
	if kept != null and now - int(kept["at"]) < REFRESH_MS:
		return kept["faces"]
	if _faces.size() > 64:
		_faces.clear()
	var out: = PackedVector3Array()
	_collect(body, out, body.global_transform.affine_inverse())
	_faces[id] = {"at": now, "faces": out}
	return out


static func _collect(body: Node3D, out: PackedVector3Array, to_local: Transform3D) -> void :
	var form: Variant = body.get("_npc_form")
	if form != null and is_instance_valid(form):
		_collect(form, out, to_local)
		return
	var mount: Variant = body.get("_mount")
	if mount != null and is_instance_valid(mount):
		_collect(mount, out, to_local)
	var mi: Variant = body.get("mi")
	if mi == null or not is_instance_valid(mi):
		return
	var library: Dictionary = body.get("lib")
	_instance(library, mi, out, to_local, body)
	for worn in (body.get("attachments") as Dictionary).values():
		if is_instance_valid(worn):
			_instance(library, worn, out, to_local, body)


static func _surfaces_of(mesh: Mesh) -> Array:
	if _surfaces.has(mesh):
		return _surfaces[mesh]
	if _surfaces.size() > 256:
		_surfaces.clear()
	var list: = []
	for s in mesh.get_surface_count():
		var a: Array = mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var uv: Variant = a[Mesh.ARRAY_TEX_UV]
		var c0: Variant = a[Mesh.ARRAY_CUSTOM0]
		var c1: Variant = a[Mesh.ARRAY_CUSTOM1]
		if typeof(c0) == TYPE_PACKED_BYTE_ARRAY:
			c0 = (c0 as PackedByteArray).to_float32_array()
			c1 = (c1 as PackedByteArray).to_float32_array()
		var index: Variant = a[Mesh.ARRAY_INDEX]
		list.append({"v": v, "uv": uv, "c0": c0, "c1": c1, "i": index})
	_surfaces[mesh] = list
	return list


static func _instance(library: Dictionary, inst: MeshInstance3D, out: PackedVector3Array, to_local: Transform3D, body: Node = null) -> void :
	if not inst.is_visible_in_tree() or inst.mesh == null:
		return
	var surfaces: = _surfaces_of(inst.mesh)
	var t: = to_local * inst.global_transform
	for s in surfaces.size():
		var mat: Material = inst.get_surface_override_material(s)
		if mat == null:
			mat = inst.mesh.surface_get_material(s)
		if not (mat is ShaderMaterial):
			continue
		var sm: = mat as ShaderMaterial
		var tex: Variant = sm.get_shader_parameter("anim_tex")
		if tex == null:
			continue
		var ctx: = {"lib": library, "tex": tex, "m": {}, "a": _v4(sm, "pose_a"), "b": _v4(sm, "pose_b"), "legs": _v4(sm, "legs_a")}
		if body != null and body.get("_pose_via_buffer") == true:
			ctx["a"] = body.get("_pose_a_sent")
			ctx["b"] = body.get("_pose_b_sent")
		var rs: Variant = sm.get_shader_parameter("rs")
		var scale: Vector3 = rs if rs != null else Vector3.ONE * 0.0078125
		var d: Dictionary = surfaces[s]
		var v: PackedVector3Array = d["v"]
		var multi: bool = d["c0"] != null
		var posed: = PackedVector3Array()
		posed.resize(v.size())
		for i in v.size():
			var q: Vector3 = _skinned_multi(ctx, v[i], i, d) if multi else _skinned(ctx, v[i], d["uv"][i] if d["uv"] != null else Vector2.ZERO)
			posed[i] = t * (Vector3(q.x, - q.y, - q.z) * scale)
		if d["i"] != null:
			for j in d["i"]:
				out.append(posed[j])
		else:
			out.append_array(posed)


static func _v4(sm: ShaderMaterial, key: String) -> Vector4:
	var p: Variant = sm.get_shader_parameter(key)
	return p if p != null else Vector4.ZERO



static func _skinned(ctx: Dictionary, p: Vector3, uv: Vector2) -> Vector3:
	var slot: = int(uv.x + 0.5)
	var leg: = uv.y > 0.5
	var key: = slot * 2 + (1 if leg else 0)
	var m: Variant = ctx["m"].get(key)
	if m == null:
		var a: Vector4 = ctx["a"]
		var b: Vector4 = ctx["b"]
		var legs: Vector4 = ctx["legs"]
		var r0: = Vector4(1, 0, 0, 0)
		var r1: = Vector4(0, 1, 0, 0)
		var r2: = Vector4(0, 0, 1, 0)
		if a.w + b.w > 0.001:
			var pa: = _pose(ctx, slot, a)
			r0 = pa[0] * a.w
			r1 = pa[1] * a.w
			r2 = pa[2] * a.w
			if b.w > 0.0:
				var pb: = _pose(ctx, slot, b)
				r0 += pb[0] * b.w
				r1 += pb[1] * b.w
				r2 += pb[2] * b.w
		if leg and legs.w > 0.001:
			var pl: = _pose(ctx, slot, legs)
			r0 = r0.lerp(pl[0], legs.w)
			r1 = r1.lerp(pl[1], legs.w)
			r2 = r2.lerp(pl[2], legs.w)
		m = [r0, r1, r2]
		ctx["m"][key] = m
	return _apply(m, p)


static func _skinned_multi(ctx: Dictionary, p: Vector3, i: int, d: Dictionary) -> Vector3:
	var a: Vector4 = ctx["a"]
	var b: Vector4 = ctx["b"]
	if a.w + b.w <= 0.001:
		return p
	var c0: PackedFloat32Array = d["c0"]
	var c1: PackedFloat32Array = d["c1"]
	var q: = Vector3.ZERO
	for k in 4:
		var w: = c1[i * 4 + k]
		if w <= 0.0:
			continue
		var slot: = int(c0[i * 4 + k] + 0.5)
		q += _apply(_pose(ctx, slot, a), p) * w * a.w
		if b.w > 0.0:
			q += _apply(_pose(ctx, slot, b), p) * w * b.w
	return q


static func _apply(m: Array, p: Vector3) -> Vector3:
	var r0: Vector4 = m[0]
	var r1: Vector4 = m[1]
	var r2: Vector4 = m[2]
	return Vector3(r0.x * p.x + r0.y * p.y + r0.z * p.z + r0.w, r1.x * p.x + r1.y * p.y + r1.z * p.z + r1.w, r2.x * p.x + r2.y * p.y + r2.z * p.z + r2.w)


static func _pose(ctx: Dictionary, slot: int, pose: Vector4) -> Array:
	var a: = _frame(ctx, slot, int(pose.x))
	var b: = _frame(ctx, slot, int(pose.y))
	return [(a[0] as Vector4).lerp(b[0], pose.z), (a[1] as Vector4).lerp(b[1], pose.z), (a[2] as Vector4).lerp(b[2], pose.z)]



static func _frame(ctx: Dictionary, slot: int, frame: int) -> Array:
	var library: Dictionary = ctx["lib"]
	var path: = str(library.get("bin", ""))
	if path != "":
		var size: = int(library["row"])
		var own: = int(library.get("bin_frames", 1 << 30))

		var row: = _row(path, frame, size) if frame < own else (library["extra"] as PackedByteArray).slice((frame - own) * size, (frame - own + 1) * size)
		if row.size() >= (slot + 1) * 24:
			var at: = slot * 24
			return [_half4(row, at), _half4(row, at + 8), _half4(row, at + 16)]
	var tex: Texture2D = ctx["tex"]
	if not _images.has(tex):
		if _images.size() > 16:
			_images.clear()
		_images[tex] = tex.get_image()
	var img: Image = _images[tex]
	var rows: = img.get_height()
	var tiles: int = tex.get_meta("tiles", 1)
	var x: = slot * 3 + (frame / rows) * (img.get_width() / tiles)
	var y: = frame % rows
	return [_v(img.get_pixel(x, y)), _v(img.get_pixel(x + 1, y)), _v(img.get_pixel(x + 2, y))]


static func _row(path: String, frame: int, size: int) -> PackedByteArray:
	var key: = "%s|%d" % [path, frame]
	if _rows.has(key):
		return _rows[key]
	if _rows.size() > 2048:
		_rows.clear()
	var row: = Bundle.joined_range(path, frame * size, size)
	_rows[key] = row
	return row


static func _half4(b: PackedByteArray, at: int) -> Vector4:
	return Vector4(b.decode_half(at), b.decode_half(at + 2), b.decode_half(at + 4), b.decode_half(at + 6))


static func _v(c: Color) -> Vector4:
	return Vector4(c.r, c.g, c.b, c.a)
