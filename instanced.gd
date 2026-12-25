@tool
extends RefCounted











const Bundle: = preload("res://asset_bundle.gd")
const MAIN: = 2147483647


const CHUNK: = 16.0

static var _lib: = {}
static var _light_info: = {}
static var _light_kinds: = {}
static var _light_kinds_loaded: = false

const GLOW_STEADY: = 0.5
const GLOW_FLICKER: = 0.25
const GLOW_FLICKER_LOW: = 0.2

const DECAL_MARK: = 0.75

const PAIRED_MARK: = 0.95
const PAIRED_DECAL_MARK: = 0.85

const ROOF_INFILL_MARK: = 0.91
const ROOF_INTERNAL_MARK: = 0.92


const PARTICLE_FIRES: = false

const TORCH_STANDS: = [5494, 5881, 11606, 15158, 20716]

const FLAME_ONLY: = [4192, 15159, 20767]

const CANDLE_STANDS: = [202, 203, 204, 211, 17323, 53132]
const CANDLE_WICKS: = [Vector3(-28, -156, 0), Vector3(28, -150, 0), Vector3(0, -160, 0)]
static var _mutex: = Mutex.new()


static func _unpack(path: String) -> PackedByteArray:
	var raw: = Bundle.bytes(path)
	if raw.size() < 8:
		return PackedByteArray()
	return raw.slice(4).decompress(raw.decode_u32(0), FileAccess.COMPRESSION_DEFLATE)


static var _pack_index: = {}
static var _pack_stamps: = {}
static var _pack_revisions: = {}




static var _pack_addons: = {}
static var _addon_stamps: = {}
static var _addon_due: = {}
const ADDON_RECHECK_MSEC: = 1000


static func _addon_dir(pack: String) -> String:
	return pack.get_basename() + ".d"


static func _list_addons(pack: String, folder_stamp: int) -> Dictionary:
	var dir: = _addon_dir(pack)
	var names: = Array(Bundle.names_in(dir))
	if OS.has_feature("web"):
		var in_pack: = dir if dir.begins_with("res://") else "res://" + dir
		if DirAccess.dir_exists_absolute(in_pack):
			names.append_array(Array(DirAccess.get_files_at(in_pack)))
		print("[addons] %s: %d files" % [in_pack, names.size()])
	elif folder_stamp > 0:
		names.append_array(Array(DirAccess.get_files_at(dir)))
	var out: = {}
	for n in names:
		var parts: PackedStringArray = String(n).trim_suffix(".bin").split("_")
		if String(n).ends_with(".bin") and parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
			out[Vector2i(int(parts[0]), int(parts[1]))] = dir + "/" + String(n)
	return out



static func _sync_addons(pack: String, pack_changed: bool) -> bool:
	var now: = Time.get_ticks_msec()
	if not pack_changed and _pack_addons.has(pack) and now < int(_addon_due.get(pack, 0)):
		return false
	_addon_due[pack] = now + ADDON_RECHECK_MSEC
	var stamp: = FileAccess.get_modified_time(_addon_dir(pack))
	if not pack_changed and _pack_addons.has(pack) and stamp == int(_addon_stamps.get(pack, 0)):
		return false

	_addon_stamps[pack] = -1 if stamp > 0 and int(Time.get_unix_time_from_system()) - stamp <= 1 else stamp
	var had = _pack_addons.get(pack)
	_pack_addons[pack] = _list_addons(pack, stamp)
	return had == null or not (had as Dictionary).is_empty() or not (_pack_addons[pack] as Dictionary).is_empty()


static func _inflate(raw: PackedByteArray) -> PackedByteArray:
	if raw.size() < 8:
		return PackedByteArray()
	var data: = raw.slice(4).decompress(raw.decode_u32(0), FileAccess.COMPRESSION_DEFLATE)
	return data if data.size() == raw.decode_u32(0) else PackedByteArray()




static func _pack_bytes(pack: String, loc: int, shape: int) -> PackedByteArray:
	if OS.has_feature("web"):
		return _pack_bytes_web(pack, loc, shape)


	var f: = FileAccess.open(pack, FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "WLP1":
		return PackedByteArray()
	var n: = f.get_32()
	var stamp: = Vector3i(FileAccess.get_modified_time(pack), f.get_length(), n)
	if 8 + n * 16 > f.get_length():
		return PackedByteArray()
	_mutex.lock()
	var ix = _pack_index.get(pack)
	var fresh: bool = ix == null or _pack_stamps.get(pack) != stamp
	if fresh:
		ix = {}
		var h: = f.get_buffer(n * 16)
		for i in n:
			ix[Vector2i(h.decode_s32(i * 16), h.decode_s32(i * 16 + 4))] = Vector2i(h.decode_u32(i * 16 + 8), h.decode_u32(i * 16 + 12))
		_pack_index[pack] = ix
		_pack_stamps[pack] = stamp
	if _sync_addons(pack, fresh) or fresh:
		_pack_revisions[pack] = int(_pack_revisions.get(pack, 0)) + 1
		for key in _lib.keys():
			if String(key).begins_with(pack + "/"):
				_lib.erase(key)
				_light_info.erase(key)
	var addon = (_pack_addons[pack] as Dictionary).get(Vector2i(loc, shape))
	_mutex.unlock()
	if addon != null:
		var own: = _inflate(Bundle.bytes(addon))
		if not own.is_empty():
			return own
	var at = ix.get(Vector2i(loc, shape))
	if at == null:
		return PackedByteArray()
	if at.x < 8 + n * 16 or at.y < 8 or at.x + at.y > f.get_length():
		return PackedByteArray()
	f.seek(at.x)
	return _inflate(f.get_buffer(at.y))


static var _web_pool: = {}





static func _pack_bytes_web(pack: String, loc: int, shape: int) -> PackedByteArray:
	_mutex.lock()
	var ix = _pack_index.get(pack)
	var pool: Array = _web_pool.get(pack, [])
	_web_pool[pack] = pool
	var f: FileAccess = pool.pop_back() if not pool.is_empty() else null
	_mutex.unlock()
	if f == null:
		f = FileAccess.open(pack, FileAccess.READ)
		if f == null:
			return PackedByteArray()
	if ix == null:
		f.seek(0)
		var n: = f.get_32() if f.get_buffer(4).get_string_from_ascii() == "WLP1" else -1
		if n < 0 or 8 + n * 16 > f.get_length():
			return PackedByteArray()
		var made: = {}
		var h: = f.get_buffer(n * 16)
		for i in n:
			made[Vector2i(h.decode_s32(i * 16), h.decode_s32(i * 16 + 4))] = Vector2i(h.decode_u32(i * 16 + 8), h.decode_u32(i * 16 + 12))
		var addons: = _list_addons(pack, 0)
		_mutex.lock()
		if not _pack_index.has(pack):
			_pack_index[pack] = made
			_pack_addons[pack] = addons
			_pack_revisions[pack] = 1
		ix = _pack_index[pack]
		_mutex.unlock()
	_mutex.lock()
	var addon = (_pack_addons.get(pack, {}) as Dictionary).get(Vector2i(loc, shape))
	_mutex.unlock()
	var out: = PackedByteArray()
	if addon != null:
		out = _inflate(Bundle.bytes(addon))
	if out.is_empty():
		var at = (ix as Dictionary).get(Vector2i(loc, shape))
		if at != null and at.y >= 8 and at.x + at.y <= f.get_length():
			f.seek(at.x)
			out = _inflate(f.get_buffer(at.y))
	_mutex.lock()
	pool.append(f)
	_mutex.unlock()
	return out



static func pack_revision(pack: String) -> int:
	_pack_bytes(pack, -1, -1)
	_mutex.lock()
	var revision: = int(_pack_revisions.get(pack, 0))
	_mutex.unlock()
	return revision



static func pack_has(pack: String, loc: int, shape: int) -> bool:
	pack_revision(pack)
	_mutex.lock()
	var key: = Vector2i(loc, shape)
	var yes: bool = (_pack_index.get(pack, {}) as Dictionary).has(key) or (_pack_addons.get(pack, {}) as Dictionary).has(key)
	_mutex.unlock()
	return yes



static func light_info(dir: String, loc: int, shape: int):
	_mutex.lock()
	var li = _light_info.get("%s/%d_%d" % [dir, loc, shape])
	_mutex.unlock()
	return li




static func forget(dir: String, keep: Dictionary) -> void :
	_mutex.lock()
	var prefix: = dir + "/"
	for k in _lib.keys():
		if String(k).begins_with(prefix) and not keep.has(k):
			_lib.erase(k)
	_mutex.unlock()



static func forget_if_over(dir: String, limit: int) -> void :
	_mutex.lock()
	var n: = _lib.size()
	_mutex.unlock()
	if n > limit:
		forget(dir, {})



static func _lm(d: PackedByteArray) -> Array:
	var out: Array = []
	var p: = 4
	for _c in d.decode_u32(0):
		var ckey: = d.decode_s32(p)
		var n: = d.decode_u32(p + 4)
		p += 8
		var pos: = d.slice(p, p + n * 12).to_vector3_array()
		p += n * 12
		var nrm: = d.slice(p, p + n * 12).to_vector3_array()
		p += n * 12
		var rgb: = d.slice(p, p + n)
		p += n
		var vi: = d.slice(p, p + n * 4).to_int32_array()
		p += n * 4
		var uv: = PackedVector2Array()
		if ckey != MAIN and ckey >= 0:
			uv = d.slice(p, p + n * 8).to_vector2_array()
			p += n * 8
		out.append([ckey, pos, nrm, rgb, vi, uv])
	return out




static func _wlm2(d: PackedByteArray) -> Array:
	var nv: = d.decode_u32(4)
	var p: = 8
	var vp: = PackedVector3Array()
	vp.resize(nv)
	var vn: = PackedVector3Array()
	vn.resize(nv)
	var run: = 0
	for k in 3:
		for i in nv:
			run += d.decode_s16(p)
			p += 2
			var v: = vp[i]
			v[k] = run
			vp[i] = v
	for i in nv:
		vn[i] = Vector3(d.decode_s8(p + i), d.decode_s8(p + nv + i), d.decode_s8(p + 2 * nv + i)).normalized()
	p += nv * 3
	var nc: = d[p]
	p += 1
	var keys: Array = []
	for c in nc:
		keys.append(d.decode_s32(p + c * 4))
	p += nc * 4
	var nf: = d.decode_u32(p)
	p += 4
	var idx: = PackedInt32Array()
	idx.resize(nf * 3)
	var last: = 0
	for i in nf * 3:
		last += d.decode_s16(p + i * 2)
		idx[i] = last
	var fc: = p + nf * 6
	var fr: = fc + nf
	var uv_at: = PackedInt32Array()
	uv_at.resize(nf)
	var fu: = fr + nf * 3
	for f in nf:
		var k: int = keys[d[fc + f]]
		uv_at[f] = fu if (k != MAIN and k >= 0) else -1
		if uv_at[f] >= 0:
			fu += 12
	var cats: Array = []
	for c in nc:
		var key: int = keys[c]
		var pos: = PackedVector3Array()
		var nrm: = PackedVector3Array()
		var rgb: = PackedByteArray()
		var vi: = PackedInt32Array()
		var uv: = PackedVector2Array()
		for f in nf:
			if d[fc + f] != c:
				continue
			var a: = idx[f * 3]
			var b: = idx[f * 3 + 1]
			var c3: = idx[f * 3 + 2]
			var fnrm: = (vp[b] - vp[a]).cross(vp[c3] - vp[a]).normalized()
			for v in [a, b, c3]:
				pos.append(vp[v])
				nrm.append(vn[v] if vn[v] != Vector3.ZERO else fnrm)
				vi.append(v)
			rgb.append_array(d.slice(fr + f * 3, fr + f * 3 + 3))
			if uv_at[f] >= 0:
				for j in 3:
					uv.append(Vector2(d.decode_half(uv_at[f] + j * 4), d.decode_half(uv_at[f] + j * 4 + 2)))
		cats.append([key, pos, nrm, rgb, vi, uv])
	return cats






const SHALLOW_UNDER: = 16.0
static func lift_shallow(pos: PackedVector3Array) -> PackedVector3Array:
	for i in range(0, pos.size() - 2, 3):
		var under: = true
		for j in 3:
			var y: = pos[i + j].y
			if y <= 0.0 or y > SHALLOW_UNDER:
				under = false
		var u: = pos[i + 1] - pos[i]
		var w: = pos[i + 2] - pos[i]
		if under and u.z * w.x - u.x * w.z < 0.0:
			for j in 3:
				var v: = pos[i + j]
				v.y = -4.0 + 2.0 * v.y / SHALLOW_UNDER
				pos[i + j] = v
	return pos









const LIFT_GAP: = 2.0
const LIFT_REACH: = 6.0
const LIFT_SMALLER: = 0.5
const LIFT_FACES: = 800
const LIFT_CROWD: = 80
static var lift_enabled: = true
static var lift_usec: = 0
static var lift_entries: = 0
static var lift_faces: = 0



static func _apart(p: Array[Vector2], q: Array[Vector2]) -> bool:
	for tri in 2:
		var t: Array[Vector2] = p if tri == 0 else q
		var o: Array[Vector2] = q if tri == 0 else p
		for i in 3:
			var e: = t[(i + 1) % 3] - t[i]
			var axis: = Vector2( - e.y, e.x)
			var t_lo: = INF
			var t_hi: = - INF
			var o_lo: = INF
			var o_hi: = - INF
			for k in 3:
				var tv: = axis.dot(t[k])
				t_lo = minf(t_lo, tv)
				t_hi = maxf(t_hi, tv)
				var ov: = axis.dot(o[k])
				o_lo = minf(o_lo, ov)
				o_hi = maxf(o_hi, ov)
			var tol: = 0.25 * axis.length()
			if t_hi <= o_lo + tol or o_hi <= t_lo + tol:
				return true
	return false


static func _overlap_area(p: Array[Vector2], q: Array[Vector2]) -> float:
	var out: Array = p
	for i in q.size():
		var a: Vector2 = q[i]
		var b: Vector2 = q[(i + 1) % q.size()]
		var inp: Array = out
		out = []
		if inp.is_empty():
			break
		for j in inp.size():
			var u: Vector2 = inp[j]
			var v: Vector2 = inp[(j + 1) % inp.size()]
			var su: = (b - a).cross(u - a)
			var sv: = (b - a).cross(v - a)
			if sv >= -1e-06:
				if su < -1e-06:
					out.append(u + (v - u) * (su / (su - sv)))
				out.append(v)
			elif su >= -1e-06:
				out.append(u + (v - u) * (su / (su - sv)))
	var area: = 0.0
	for k in out.size():
		area += (out[k] as Vector2).cross(out[(k + 1) % out.size()])
	return absf(area) * 0.5





static func paired_faces(raw_cats: Array) -> Dictionary:
	var faces: Array = []
	var planes: = {}
	for ci in raw_cats.size():
		if int(raw_cats[ci][0]) < 0:
			continue
		var pos: PackedVector3Array = raw_cats[ci][1]
		for i in range(0, pos.size(), 3):
			var cross: = (pos[i + 1] - pos[i]).cross(pos[i + 2] - pos[i])
			var size: = cross.length()
			if size < 0.001:
				continue
			var n: = cross / size
			var u: = (pos[i + 1] - pos[i]).normalized()
			var v: = n.cross(u)
			var tri: Array[Vector2] = []
			for k in 3:
				tri.append(Vector2(u.dot(pos[i + k]), v.dot(pos[i + k])))
			var key: = Vector3i(roundi(n.x * 8.0), roundi(n.y * 8.0), roundi(n.z * 8.0))
			if not planes.has(key):
				planes[key] = []
			planes[key].append(faces.size())
			faces.append([ci, i, n, n.dot(pos[i]), u, v, tri, size * 0.5, key])
	if faces.size() > LIFT_FACES:
		return {}
	var paired: = {}
	for f in faces:
		var cover: = 0.0
		var accepted: Array = []
		var candidates: Array = planes.get( - f[8], [])
		if candidates.size() > LIFT_CROWD:
			continue
		for gi in candidates:
			var g: Array = faces[gi]
			if (f[2] as Vector3).dot(g[2]) > -0.9999 or absf(float(f[3]) + float(g[3])) > 0.01:
				continue
			var pos: PackedVector3Array = raw_cats[g[0]][1]
			var coplanar: = true
			for k in 3:
				if absf((f[2] as Vector3).dot(pos[g[1] + k]) - float(f[3])) > 0.01:
					coplanar = false
			if not coplanar:
				continue
			var tri: Array[Vector2] = []
			for k in [2, 1, 0]:
				tri.append(Vector2((f[4] as Vector3).dot(pos[g[1] + k]), (f[5] as Vector3).dot(pos[g[1] + k])))
			var overlap: = _overlap_area(f[6], tri)
			if overlap < 0.001:
				continue
			var disjoint: = true
			for previous in accepted:
				if _overlap_area(previous, tri) > 0.001:
					disjoint = false
					break
			if not disjoint:
				continue
			accepted.append(tri)
			cover += overlap
		if cover >= float(f[7]) * 0.9999:
			paired[Vector2i(f[0], f[1])] = true
	return paired


static func lift_coplanar(raw_cats: Array) -> void :
	var t0: = Time.get_ticks_usec()
	var pos: = PackedVector3Array()
	var ids: = PackedInt32Array()
	var spans: Array = []
	for ci in raw_cats.size():
		var key: int = raw_cats[ci][0]
		if key < 0:
			continue
		var cp: PackedVector3Array = raw_cats[ci][1]
		var crgb: PackedByteArray = raw_cats[ci][3]
		spans.append([ci, pos.size(), cp.size()])
		pos.append_array(cp)
		for f in cp.size() / 3:
			ids.append((crgb[f * 3] << 16 | crgb[f * 3 + 1] << 8 | crgb[f * 3 + 2]) if key == MAIN else 16777216 + key)
	var nf: = pos.size() / 3
	if nf < 2 or nf > LIFT_FACES:
		return
	var nrm: = PackedVector3Array()
	nrm.resize(nf)
	var off: = PackedFloat32Array()
	off.resize(nf)
	var area: = PackedFloat32Array()
	area.resize(nf)
	var lo: = PackedVector3Array()
	lo.resize(nf)
	var hi: = PackedVector3Array()
	hi.resize(nf)
	var cells: = {}
	for f in nf:
		var a: = pos[f * 3]
		var c: = (pos[f * 3 + 1] - a).cross(pos[f * 3 + 2] - a)
		var l: = c.length()
		if l < 0.001:
			continue
		var n: = c / l
		nrm[f] = n
		off[f] = n.dot(a)
		area[f] = l * 0.5
		var b: = pos[f * 3 + 1]
		var c3: = pos[f * 3 + 2]
		lo[f] = a.min(b).min(c3)
		hi[f] = a.max(b).max(c3)
		var key: = Vector4i(roundi(n.x * 8.0), roundi(n.y * 8.0), roundi(n.z * 8.0), floori(off[f] / LIFT_REACH))
		if cells.has(key):
			cells[key].append(f)
		else:
			cells[key] = [f]
	var pairs: Array = []
	for key in cells:
		var mine: Array = cells[key]
		for dc in [0, 1]:
			var other: Array = mine if dc == 0 else cells.get(Vector4i(key.x, key.y, key.z, key.w + 1), [])
			if other.is_empty() or mine.size() * other.size() > LIFT_CROWD * LIFT_CROWD:
				continue
			var first_id: int = ids[mine[0]]
			var mixed: = false
			for f: int in mine:
				if ids[f] != first_id:
					mixed = true
					break
			if not mixed:
				for g: int in other:
					if ids[g] != first_id:
						mixed = true
						break
			if not mixed:
				continue
			for f: int in mine:
				for g: int in other:
					if (dc == 0 and g <= f) or nrm[f].dot(nrm[g]) < 0.99:
						continue
					if ids[f] == ids[g]:
						continue
					var mx: = LIFT_REACH if absf(nrm[f].x) > 0.5 else 0.25
					var my: = LIFT_REACH if absf(nrm[f].y) > 0.5 else 0.25
					var mz: = LIFT_REACH if absf(nrm[f].z) > 0.5 else 0.25
					if lo[f].x > hi[g].x + mx or lo[g].x > hi[f].x + mx or lo[f].y > hi[g].y + my or lo[g].y > hi[f].y + my or lo[f].z > hi[g].z + mz or lo[g].z > hi[f].z + mz:
						continue
					var top: int = f if area[f] < area[g] else g
					var under: int = g if top == f else f
					if area[top] > LIFT_SMALLER * area[under]:
						continue
					var dist: = nrm[top].dot(pos[top * 3]) - nrm[top].dot(pos[under * 3])
					if dist > LIFT_GAP or dist < - LIFT_REACH:
						continue
					var u: = (pos[top * 3 + 1] - pos[top * 3]).normalized()
					var w: = nrm[top].cross(u)
					var tp: Array[Vector2] = []
					var up: Array[Vector2] = []
					for k in 3:
						var d1: = pos[top * 3 + k] - pos[top * 3]
						var d2: = pos[under * 3 + k] - pos[top * 3]
						tp.append(Vector2(d1.dot(u), d1.dot(w)))
						up.append(Vector2(d2.dot(u), d2.dot(w)))
					if (tp[1] - tp[0]).cross(tp[2] - tp[0]) < 0.0:
						tp.reverse()
					if (up[1] - up[0]).cross(up[2] - up[0]) < 0.0:
						up.reverse()
					if _apart(tp, up):
						continue
					if _overlap_area(tp, up) >= 2.0:
						pairs.append([top, under, dist])
	var lift: = {}
	if not pairs.is_empty():
		for _round in 8:
			var changed: = false
			for p in pairs:
				var need: float = float(lift.get(p[1], 0.0)) + LIFT_GAP - float(p[2])
				if need > float(lift.get(p[0], 0.0)) + 0.0001:
					lift[p[0]] = need
					changed = true
			if not changed:
				break
		for f in lift:
			var v: Vector3 = nrm[f] * float(lift[f])
			for k in 3:
				pos[f * 3 + k] += v
		for sp in spans:
			raw_cats[sp[0]][1] = pos.slice(sp[1], sp[1] + sp[2])
	lift_usec += Time.get_ticks_usec() - t0
	lift_entries += 1
	lift_faces += lift.size()



static func entry(dir: String, loc: int, shape: int) -> Array:
	return _entry(dir, loc, shape)


static func _entry(dir: String, loc: int, shape: int) -> Array:
	var key: = "%s/%d_%d" % [dir, loc, shape]
	_mutex.lock()
	var hit = _lib.get(key)
	_mutex.unlock()
	if hit != null:
		return hit
	var d: = _pack_bytes(dir, loc, shape) if dir.ends_with(".pack") else _unpack(dir + "/%d_%d.lm" % [loc, shape])
	var cats: Array = []
	var kind: = "torch" if loc in FLAME_ONLY else _kind_of(loc)
	var glow_sum: = Vector3.ZERO
	var glow_col: = Vector3.ZERO
	var glow_n: = 0
	var fire_min: = Vector3(INF, INF, INF)
	var fire_max: = Vector3( - INF, - INF, - INF)
	var model_min: = Vector3(INF, INF, INF)
	var model_max: = Vector3( - INF, - INF, - INF)
	var fiery: = kind in ["fire", "torch", "brazier"]
	var particles: = PARTICLE_FIRES and fiery
	if not d.is_empty():
		var raw_cats: Array = _wlm2(d) if d.slice(0, 4).get_string_from_ascii() == "WLM2" else _lm(d)
		if lift_enabled and kind == "":
			lift_coplanar(raw_cats)
		var paired: = paired_faces(raw_cats)
		var solid_top: = INF
		for raw_cat in raw_cats:
			if fiery and raw_cat[0] == MAIN:
				for v in raw_cat[1]:
					solid_top = minf(solid_top, v.y)
		for raw_ci in raw_cats.size():
			var raw_cat: Array = raw_cats[raw_ci]
			var ckey: int = raw_cat[0]
			var pos: PackedVector3Array = raw_cat[1]
			var nrm: PackedVector3Array = raw_cat[2]
			var rgb: PackedByteArray = raw_cat[3]
			var vi: PackedInt32Array = raw_cat[4]
			var uv: PackedVector2Array = raw_cat[5]
			pos = lift_shallow(pos)
			var n: = pos.size()
			var top: = INF
			var bottom: = - INF
			if fiery:
				for v in pos:
					model_min = model_min.min(v)
					model_max = model_max.max(v)
					top = minf(top, v.y)
					bottom = maxf(bottom, v.y)


			var translucent_flame: = fiery and ckey < 0 and ckey > -256 and is_finite(solid_top) and top < solid_top - 8.0 and bottom <= solid_top + 16.0
			var col: = PackedColorArray()
			col.resize(n)
			var flame_faces: = PackedInt32Array()
			var flame_base: = -1000000000.0
			for f in n / 3:
				var i: = f * 3
				var c: = Color(rgb[i] / 255.0, rgb[i + 1] / 255.0, rgb[i + 2] / 255.0)
				var gl: = _glow(kind, c) if (kind != "" and ckey == MAIN and not loc in TORCH_STANDS and not loc in CANDLE_STANDS) else 0
				if translucent_flame:
					gl = 2
				if gl > 0:
					c = c.lerp(Color(1.0, 0.86, 0.58), 0.35 if gl == 1 else 0.15)
					c.a = GLOW_FLICKER if gl == 2 else GLOW_STEADY
					glow_sum += (pos[i] + pos[i + 1] + pos[i + 2]) / 3.0
					glow_col += Vector3(c.r, c.g, c.b)
					glow_n += 1
					if gl == 2:
						flame_faces.append(i)
						for j in 3:
							fire_min = fire_min.min(pos[i + j])
							fire_max = fire_max.max(pos[i + j])
						flame_base = maxf(flame_base, maxf(pos[i].y, maxf(pos[i + 1].y, pos[i + 2].y)))

				if gl == 0 and (shape >= 4 and shape <= 8 or shape >= 40 and shape < 100 or shape == 22):
					c.a = DECAL_MARK
				if gl == 0 and paired.has(Vector2i(raw_ci, i)):
					c.a = PAIRED_DECAL_MARK if c.a == DECAL_MARK else PAIRED_MARK
				if gl == 0 and is_roof_piece(loc, shape):
					var face: = (pos[i + 1] - pos[i]).cross(pos[i + 2] - pos[i])
					if face.length_squared() > 0.001 and absf(face.normalized().y) < 0.01:
						c.a = ROOF_INFILL_MARK
				col[i] = c
				col[i + 1] = c
				col[i + 2] = c



				var t: = pos[i + 1]
				pos[i + 1] = pos[i + 2]
				pos[i + 2] = t
				t = nrm[i + 1]
				nrm[i + 1] = nrm[i + 2]
				nrm[i + 2] = t
				var tv: = vi[i + 1]
				vi[i + 1] = vi[i + 2]
				vi[i + 2] = tv
				if not uv.is_empty():
					var tu: = uv[i + 1]
					uv[i + 1] = uv[i + 2]
					uv[i + 2] = tu
			for i in flame_faces:
				for j in 3:
					var fc: = col[i + j]


					fc.a = GLOW_FLICKER_LOW + (0.1 * clampf((flame_base - pos[i + j].y) / 128.0, 0.0, 1.0) if particles else 0.0)
					col[i + j] = fc
			if particles and not flame_faces.is_empty():

				var kept: = {"key": ckey, "pos": PackedVector3Array(), "nrm": PackedVector3Array(), "col": PackedColorArray(), "vi": PackedInt32Array(), "uv": PackedVector2Array()}
				for i in n:
					if col[i].a < 0.4 or loc in FLAME_ONLY:
						continue
					kept["pos"].append(pos[i])
					kept["nrm"].append(nrm[i])
					kept["col"].append(col[i])
					kept["vi"].append(vi[i])
					if not uv.is_empty():
						kept["uv"].append(uv[i])
				cats.append(kept)
			else:
				cats.append({"key": ckey, "pos": pos, "nrm": nrm, "col": col, "vi": vi, "uv": uv})
	var fire: Array = []
	if loc in CANDLE_STANDS and not cats.is_empty():
		fire = [Vector3(0, -160, 0), 0.025, 0.13]
		glow_sum = Vector3(0, -165, 0)
		glow_col = Vector3(1.0, 0.75, 0.35)
		glow_n = 1
	elif PARTICLE_FIRES and loc in TORCH_STANDS and is_finite(model_min.y):
		var top: = Vector3((model_min.x + model_max.x) * 0.5, model_min.y, (model_min.z + model_max.z) * 0.5)
		fire = [top, 0.14, 0.55]
		glow_sum = top + Vector3(0, -28, 0)
		glow_col = Vector3(1.0, 0.62, 0.25)
		glow_n = 1
	elif particles and is_finite(fire_min.y):
		fire = [Vector3((fire_min.x + fire_max.x) * 0.5, fire_max.y, (fire_min.z + fire_max.z) * 0.5), 
			clampf(maxf(fire_max.x - fire_min.x, fire_max.z - fire_min.z) / 256.0, 0.08, 1.2), 
			clampf((fire_max.y - fire_min.y) / 128.0, 0.25, 2.5)]
	_mutex.lock()
	_lib[key] = cats
	if glow_n > 0:
		var avg: = glow_col / float(glow_n)
		_light_info[key] = {"kind": kind, "at": glow_sum / float(glow_n), "color": Color(avg.x, avg.y, avg.z), "faces": glow_n, "fire": fire, 
			"wicks": CANDLE_WICKS if loc in CANDLE_STANDS else []}
	_mutex.unlock()
	return cats



static func placed_light(li: Dictionary, xf: Transform3D) -> Array:
	var row: Array = [xf * (li["at"] as Vector3), li["kind"], li["color"], li["faces"]]
	var fire: Array = li.get("fire", [])
	if not fire.is_empty():
		row.append([xf * (fire[0] as Vector3), float(fire[1]) * maxf(xf.basis.x.length(), xf.basis.z.length()) * 128.0, 
			float(fire[2]) * xf.basis.y.length() * 128.0])
		var wicks: Array = []
		for wick in li.get("wicks", []):
			wicks.append(xf * (wick as Vector3))
		row.append(wicks)
	return row




static func gives_light(loc: int) -> bool:
	return loc in FLAME_ONLY or loc in CANDLE_STANDS or _kind_of(loc) != ""




static var _roof_locs: = {}
static var _roof_locs_read: = false
static func is_roof_piece(loc: int, shape: int) -> bool:
	if shape >= 12 and shape <= 17:
		return true
	if shape != 10 and shape != 11:
		return false
	if not _roof_locs_read:
		_mutex.lock()
		if not _roof_locs_read:
			var ids = JSON.parse_string(Bundle.text("res://assets/world/roof_locs.json"))
			if ids is Array:
				for id in ids:
					_roof_locs[int(id)] = true
			_roof_locs_read = true
		_mutex.unlock()
	return _roof_locs.has(loc)


static func _kind_of(loc: int) -> String:
	_mutex.lock()
	if not _light_kinds_loaded:
		_light_kinds_loaded = true
		var f: = FileAccess.open("res://light_locs.json", FileAccess.READ)
		if f != null:
			var j = JSON.parse_string(f.get_as_text())
			if j is Dictionary:
				_light_kinds = j
	var k: String = _light_kinds.get(str(loc), "")
	_mutex.unlock()
	return k



static func _glow(kind: String, c: Color) -> int:
	var v: = maxf(c.r, maxf(c.g, c.b))
	var mn: = minf(c.r, minf(c.g, c.b))
	var sat: = (v - mn) / maxf(v, 0.001)
	var hue: = c.h
	match kind:
		"lamp", "lantern", "chandelier":
			if (v > 0.78 and sat < 0.32) or (hue > 0.08 and hue < 0.2 and sat > 0.35 and v > 0.6):
				return 1
		"candle":
			if sat > 0.6 and hue > 0.05 and hue < 0.17 and v > 0.85:
				return 1
		"torch", "brazier":
			if sat > 0.45 and v > 0.6 and (hue < 0.32 or hue > 0.45):
				return 2
		"fire":
			if sat > 0.2 and v > 0.5:
				return 2
		"hearth":
			if sat > 0.5 and v > 0.6 and (hue < 0.13 or hue > 0.97):
				return 2
	return 0



static func add_to(root: Node, loc_path: String, asset_dir: String) -> void :
	var d: = _unpack(loc_path)
	if d.size() < 16 or d.slice(0, 3).get_string_from_ascii() != "RP1":
		return
	var p: = 4
	var ln: = d[p]
	var dir: = asset_dir + "/" + d.slice(p + 1, p + 1 + ln).get_string_from_ascii()
	p += 1 + ln
	var nk: = d.decode_u32(p)
	p += 4
	var keys: Array = []
	for _i in nk:
		keys.append(Vector2i(d.decode_s32(p), d.decode_s32(p + 4)))
		p += 8
	var count: = d.decode_u32(p)
	p += 4
	var rows: = d.slice(p, p + count * 52).to_float32_array()
	p += count * 52
	var contour: = {}
	var nc: = d.decode_u32(p)
	p += 4
	for _i in nc:
		var idx: = d.decode_u32(p)
		var v: = d.decode_u32(p + 4)
		p += 8
		contour[idx] = [d.slice(p, p + v * 4).to_float32_array(), d.slice(p + v * 4, p + v * 16).to_vector3_array()]
		p += v * 16
	var acc: = {}
	var lights: Array = []
	for i in count:
		var o: = i * 13
		var k: Vector2i = keys[int(rows[o])]
		var cats: = _entry(dir, k.x, k.y)
		if cats.is_empty():
			continue
		var basis: = Basis(Vector3(rows[o + 1], rows[o + 2], rows[o + 3]), Vector3(rows[o + 4], rows[o + 5], rows[o + 6]), 
			Vector3(rows[o + 7], rows[o + 8], rows[o + 9]))
		var xf: = Transform3D(basis, Vector3(rows[o + 10], rows[o + 11], rows[o + 12]))
		var nxf: = Transform3D(basis.orthonormalized(), Vector3.ZERO)
		var cinfo = contour.get(i)
		_mutex.lock()
		var li = _light_info.get("%s/%d_%d" % [dir, k.x, k.y])
		_mutex.unlock()
		if li != null:
			lights.append(placed_light(li, xf))
		for cat in cats:
			var pos: PackedVector3Array = xf * (cat["pos"] as PackedVector3Array)
			var nrm: PackedVector3Array = nxf * (cat["nrm"] as PackedVector3Array)
			if cinfo != null:
				var dy: PackedFloat32Array = cinfo[0]
				var nv: PackedVector3Array = cinfo[1]
				var vi: PackedInt32Array = cat["vi"]
				for j in pos.size():
					var vk: = vi[j]
					var pv: = pos[j]
					pv.y += dy[vk]
					pos[j] = pv
					nrm[j] = nv[vk]
			var ck: = Vector3i(int(cat["key"]), int(floor(xf.origin.x / CHUNK)), int(floor(xf.origin.z / CHUNK)))
			var a = acc.get(ck)
			if a == null:
				a = {"pos": [], "nrm": [], "col": [], "uv": []}
				acc[ck] = a
			a["pos"].append(pos)
			a["nrm"].append(nrm)
			a["col"].append(cat["col"])
			if not (cat["uv"] as PackedVector2Array).is_empty():
				a["uv"].append(cat["uv"])
	for ckey in acc:
		var a: Dictionary = acc[ckey]
		var pos: = PackedVector3Array()
		var nrm: = PackedVector3Array()
		var col: = PackedColorArray()
		var uv: = PackedVector2Array()
		for c in a["pos"]:
			pos.append_array(c)
		for c in a["nrm"]:
			nrm.append_array(c)
		for c in a["col"]:
			col.append_array(c)
		for c in a["uv"]:
			uv.append_array(c)
		if pos.is_empty():
			continue
		var arrays: = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pos
		arrays[Mesh.ARRAY_NORMAL] = nrm
		arrays[Mesh.ARRAY_COLOR] = col
		if not uv.is_empty():
			arrays[Mesh.ARRAY_TEX_UV] = uv
		var mesh: = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mi: = MeshInstance3D.new()
		mi.mesh = mesh
		mi.name = ("objects_inst_%d_%d" % [ckey.y, ckey.z]) if ckey.x == MAIN else ("objtex_%d_inst_%d_%d" % [ckey.x, ckey.y, ckey.z])
		root.add_child(mi)
	if not lights.is_empty():
		root.set_meta("lights", lights)
