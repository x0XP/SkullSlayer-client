extends RefCounted










const POSES: = 14.0
const LIFE: = 0.75
const WARN: = 22
const GHOSTS: = [1.0, 0.42, 0.24, 0.12]
const SPLIT: = 0.62
const TOP: = Vector3(0, 2.75, 0)
const BODY: = Vector3(0, 1.05, 0)

const PAL: = {
	"fire": [Color("ffe9a0"), Color("f39a2c"), Color("6e3526"), Color("7a6d55")], 
	"ice": [Color("eafaff"), Color("6fcbe6"), Color("2f6f9c"), Color("9fd3e6"), "icicle"], 
	"storm": [Color("f3ecfa"), Color("9a86c8"), Color("443a6e")], 
	"venom": [Color("dfe08c"), Color("7f9a34"), Color("343f1a")], 
	"smoke": [Color("ffc46a"), Color("a0522a"), Color("2f2723"), Color("6a5d4c"), "splinter"], 
	"shadow": [Color("b9a0e6"), Color("4d3384"), Color("170d2b"), Color("4a4260"), "blade"], 
	"blood": [Color("f07a5c"), Color("9c1c17"), Color("3d080a"), Color("7c1512"), "drop"], 
	"zaros": [Color("e3c2ff"), Color("7d38c4"), Color("260d44"), Color("5a2a8c"), "lance"], 
	"rot": [Color("dfe08c"), Color("7f9a34"), Color("343f1a"), Color("5d6a2c"), "thorn"], 
	"ember": [Color("ffe2a0"), Color("c8862c"), Color("4a3018"), Color("6a5d4c"), "hook"], 
}
const KINDS: = [["lumps", "fire"], ["wedges", "ice"], ["bolt", "storm"], ["ball", "venom"]]

static var _baked: = {}
static var _mat: StandardMaterial3D




class Pose:
	var v: = PackedVector3Array()
	var c: = PackedColorArray()
	var rng: = RandomNumberGenerator.new()

	func tri(a: Vector3, b: Vector3, d: Vector3, col: Color, al: float, shade: = true) -> void :
		var n: = (b - a).cross(d - a)
		if al <= 0.02 or n.length_squared() < 1e-12:
			return
		var k: = 0.86 + 0.2 * absf(n.normalized().dot(Vector3(0.35, 0.8, 0.48))) if shade else 1.0
		for p in [a, b, d]:
			v.append(p)
			c.append(Color(minf(col.r * k, 1.0), minf(col.g * k, 1.0), minf(col.b * k, 1.0), minf(al, 1.0)))

	func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color, al: float, shade: = true) -> void :
		tri(a, b, d, col, al, shade)
		tri(a, d, e, col, al, shade)


	func lump(at: Vector3, r: float, seed_: int, col: Color, al: float, tall: = 0.9) -> void :
		rng.seed = seed_
		var rings: = []
		for i in 5:
			var th: = PI * i / 4.0
			var ring: = []
			for k in 7:
				var w: = TAU * k / 7.0 + i * 0.45
				var j: = rng.randf_range(0.88, 1.1) if i > 0 and i < 4 else 1.0
				ring.append(at + Vector3(sin(w) * sin(th), cos(th) * tall, cos(w) * sin(th)) * r * j)
			rings.append(ring)
		for i in 4:
			for k in 7:
				quad(rings[i][k], rings[i + 1][k], rings[i + 1][(k + 1) % 7], rings[i][(k + 1) % 7], col, al)


	func wedge(at: Vector3, dir: Vector3, h: float, w: float, col: Color, al: float, sides: = 4, belly: = 0.25) -> void :
		var f: = dir.normalized()
		var s: = f.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		var t: = f.cross(s)
		for k in sides:
			var p: = (s * sin(TAU * k / sides) + t * cos(TAU * k / sides)) * w
			var q: = (s * sin(TAU * (k + 1) / sides) + t * cos(TAU * (k + 1) / sides)) * w
			var up: = at + f * h * belly
			quad(at + p * 0.6, at + q * 0.6, up + q, up + p, col, al)
			tri(up + p, up + q, at + f * h, col, al)


	func slab(q: float, seed_: int, col: Color) -> void :
		if q <= 0.0 or q >= 1.0:
			return
		rng.seed = seed_
		var a: = rng.randf() * TAU
		var s: = rng.randf_range(0.13, 0.24)
		var at: = Vector3(rng.randf_range(-0.3, 0.3) * q, 4.0 * rng.randf_range(0.9, 1.7) * q * (1.0 - q), 0.45 * q)
		var b: = Basis.from_euler(Vector3(a + q * 5.0, a * 2.0, q * 4.0))
		var up: = b * Vector3(0, s * 0.45, 0)
		var al: = minf(1.0, (1.0 - q) / 0.3)
		for k in 5:
			var p: = b * (Vector3(sin(TAU * k / 5.0), 0, cos(TAU * k / 5.0)) * s) + at
			var p2: = b * (Vector3(sin(TAU * (k + 1) / 5.0), 0, cos(TAU * (k + 1) / 5.0)) * s) + at
			tri(at + up, p + up, p2 + up, col, al)
			quad(p, p2, p2 + up, p + up, col.darkened(0.35), al)

	func bolt(a: Vector3, b: Vector3, n: int, amp: float, seed_: int, w: float, pal: Array, al: float) -> void :
		rng.seed = seed_
		var pts: = [a]
		for i in range(1, n):
			pts.append(a.lerp(b, float(i) / n) + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * amp)
		pts.append(b)
		for lay in 2:
			for i in n:
				var wa: float = w * (1.0 if lay == 0 else 0.45) * (0.5 + 0.9 * i / pts.size())
				var wb: float = w * (1.0 if lay == 0 else 0.45) * (0.5 + 0.9 * (i + 1) / pts.size())
				for s in [Vector3(1, 0, 0), Vector3(0, 0, 1)]:
					quad(pts[i] - s * wa, pts[i] + s * wa, pts[i + 1] + s * wb, pts[i + 1] - s * wb, pal[1 - lay], al * (0.55 if lay == 0 else 0.95), false)


	func puff(at: Vector3, r: float, pal: Array, seed_: int, h: float) -> void :
		lump(at, r, seed_, pal[2], 0.26 * (1.0 - smoothstep(0.45, 1.0, h)))
		lump(at, r * 0.72, seed_, pal[1], 0.48 * (1.0 - smoothstep(0.28, 0.7, h)))
		lump(at, r * 0.45, seed_, pal[0], 0.82 * (1.0 - smoothstep(0.08, 0.38, h)))


static func st(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)



static func _draw(kind: String, p: Array, variant: int, u: float, h: float) -> Pose:
	var b: = Pose.new()
	match kind:
		"lumps":
			if h >= 0.0:
				var g: = 0.45 + 0.75 * sqrt(h)
				var big: float = [0.62, 0.46, 0.54][variant]
				var at: = Vector3(0, 0.3 + (1.1 if variant == 0 else 0.7) * h, 0)
				b.lump(at, big * g * 1.08, 40 + variant, p[2], 0.42 * st(0.1, 0.3, h) * (1.0 - st(0.65, 1.0, h)), 1.15)
				b.lump(at, big * g * 0.84, 40 + variant, p[1], 0.75 * (1.0 - st(0.35, 0.8, h)), 1.15)
				b.lump(at, big * g * 0.55, 40 + variant, p[0], 0.95 * (1.0 - st(0.15, 0.5, h)), 1.15)
				b.slab(h, 9 + variant, p[3])
		"wedges":
			var tall: = 0.95 + 0.4 * variant
			var up: = 0.14 * st(0.65, 1.0, u) if h < 0.0 else lerpf(0.55, 1.0, st(0.0, 0.16, h))
			var gone: = st(0.5, 1.0, h)
			var dir: = Vector3(0, 1, 0.42)
			if up > 0.01:
				b.wedge(Vector3.ZERO, dir, tall * up * 1.1, 0.336 * (1.0 + 0.5 * gone), p[2], 0.24 * (1.0 - gone))
				b.wedge(Vector3.ZERO, dir, tall * up, 0.24 * (1.0 + 0.25 * gone), p[1], 0.62 * (1.0 - gone))
				b.wedge(Vector3.ZERO, dir, tall * up * 0.72, 0.108, p[0], 0.95 * (1.0 - gone))
			b.slab(h, 4 + variant, p[3])
		"bolt":
			if h < 0.0:
				for i in 3:
					var a: = TAU * i / 3.0 + u * 7.0
					var y: = fposmod(u * 2.2 + i * 0.37, 1.0) * 1.7
					var r: = lerpf(0.85, 0.45, u)
					b.bolt(Vector3(sin(a) * r, y, cos(a) * r), Vector3(sin(a + 1.3) * r, y + 0.45, cos(a + 1.3) * r), 3, 0.12, int(u * 160.0) + i, 0.05 + 0.03 * u, p, 0.9 * st(0.05, 0.3, u))
			else:
				var al: = 1.0 - st(0.3, 0.8, h)
				var g: = 0.5 + sqrt(h)
				b.bolt(Vector3(0.5, 6.5, 0.3), Vector3(0, 1.0, 0), 8, 0.32, 21 + int(h * 3.0), lerpf(0.13, 0.3, st(0.0, 0.18, h)) * (1.0 - 0.6 * st(0.4, 0.9, h)), p, al)
				for i in 2:
					b.bolt(Vector3(0.4, 4.6 - i, 0), Vector3(1.2 if i else -1.3, 1.5, -0.7 if i else 0.5), 5, 0.25, 60 + i + int(h * 10.0), 0.05, p, al * 0.7)
				for i in 8:
					var d: = Vector3(sin(TAU * i / 8.0), 0, cos(TAU * i / 8.0))
					b.wedge(Vector3(0, 0.95, 0) + d * 0.3 * g, d + Vector3(0, 0.55 if i % 2 else -0.55, 0), 0.9 * g, 0.14, p[1], 0.75 * (1.0 - st(0.35, 0.9, h)), 3)
				b.puff(Vector3(0, 0.95, 0), g, p, 8, h)
		"ball":
			for ghost: int in [3, 2, 1, 0]:
				var w: = (u if h < 0.0 else 1.0 + h * LIFE / 1.6) - ghost * 0.045
				var past: = maxf(w - 1.0, 0.0) * 1.6 / LIFE / 0.45
				if w < SPLIT or past >= 1.0:
					continue
				var q: = minf((w - SPLIT) / (1.0 - SPLIT), 1.0)
				for i in 6:
					var a: = TAU * i / 6.0 + 0.3
					var hang: = BODY + Vector3(sin(a) * 1.15, 0.75, cos(a) * 1.15)
					var d: = (BODY - hang).normalized()
					var at: = (TOP.lerp(hang, st(0.0, 0.5, q)) if q < 0.5 else hang.lerp(BODY, pow((q - 0.5) / 0.5, 2.0))) + d * past * 1.1
					var al: float = GHOSTS[ghost] * (1.0 - past)
					_dart(b, p, at, d, al, ghost > 0)
			if h >= 0.0:
				var g: = 0.45 + 0.6 * sqrt(h)
				b.puff(BODY, 1.1 * g, p, 6, h)
				for i in 6:
					var a: = TAU * i / 6.0
					b.lump(BODY + Vector3(sin(a) * 0.9 * g, 0.9 * h * (1 + i % 2), cos(a) * 0.9 * g), 0.11, i, p[1], 0.8 * (1.0 - st(0.5, 1.0, h)))
		"ring":
			var k: = minf(u * 1.4, 1.0) if h < 0.0 else 1.0
			for i in 6:
				var a: = TAU * i / 6.0
				var o: = Vector3(sin(a), 0, cos(a))
				var at: = o * (0.95 + (1.0 - k) * 0.8) + Vector3(0, 0.55 + 0.35 * (i % 2), 0)
				var up: = (Vector3.UP - o * 0.12).normalized()
				var g: = 1.0 + 0.3 * maxf(h, 0.0)
				b.wedge(at, up, 1.375 * g, 0.34 * g, p[2], 0.26 * k * (1.0 - st(0.45, 1.0, h)), 5, 0.35)
				b.wedge(at, up, 1.25 * g, 0.25 * g, p[1], 0.62 * k * (1.0 - st(0.28, 0.7, h)), 5, 0.35)
				b.wedge(at + up * 0.125, up, 0.875, 0.1, p[0], 0.9 * k * (1.0 - st(0.08, 0.38, h)), 5, 0.35)
	return b



static func _dart(b: Pose, p: Array, at: Vector3, d: Vector3, al: float, faint: bool) -> void :
	var s: = d.cross(Vector3.UP).normalized()
	match p[4] if p.size() > 4 else "":
		"splinter":
			b.wedge(at - d * 0.5, d, 0.66, 0.13, p[1], 0.7 * al, 4, 0.6)
			if not faint:
				b.wedge(at - d * 0.55, d, 0.75, 0.2, p[2], 0.45 * al, 4, 0.55)
				b.wedge(at - d * 0.3, d, 0.46, 0.075, p[0], 0.95 * al, 4, 0.6)
		"blade":
			for lay in ([[0.13, p[1], 0.85]] if faint else [[0.19, p[2], 0.35], [0.13, p[1], 0.85], [0.045, p[0], 0.95]]):
				for q in 4:
					var from: = at + s * 0.62 * sin(PI * q / 4.0) - d * lerpf(1.15, -0.1, q / 4.0)
					var to: = at + s * 0.62 * sin(PI * (q + 1) / 4.0) - d * lerpf(1.15, -0.1, (q + 1) / 4.0)
					for e in [s, Vector3.UP]:
						var w0: Vector3 = e * lay[0] * sin(PI * q / 4.0)
						var w1: Vector3 = e * lay[0] * sin(PI * (q + 1) / 4.0)
						b.quad(from - w0, from + w0, to + w1, to - w1, lay[1], lay[2] * al, false)
		"drop":
			b.wedge(at - d * 0.45, d, 0.62, 0.17, p[1], 0.75 * al, 5, 0.12)
			if not faint:
				b.wedge(at - d * 0.375, - d, 0.2, 0.17, p[1], 0.75 * al, 5, 0.05)
				b.wedge(at - d * 0.47, d, 0.42, 0.09, p[0], 0.9 * al, 3, 0.2)
		"icicle":
			b.wedge(at - d * 0.95, d, 1.2, 0.15, p[1], 0.6 * al, 5, 0.25)
			if not faint:
				b.wedge(at - d * 0.85, d, 0.95, 0.075, p[0], 0.95 * al, 5, 0.25)
		"lance":
			b.wedge(at - d * 0.95, d, 1.2, 0.12, p[1], 0.75 * al, 4, 0.75)
			if not faint:
				b.wedge(at - d * 0.7, d, 0.85, 0.06, p[0], 0.95 * al, 4, 0.75)
				for x in [-1.0, 1.0]:
					b.wedge(at - d * 0.12, - d + s * x * 0.75, 0.42, 0.085, p[1], 0.75 * al, 3)
		"thorn":
			b.wedge(at - d * 0.45, d, 0.6, 0.17, p[1], 0.7 * al, 3, 0.12)
			if not faint:
				b.wedge(at - d * 0.4, d, 0.48, 0.08, p[0], 0.95 * al, 3, 0.12)
		"hook":
			b.wedge(at - d, d, 1.1, 0.085, p[1], 0.85 * al, 4, 0.85)
			if not faint:
				b.wedge(at + d * 0.06, - d * 0.35 + s, 0.42, 0.12, p[1], 0.85 * al, 4, 0.1)
				b.wedge(at + s * 0.36, - d - s * 0.1, 0.5, 0.11, p[1], 0.85 * al, 4, 0.1)
				b.wedge(at - d * 0.75, d, 0.75, 0.04, p[0], 0.95 * al, 4, 0.8)
		_:
			b.wedge(at - d * 0.62, d, 0.82, 0.14, p[1], 0.6 * al, 3, 0.7)
			b.wedge(at - d * 0.5, d, 0.62, 0.075, p[0], 0.95 * al, 3, 0.7)



static func _ball(p: Array, ghost: int) -> Pose:
	var b: = Pose.new()
	var al: float = GHOSTS[ghost]
	b.lump(Vector3.ZERO, 0.46, 2, p[2], 0.3 * al)
	b.lump(Vector3.ZERO, 0.33, 2, p[1], 0.6 * al)
	for i in 7:
		var d: = Vector3(sin(TAU * i / 6.0), 0.25 if i % 2 else -0.25, cos(TAU * i / 6.0)) if i < 6 else Vector3.UP
		b.wedge(d * 0.16, d, 0.42, 0.09, p[1], 0.85 * al, 3)
	if ghost == 0:
		b.lump(Vector3.ZERO, 0.2, 2, p[0], 0.95)
	return b


static func _mesh(b: Pose) -> ArrayMesh:
	var m: = ArrayMesh.new()
	if not b.v.is_empty():
		var arrays: = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = b.v
		arrays[Mesh.ARRAY_COLOR] = b.c
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m



static func bake(kind: String, th: String) -> void :
	if not ready(kind, th):
		_baked[kind + "|" + th] = _make(kind, th)


static func ready(kind: String, th: String) -> bool:
	return _baked.has(kind + "|" + th)


static func _make(kind: String, th: String) -> Dictionary:
	var out: = {"warn": [], "hit": [], "ball": []}
	for variant in (3 if kind in ["lumps", "wedges"] else 1):
		var warn: = []
		if kind != "lumps":
			for i in WARN:
				warn.append(_mesh(_draw(kind, PAL[th], variant, float(i) / WARN, -1.0)))
		var hit: = []
		for i in hits():
			hit.append(_mesh(_draw(kind, PAL[th], variant, 1.0, float(i) / hits())))
		out["warn"].append(warn)
		out["hit"].append(hit)
	if kind == "ball":
		for g in GHOSTS.size():
			out["ball"].append(_mesh(_ball(PAL[th], g)))
	return out



static func warm(kinds: = KINDS) -> int:
	var todo: = kinds.filter( func(k): return not ready(k[0], k[1]))
	if todo.is_empty():
		return -1
	return WorkerThreadPool.add_task( func():
		for k in todo:
			var made: = _make(k[0], k[1])
			( func(): _baked[k[0] + "|" + k[1]] = made).call_deferred())


static func hits() -> int:
	return int(LIFE * POSES)






static func spots(z: Dictionary, open: = Callable(), bodies: = PackedVector4Array(), gap: = 1.15, room: = 0.35) -> Array:
	const EDGE: = 0.35
	var Crack = preload("res://crack_fx.gd")
	var all: = []
	var c: Vector3 = z["c"]
	if z["k"] == "c":
		var r: float = z["r"] * 0.62
		while r > 0.5 or all.is_empty():
			var n: = maxi(3, roundi(TAU * r / gap))
			for i in n:
				var a: = TAU * i / n + 0.4
				all.append(c + Vector3(sin(a), 0, cos(a)) * r)
			r -= gap
	else:
		var low: = Vector2(INF, INF)
		var high: = - low
		var reach: float = z["w"] if z["k"] == "p" else z["r"]
		for p in (z["pts"] if z["k"] == "p" else PackedVector3Array([c])):
			low = low.min(Vector2(p.x, p.z) - Vector2(reach, reach))
			high = high.max(Vector2(p.x, p.z) + Vector2(reach, reach))
		var size: = high - low
		var nx: = maxi(1, floori(size.x / gap))
		var nz: = maxi(1, floori(size.y / gap))
		for i in nx:
			for j in nz:
				all.append(Vector3(low.x + (i + 0.5) * size.x / nx, c.y, low.y + (j + 0.5) * size.y / nz))
	return all.filter( func(p: Vector3):
		for b in bodies:
			if b.z > 0.0 and Vector2(p.x - b.x, p.z - b.y).length() < b.z + EDGE:
				return false
		for i in 8:
			var o: = Vector3(sin(i * PI / 4), 0, cos(i * PI / 4))
			if not Crack.Geo.inside(z, p + o * EDGE) or (open.is_valid() and not open.call(p + o * room)):
				return false
		return true)


static func _piece(root: Node3D) -> MeshInstance3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat.disable_fog = true
	var mi: = MeshInstance3D.new()
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi




static func area(kind: String, th: String, at: Array, centre: Vector3, late: = PackedFloat32Array()) -> Node3D:
	var root: = _root(kind, th)
	root.set_meta("late", late)
	for i in at.size():
		var mi: = _piece(root)
		mi.position = at[i]
		mi.rotation.y = atan2(at[i].x - centre.x, at[i].z - centre.z)
	return root



static func lock(kind: String, th: String) -> Node3D:
	var root: = _root(kind, th)
	for i in (1 + GHOSTS.size() if kind == "ball" else 1):
		_piece(root)
	return root


static func _root(kind: String, th: String) -> Node3D:
	bake(kind, th)
	var root: = Node3D.new()
	root.set_meta("baked", _baked[kind + "|" + th])
	root.set_meta("kind", kind)
	root.set_meta("pose", -99)
	root.set_meta("late", PackedFloat32Array())
	return root



static func _pose(u: float, secs: float, held: float, late: float) -> int:
	if u < 1.0:
		return clampi(int(held * WARN), 0, WARN - 1)
	var gone: = (u - 1.0) * secs - late
	return WARN + int(gone * POSES) if gone >= 0.0 else WARN - 1



static func drive(root: Node3D, u: float, secs: float, from_at: = Vector3.ZERO, to_at: = Vector3.ZERO) -> bool:
	var baked: Dictionary = root.get_meta("baked")
	var kind: String = root.get_meta("kind")
	var held: = floorf(u * secs * POSES) / maxf(secs * POSES, 0.01)
	var locks: = kind in ["bolt", "ball", "ring"]
	var late: PackedFloat32Array = root.get_meta("late")
	var pose: = _pose(u, secs, held, 0.0)
	var over: = pose >= WARN + hits()
	if pose != int(root.get_meta("pose")) or not late.is_empty():
		root.set_meta("pose", pose)
		for i in (1 if locks else root.get_child_count()):
			var at: = pose if late.is_empty() else _pose(u, secs, held, late[i])
			over = over and at >= WARN + hits()
			var set_: Array = baked["warn" if at < WARN else "hit"][0 if locks else i % 3]
			at -= 0 if at < WARN else WARN
			var mesh: ArrayMesh = set_[at] if at < set_.size() else null
			var mi: = root.get_child(i) as MeshInstance3D
			if mi.mesh != mesh:
				mi.mesh = mesh
	if locks:
		(root.get_child(0) as Node3D).position = to_at
	if kind == "ball":
		for g in GHOSTS.size():
			var b: = root.get_child(1 + g) as MeshInstance3D
			var w: = held - g * 0.045
			b.visible = w > 0.0 and w < SPLIT and u < 1.0
			if b.visible:
				var fly: = st(0.15, 0.6, w)
				b.mesh = baked["ball"][g]
				b.position = from_at.lerp(to_at + TOP, fly) + Vector3(0, sin(fly * PI) * 0.6, 0)
				b.scale = Vector3.ONE * maxf(st(0.0, 0.16, w), 0.01)
				b.rotation.y = w * 9.0
	return over



static func sample(root: Node3D) -> void :
	var b: = Pose.new()
	b.lump(Vector3.ZERO, 0.1, 1, Color.BLACK, 0.5)
	var mi: = _piece(root)
	mi.mesh = _mesh(b)
	mi.custom_aabb = AABB(Vector3(-100000.0, -1000.0, -100000.0), Vector3(200000.0, 2000.0, 200000.0))
