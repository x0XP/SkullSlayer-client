extends RefCounted










const FRAMES: = 16
const TICKS: = 2.0
const HIND: = [0.0, 0.08]
const FRONT: = [0.46, 0.56]
const SWING: = 1.3
const PITCH: = 0.11
const LIFT: = 0.05
const LEAN: = 0.12

static var _built: = {}



static func add_gallop(ch: Node3D, walk: String, by_feet: = true, gain: = 1.0) -> bool:
	var lib: Dictionary = ch.lib
	if lib.has("pager") or not lib.has("tex") or not ch.anims.has(walk) or ch.anims.has("gallop"):
		return ch.anims.has("gallop")
	var key: String = ch._lib_name + ":" + walk + (":feet" if by_feet else "") + ":%.2f" % gain
	if not _built.has(key):
		_built[key] = _build(lib, ch.mi.mesh, walk, by_feet, gain)
	var out: Dictionary = _built[key]
	if out.is_empty():
		return false
	ch.lib = out
	ch.anims = out["anims"]
	for m in ch._pose_mats.values():
		ch.bind_anim(m, out["tex"])
	return true


static func _build(lib: Dictionary, mesh: ArrayMesh, walk_name: String, by_feet: bool, gain: = 1.0) -> Dictionary:
	var img: Image = lib["tex"].get_image()
	if img == null or img.is_empty() or int(lib["tex"].get_meta("tiles", 1)) != 1:
		return {}
	var walk: Dictionary = lib["anims"][walk_name]
	var w0: = int(walk["start"])
	var wn: = int(walk["count"])
	if wn < 4:
		return {}

	var sum: = {}
	var cnt: = {}
	var lo: = Vector3(INF, INF, INF)
	var hi: = - lo
	for s in mesh.get_surface_count():
		var arr: Array = mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		for i in verts.size():
			var sl: = int(uvs[i].x)
			sum[sl] = sum.get(sl, Vector3.ZERO) + verts[i]
			cnt[sl] = cnt.get(sl, 0) + 1
			lo = lo.min(verts[i])
			hi = hi.max(verts[i])
	var height: = - lo.y
	var mid_z: = 0.0
	var mid_n: = 0
	var legs: = [[], [], [], []]
	var under: = {}
	for sl in sum:
		var c: Vector3 = sum[sl] / cnt[sl]
		if - c.y < height * 0.42:
			under[sl] = c
		else:
			mid_z += c.z * cnt[sl]
			mid_n += cnt[sl]
	mid_z /= maxf(1.0, mid_n)
	for sl in under:
		var c: Vector3 = under[sl]
		var front: = c.z < mid_z
		var right: = c.x > 0.0
		legs[(2 if front else 0) + (1 if right else 0)].append(sl)
	if legs[0].is_empty() or legs[1].is_empty() or legs[2].is_empty() or legs[3].is_empty():


		var lz: = INF
		var hz: = - INF
		for sl in under:
			lz = minf(lz, (under[sl] as Vector3).z)
			hz = maxf(hz, (under[sl] as Vector3).z)
		if hz - lz > (hi.z - lo.z) * 0.4:
			legs = [[], [], [], []]
			for sl in under:
				var c: Vector3 = under[sl]
				legs[(2 if c.z < (lz + hz) / 2.0 else 0) + (1 if c.x > 0.0 else 0)].append(sl)



	var mid_x: = (hi.x - lo.x) * 0.03
	var feet: = []
	for l in legs:
		var foot = null
		for sl in l:
			if by_feet and absf((under[sl] as Vector3).x) < mid_x:
				continue

			if foot == null or (under[sl] as Vector3).y > (under[foot] as Vector3).y:
				foot = sl
		feet.append(foot)
	if by_feet and not feet.has(null):
		var reach: = maxf(hi.x - lo.x, hi.z - lo.z) * 0.3
		legs = [[], [], [], []]
		for sl in under:
			var c: Vector3 = under[sl]
			if absf(c.x) < mid_x:
				continue
			var best: = -1
			var bd: = INF
			for k in 4:
				var fc: Vector3 = under[feet[k]]
				var d: = Vector2(c.x - fc.x, c.z - fc.z).length()
				if d < bd:
					bd = d
					best = k
			if bd <= reach:
				legs[best].append(sl)
	var biped: = false
	for l in legs:
		if l.is_empty():
			biped = true
	if biped:
		legs = [[], []]
		for sl in under:
			legs[1 if (under[sl] as Vector3).x > 0.0 else 0].append(sl)
		if legs[0].is_empty() or legs[1].is_empty():
			return {}


	var swing: = []
	for l in legs:
		var zs: = PackedFloat32Array()
		for f in wn:
			var z: = 0.0
			for sl in l:
				z += (_xf(img, sl, w0 + f) * (under[sl] as Vector3)).z
			zs.append(z)
		swing.append(zs)
	var strides: = 1
	var best_m: = _power(swing, wn, 1)
	for k in range(2, 5):
		if wn >= 4 * k and _power(swing, wn, k) > best_m * 1.5:
			strides = k
			best_m = _power(swing, wn, k)

	var phase: = []
	for zs in swing:
		var cs: = 0.0
		var sn: = 0.0
		for f in wn:
			var a: = TAU * strides * f / wn
			cs += zs[f] * cos(a)
			sn += zs[f] * sin(a)
		phase.append(atan2(sn, cs) / TAU)
	var want: = [0.0, 0.5] if biped else [HIND[0], HIND[1], FRONT[0], FRONT[1]]
	var shift: = {}
	for k in legs.size():
		var d: float = phase[k] - phase[0] - want[k]
		for sl in legs[k]:
			shift[sl] = d
	var slot_count: = img.get_width() / 3

	var mean: = {}
	for sl in shift:
		var acc: = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
		for f in wn:
			var x: = _xf(img, sl, w0 + f)
			acc[0] += x.basis.x
			acc[1] += x.basis.y
			acc[2] += x.basis.z
			acc[3] += x.origin
		mean[sl] = Transform3D(Basis(acc[0] / wn, acc[1] / wn, acc[2] / wn), acc[3] / wn)
	var pivot: = Vector3(0, - height * 0.6, mid_z)
	var rows: = img.get_height()
	var out: = Image.create(img.get_width(), rows + FRAMES, false, img.get_format())
	out.blit_rect(img, Rect2i(0, 0, img.get_width(), rows), Vector2i.ZERO)
	for g in FRAMES:
		var t: = float(g) / FRAMES
		var pitch: = LEAN if biped else PITCH * sin(TAU * t)
		var rock: = Transform3D(Basis(Vector3.RIGHT, pitch), Vector3.ZERO)
		rock = Transform3D(Basis(), pivot) * rock * Transform3D(Basis(), - pivot)
		rock.origin.y -= height * LIFT * (absf(sin(TAU * t)) if biped else maxf(0.0, sin(TAU * (t - 0.2))))
		for sl in slot_count:
			var x: Transform3D
			if shift.has(sl):
				x = _sample(img, sl, w0, wn, (t + float(shift[sl])) / strides)
				var m: Transform3D = mean[sl]
				var sw: = SWING * gain
				x = Transform3D(Basis(m.basis.x + (x.basis.x - m.basis.x) * sw, m.basis.y + (x.basis.y - m.basis.y) * sw, 
					m.basis.z + (x.basis.z - m.basis.z) * sw), m.origin + (x.origin - m.origin) * sw)
			else:
				x = _sample(img, sl, w0, wn, t / strides)
			x = rock * x
			_put(out, sl, rows + g, x)
	var anims: Dictionary = (lib["anims"] as Dictionary).duplicate()
	var delays: = []
	for g in FRAMES:
		delays.append(TICKS)
	anims["gallop"] = {"delays": delays, "start": rows, "count": FRAMES, "loop": true, "seq": -1}
	var tex: = ImageTexture.create_from_image(out)
	var res: = lib.duplicate()
	res["tex"] = tex
	res["anims"] = anims
	res["frames"] = rows + FRAMES
	res["strides"] = strides
	return res



static func _power(swing: Array, n: int, k: int) -> float:
	var total: = 0.0
	for zs in swing:
		var cs: = 0.0
		var sn: = 0.0
		for f in n:
			var a: = TAU * k * f / n
			cs += zs[f] * cos(a)
			sn += zs[f] * sin(a)
		total += sqrt(cs * cs + sn * sn)
	return total



static func _sample(img: Image, sl: int, w0: int, wn: int, t: float) -> Transform3D:
	var p: = fposmod(t, 1.0) * wn
	var a: = int(p) % wn
	var b: = (a + 1) % wn
	var u: = p - floorf(p)
	var xa: = _xf(img, sl, w0 + a)
	var xb: = _xf(img, sl, w0 + b)
	return Transform3D(Basis(xa.basis.x.lerp(xb.basis.x, u), xa.basis.y.lerp(xb.basis.y, u), xa.basis.z.lerp(xb.basis.z, u)), xa.origin.lerp(xb.origin, u))



static func _xf(img: Image, sl: int, row: int) -> Transform3D:
	var r0: = img.get_pixel(sl * 3, row)
	var r1: = img.get_pixel(sl * 3 + 1, row)
	var r2: = img.get_pixel(sl * 3 + 2, row)
	return Transform3D(Basis(Vector3(r0.r, r1.r, r2.r), Vector3(r0.g, r1.g, r2.g), Vector3(r0.b, r1.b, r2.b)), Vector3(r0.a, r1.a, r2.a))


static func _put(img: Image, sl: int, row: int, x: Transform3D) -> void :
	var b: = x.basis
	img.set_pixel(sl * 3, row, Color(b.x.x, b.y.x, b.z.x, x.origin.x))
	img.set_pixel(sl * 3 + 1, row, Color(b.x.y, b.y.y, b.z.y, x.origin.y))
	img.set_pixel(sl * 3 + 2, row, Color(b.x.z, b.y.z, b.z.z, x.origin.z))
