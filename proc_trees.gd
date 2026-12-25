extends RefCounted













const CosmoGen: = preload("res://cosmo_tree_gen/core/cosmo_tree_gen.gd")
const TreeBuilder: = preload("res://cosmo_tree_gen/core/tree_builder.gd")
const TrunkParams: = preload("res://cosmo_tree_gen/resources/trunk_params.gd")
const BranchLevel: = preload("res://cosmo_tree_gen/resources/branch_level.gd")
const FoliageParams: = preload("res://cosmo_tree_gen/resources/foliage_params.gd")



static var enabled: = false
static var distance: = 0.0
static var near_lod: = 1
static var far_lod: = 2






const KINDS: = [
	{"name": "Tree", "shapes": 3, "trunk": [5.0, 0.3, 0.06, 0.25, 0.6], "levels": [[8, 0.45, 0.95, 60, 0.36, 0.25, 0.25, 3, true, 0.65, 0.0], 
		[5, 0.05, 1.0, 50, 0.35, 0.3, 0.35, 2, true, 0.6, 0.0], [3, 0.1, 0.94, 50, 0.4, 0.4, 0.3, 1, true, 0.6, 0.0]], 
		"leaf": "b3", "lc": 6, "size": 0.92, "grav": 0.0, "tint": Color(0.51, 0.52, 0.0), "bark": Color(0.85, 0.53, 0.34)}, 
	{"name": "Oak tree", "shapes": 3, "trunk": [5.0, 0.5, 0.08, 0.2, 0.15], "levels": [[9, 0.64, 0.98, 58, 0.4, 0.15, 0.4, 3, true, 0.65, 0.0], 
		[5, 0.15, 1.0, 50, 0.38, 0.25, 0.4, 2, true, 0.6, 0.0], [3, 0.2, 0.94, 50, 0.4, 0.3, 0.3, 1, true, 0.6, 0.0]], 
		"leaf": "b3", "lc": 12, "size": 1.79, "grav": 0.0, "tint": Color(0.48, 0.49, 0.0), "bark": Color(0.66, 0.44, 0.26)}, 
	{"name": "Willow tree", "shapes": 3, "trunk": [3.2, 0.4, 0.06, 0.25, 0.6], "levels": [[9, 0.55, 1.0, 55, 0.55, 0.6, 0.3, 3, true, 0.6, 0.0], 
		[7, 0.2, 1.0, 70, 0.75, -2.5, 0.2, 5, true, 0.5, 0.0]], 
		"leaf": "b1", "lc": 8, "size": 0.59, "grav": 0.9, "tint": Color(0.63, 0.64, 0.21), "bark": Color(0.29, 0.24, 0.18)}, 
	{"name": "Maple tree", "shapes": 3, "trunk": [5.0, 0.3, 0.06, 0.25, 0.6], "levels": [[7, 0.38, 0.92, 52, 0.5, 0.2, 0.25, 3, true, 0.65, 0.0], 
		[4, 0.05, 1.0, 45, 0.4, 0.3, 0.4, 2, true, 0.6, 0.0], [3, 0.12, 0.94, 50, 0.49, 0.4, 0.3, 1, true, 0.6, 0.0]], 
		"leaf": "b3", "lc": 10, "size": 1.55, "grav": 0.0, "tint": Color(0.66, 0.24, 0.0), "bark": Color(0.85, 0.85, 0.0)}, 
	{"name": "Yew tree", "shapes": 3, "trunk": [5.0, 0.34, 0.08, 0.2, 0.3], "levels": [], 
		"leaf": "b3", "lc": 0, "size": 0.5, "grav": 0.0, "pads": 217, "tint": Color(0.44, 0.47, 0.1), "bark": Color(0.31, 0.28, 0.09)}, 
	{"name": "Magic tree", "shapes": 3, "trunk": [5.0, 0.34, 0.07, 0.3, 0.8], "levels": [[8, 0.45, 0.95, 62, 0.36, 0.25, 0.3, 3, true, 0.65, 0.0], 
		[5, 0.05, 1.0, 50, 0.35, 0.3, 0.35, 2, true, 0.6, 0.0], [3, 0.1, 0.94, 50, 0.4, 0.4, 0.3, 1, true, 0.6, 0.0]], 
		"leaf": "b3", "lc": 6, "size": 0.99, "grav": 0.0, "tint": Color(0.52, 0.53, 0.23), "bark": Color(0.64, 0.44, 0.34), "stars": true}, 
	{"name": "Teak tree", "shapes": 3, "trunk": [7.0, 0.22, 0.06, 0.15, 0.6], "levels": [[14, 0.5, 1.0, 45, 0.06, 0.4, 0.1, 1, true, 0.4, 0.0]], 
		"leaf": "big", "lc": 1, "size": 1.13, "grav": 0.2, "tint": Color(1.0, 1.0, 0.59), "bark": Color(0.59, 0.5, 0.31)}, 
	{"name": "Mahogany tree", "shapes": 3, "trunk": [6.5, 0.3, 0.06, 0.25, 0.6], "levels": [[7, 0.78, 1.0, 75, 0.45, -0.1, 0.3, 3, true, 0.6, 0.0], 
		[4, 0.1, 1.0, 50, 0.45, 0.1, 0.3, 2, true, 0.6, 0.0]], 
		"leaf": "b3", "lc": 12, "size": 1.8, "grav": 0.0, "tint": Color(0.52, 0.52, 0.0), "bark": Color(0.85, 0.85, 0.68)}, 
	{"name": "Evergreen tree", "shapes": 3, "trunk": [8.0, 0.3, 0.02, 0.05, 0.6], "levels": [], "cones": 2.94, 
		"leaf": "b1", "lc": 0, "size": 0.52, "grav": 0.3, "tint": Color(0.58, 0.57, 0.06), "bark": Color(0.4, 0.33, 0.25)}, 
	{"name": "Dead tree", "shapes": 3, "trunk": [4.0, 0.3, 0.05, 0.45, 0.6], "levels": [[3, 0.45, 1.0, 35, 0.6, 0.5, 1.4, 4, true, 0.7, 0.1], 
		[3, 0.3, 1.0, 40, 0.5, 0.5, 1.2, 3, true, 0.6, 0.2], [2, 0.4, 1.0, 40, 0.4, 0.4, 1.0, 2, true, 0.6, 0.3]], 
		"leaf": "", "lc": 0, "size": 0.5, "grav": 0.0, "thick": 2.0, "tint": Color(0.4, 0.4, 0.2), "bark": Color(0.11, 0.11, 0.1)}, 
	{"name": "Burnt tree", "shapes": 2, "trunk": [5.5, 0.3, 0.02, 0.9, 0.3], "levels": [[3, 0.4, 0.85, 50, 0.3, 0.5, 0.7, 2, true, 0.55, 0.0]], 
		"leaf": "", "lc": 0, "size": 0.5, "grav": 0.0, "thick": 3.34, "tint": Color(0.4, 0.4, 0.2), "bark": Color(0.19, 0.17, 0.18)}, 
	{"name": "Dying tree", "shapes": 2, "trunk": [5.5, 0.2, 0.07, 0.1, 0.8], "levels": [[10, 0.35, 0.97, 32, 0.32, 0.7, 0.5, 2, true, 0.55, 0.45], 
		[2, 0.4, 1.0, 40, 0.45, 0.4, 0.5, 1, true, 0.5, 0.4]], 
		"leaf": "", "lc": 0, "size": 0.5, "grav": 0.0, "thick": 2.92, "tint": Color(0.4, 0.4, 0.2), "bark": Color(0.37, 0.32, 0.12)}, 
]


const LOC_KIND: = {9733: "Dead tree", 37973: "Dead tree"}


const KEEP: = [1330, 1331, 1332, 58540, 62386, 62387, 62388, 62389, 62208, 62210, 62212, 62214]



const YEW_TIERS: = [[0.42, 200.0, 1.55, 0.8], [0.5, 20.0, 1.45, 0.78], [0.6, 115.0, 1.25, 0.72], [0.68, 295.0, 1.3, 0.7], 
	[0.78, 60.0, 0.95, 0.62], [0.86, 235.0, 0.85, 0.58], [0.98, 0.0, 0.15, 0.7]]

static var _lock: = Mutex.new()
static var _meshes: = {}
static var _leaf_tex: = {}
static var _kind_of: = {}



static func kind_of(loc: int, tree_name: String) -> int:
	if loc in KEEP:
		return -1
	_lock.lock()
	if _kind_of.is_empty():
		for i in KINDS.size():
			_kind_of[KINDS[i]["name"]] = i
	_lock.unlock()
	return int(_kind_of.get(LOC_KIND.get(loc, tree_name), -1))






const RM_DIR: = "res://assets/original/trees/"
const RM: = {
	"Tree": ["tree", [["tree01_lod1", "tree01_lod2"], ["tree02_lod1", "tree02_lod2"]]], 
	"Oak tree": ["oak", [["oak01_lod1", "oak01_lod2"]]], 
	"Willow tree": ["willow", [["willow01_lod1", "willow01_lod2"], ["willow02_lod1", "willow02_lod2"], ["willow03_lod1", "willow03_lod2"]]], 
	"Maple tree": ["maple", [["maple_01_lod1", "maple_01_lod2"]]], 
	"Yew tree": ["yew", [["yew_01_lod2", "yew_01_lod2"]]], 
}



static func _rm(kind: int) -> Array:
	var e: Array = RM.get(KINDS[clampi(kind, 0, KINDS.size() - 1)]["name"], [])
	if e.is_empty() or not FileAccess.file_exists(preload("res://asset_path.gd").of(RM_DIR + e[0] + "_cards.png")):
		return []
	return e



static func shapes(kind: int) -> Array:
	_lock.lock()
	if not _meshes.has(kind):
		var list: Array = []
		var rm: = _rm(kind)
		if not rm.is_empty():
			for files in rm[1]:
				list.append(_rm_shape(kind, files[0], files[1]))
		else:
			for i in int(KINDS[kind]["shapes"]):
				list.append(build_shape(kind, 1009 + i * 7919))
		_meshes[kind] = list
	_lock.unlock()
	return _meshes[kind]



static func leaf_texture(kind: int) -> ImageTexture:
	var rm: = _rm(kind)
	var style: String = ("rm:" + String(rm[0])) if not rm.is_empty() else String(KINDS[clampi(kind, 0, KINDS.size() - 1)]["leaf"])
	if style == "":
		style = "b3"
	_lock.lock()
	if not _leaf_tex.has(style):
		if style.begins_with("rm:"):

			var img: = Image.load_from_file(preload("res://asset_path.gd").of(RM_DIR + style.substr(3) + "_cards.png"))
			img.convert(Image.FORMAT_RGBA8)
			img.generate_mipmaps()
			_leaf_tex[style] = ImageTexture.create_from_image(img)
		elif style == "big":
			_leaf_tex[style] = _big_leaf()
		else:
			_leaf_tex[style] = _grey("res://cosmo_tree_gen/textures/branchlet_0%s.png" % style.substr(1))
	_lock.unlock()
	return _leaf_tex[style]



static func _rm_shape(kind: int, near: String, far: String) -> Array:
	var k: Dictionary = KINDS[kind]
	var n: = _rm_mesh(near, k["tint"], k["bark"])
	var f: = n if far == near else _rm_mesh(far, k["tint"], k["bark"])
	var out: Array = [n[0], n[1], f[0], f[1]]
	var box: = AABB()
	for i in 2:
		if (out[i] as ArrayMesh).get_surface_count() > 0:
			box = (out[i] as ArrayMesh).get_aabb() if box.size == Vector3.ZERO else box.merge((out[i] as ArrayMesh).get_aabb())
	out.append(box.end.y)
	out.append(maxf(box.size.x, box.size.z))
	out.append(null)
	return out




static func _rm_mesh(file: String, tint: Color, bark: Color) -> Array:
	var out: Array = [ArrayMesh.new(), ArrayMesh.new()]
	var fa: = FileAccess.open(preload("res://asset_path.gd").of(RM_DIR + file + ".bin"), FileAccess.READ)
	if fa == null or fa.get_buffer(4).get_string_from_ascii() != "RMT1":
		push_warning("detailed trees: %s%s.bin is missing or not a RuneMod tree" % [RM_DIR, file])
		return out
	var parts: Array = []
	var lo: = Vector3(INF, INF, INF)
	var hi: = - lo
	for part in 2:
		var nv: = fa.get_32()
		var ni: = fa.get_32()
		var raw: = fa.get_buffer(nv * 33)
		var pos: = PackedVector3Array()
		var nrm: = PackedVector3Array()
		var uv: = PackedVector2Array()
		var card: = PackedByteArray()
		pos.resize(nv)
		nrm.resize(nv)
		uv.resize(nv)
		card.resize(nv)
		for i in nv:
			var o: = i * 33
			pos[i] = Vector3(raw.decode_float(o), raw.decode_float(o + 4), raw.decode_float(o + 8))
			nrm[i] = Vector3(raw.decode_float(o + 12), raw.decode_float(o + 16), raw.decode_float(o + 20))
			uv[i] = Vector2(raw.decode_float(o + 24), raw.decode_float(o + 28))
			card[i] = raw[o + 32]
			if part == 1:
				lo = lo.min(pos[i])
				hi = hi.max(pos[i])
		var ix: = fa.get_buffer(ni * 4).to_int32_array()
		parts.append([pos, nrm, uv, card, ix])
	var mid: = (lo + hi) * 0.5
	var half: = ((hi - lo) * 0.5).max(Vector3(0.01, 0.01, 0.01))
	for part in 2:
		var p: Array = parts[part]
		if (p[4] as PackedInt32Array).is_empty():
			continue
		var cols: = PackedColorArray()
		cols.resize((p[0] as PackedVector3Array).size())
		for i in cols.size():
			var c: int = p[3][i]
			if c == 1:
				var d: float = (((p[0] as PackedVector3Array)[i] - mid) / half).length()
				var s: = lerpf(0.72, 1.0, clampf(d, 0.0, 1.0))
				cols[i] = Color(tint.r * s, tint.g * s, tint.b * s)
			else:
				cols[i] = bark
		var a: = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = p[0]
		a[Mesh.ARRAY_NORMAL] = p[1]
		a[Mesh.ARRAY_TEX_UV] = p[2]
		a[Mesh.ARRAY_COLOR] = cols
		a[Mesh.ARRAY_INDEX] = p[4]
		(out[part] as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out





static func build_shape(kind: int, seed_value: int, over: = {}) -> Array:
	var k: Dictionary = KINDS[kind].duplicate()
	k.merge(over, true)
	var thick: float = k.get("thick", 1.0)
	var gen = CosmoGen.new()
	gen.auto_generate = false
	gen.noise_seed = seed_value
	var tr: Array = k["trunk"]
	var t: = TrunkParams.new()
	t.height = tr[0]
	t.radius_bottom = tr[1] * thick
	t.radius_top = tr[2] * thick
	t.lean = tr[3]
	t.flare = tr[4]
	t.flare_height = 0.25
	gen.trunk_params = t
	var levels: Array[BranchLevel] = []
	for i in (k["levels"] as Array).size():
		var l: Array = k["levels"][i]
		var b: = BranchLevel.new()
		b.count = l[0]
		b.start = l[1]
		b.end = l[2]
		b.angle = l[3]
		b.length = l[4]
		b.up_force = l[5]
		b.gnarl = l[6]
		b.segments = l[7]
		b.terminal = l[8]
		b.radius = clampf(float(l[9]) * sqrt(thick), 0.05, 0.8)
		b.broken_chance = l[10]
		if i == 0 and k.has("curve"):
			var cv: = Curve.new()
			cv.add_point(Vector2(0.0, k["curve"][0]))
			cv.add_point(Vector2(1.0, k["curve"][1]))
			b.length_curve = cv
		levels.append(b)
	gen.branch_levels = levels
	var lc: int = k["lc"]
	var fp: = FoliageParams.new()
	fp.type = FoliageParams.Type.LEAVES if lc > 0 else FoliageParams.Type.NONE
	fp.leaf_count = maxi(1, lc)
	fp.leaf_size = k["size"]
	fp.leaf_gravity = k["grav"]
	fp.leaf_tip = true
	fp.leaf_start = 0.2
	fp.leaf_angle = 55.0
	var tex: = leaf_texture(kind)
	fp.leaf_aspect = float(tex.get_width()) / float(tex.get_height())
	gen.foliage_params = fp
	gen.create_foliage = lc > 0
	gen.combine_trunk_and_foliage = false
	gen.generate_lod = true
	var res = TreeBuilder.build(gen)
	gen.free()
	var near: Dictionary = res.lods[mini(near_lod, res.lods.size() - 1)].meshes
	var far: Dictionary = res.lods[mini(far_lod, res.lods.size() - 1)].meshes
	var tint: Color = k["tint"]
	var bark: Color = k["bark"]
	var out: Array = [_paint(near.get(TreeBuilder.Part.TRUNK), bark, false), _paint(near.get(TreeBuilder.Part.FOLIAGE), tint, true), 
		_paint(far.get(TreeBuilder.Part.TRUNK), bark, false), _paint(far.get(TreeBuilder.Part.FOLIAGE), tint, true)]
	if k.has("pads"):
		_pads(out, tr[0], int(k["pads"]), tint, bark)
	if k.has("cones"):
		_cones(out, tr[0], float(k["cones"]), tint)
	var box: = AABB()
	for i in 2:
		if (out[i] as ArrayMesh).get_surface_count() > 0:
			box = (out[i] as ArrayMesh).get_aabb() if box.size == Vector3.ZERO else box.merge((out[i] as ArrayMesh).get_aabb())
	out.append(box.end.y)
	out.append(maxf(box.size.x, box.size.z))
	out.append(_stars(out[1]) if k.get("stars", false) else null)
	return out



static func _paint(m: ArrayMesh, col: Color, leaves: bool) -> ArrayMesh:
	var out: = ArrayMesh.new()
	if m == null:
		return out
	for s in m.get_surface_count():
		var a: = m.surface_get_arrays(s)
		var n: = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var src: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var cols: = PackedColorArray()
		cols.resize(n)
		for i in n:
			var k: = lerpf(1.0, src[i].r, 0.5) if leaves and i < src.size() else 1.0
			cols[i] = Color(col.r * k, col.g * k, col.b * k)
		a[Mesh.ARRAY_COLOR] = cols
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out




static func _pads(out: Array, th: float, cards: int, tint: Color, bark: Color) -> void :
	for lod in 2:
		var rng: = RandomNumberGenerator.new()
		rng.seed = 822
		var leaves: = SurfaceTool.new()
		leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
		var limbs: = SurfaceTool.new()
		limbs.begin(Mesh.PRIMITIVE_TRIANGLES)
		for tier in YEW_TIERS:
			var y: float = float(tier[0]) * th
			var dir: = Vector3(cos(deg_to_rad(tier[1])), 0.0, sin(deg_to_rad(tier[1])))
			var reach: float = tier[2]
			var r: float = tier[3]
			var c: = Vector3(0, y, 0) + dir * reach + Vector3.UP * reach * 0.12
			if reach > 0.0:
				_limb(limbs, Vector3(0, y - reach * 0.1, 0), c - Vector3.UP * r * 0.15, 0.09, 0.035, bark)
			var n: = int(cards * r * r) / (1 if lod == 0 else 4)
			for _k in n:
				var d: = Vector3(rng.randfn(), rng.randfn() * 0.35, rng.randfn())
				var off: = d.normalized() * pow(rng.randf(), 0.4) * Vector3(r, r * 0.5, r)
				var flat_d: = Vector2(off.x, off.z).length() / r
				off.y -= flat_d * flat_d * r * 0.35
				var at: = c + off
				var o: = Vector3(off.x / r, off.y / (r * 0.5), off.z / r)
				var nrm: = (o * Vector3(0.9, 0.5, 0.9) + Vector3.UP * 0.35).normalized()
				var shade: = 0.82 + 0.12 * clampf(o.y * 0.5 + 0.5, 0.0, 1.0)
				var sz: = rng.randf_range(0.28, 0.4) * (1.0 if lod == 0 else 2.0)
				var turn: = rng.randf() * TAU
				var a: = Vector3(cos(turn), rng.randf_range(-0.25, 0.25), sin(turn)).normalized() * sz
				var b: = Vector3( - sin(turn), rng.randf_range(-0.35, 0.35), cos(turn)).normalized() * sz * 0.75
				var corners: = [at - a - b, at + a - b, at + a + b, at - a + b]
				var uvs: = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
				for q in [0, 1, 2, 0, 2, 3]:
					leaves.set_color(Color(tint.r * shade, tint.g * shade, tint.b * shade))
					leaves.set_normal(nrm)
					leaves.set_uv(uvs[q])
					leaves.add_vertex(corners[q])
		leaves.commit(out[1 + lod * 2])
		limbs.commit(out[lod * 2])






const CONE_TIERS: = 7
static func _cones(out: Array, th: float, rim: float, tint: Color) -> void :
	for lod in 2:
		var rng: = RandomNumberGenerator.new()
		rng.seed = 2091
		var st: = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in CONE_TIERS:
			var t: = float(i) / (CONE_TIERS - 1)
			var top: = lerpf(0.3, 1.0, t) * th
			var drop: = th * 0.2 * (1.0 - 0.45 * t)
			var r: = rim * (1.0 - 0.8 * t)
			var boughs: = maxi(5, int(round(lerpf(16.0, 7.0, t)))) / (1 if lod == 0 else 2)
			var a0: = rng.randf() * TAU
			var shade: = 0.85 + 0.15 * t
			for b in boughs:
				var a: = a0 + TAU * (float(b) + rng.randf_range(-0.25, 0.25)) / boughs
				var out_dir: = Vector3(cos(a), 0.0, sin(a))
				var side: = Vector3( - sin(a), 0.0, cos(a))
				var reach: = r * rng.randf_range(0.85, 1.1)
				var sprays: = 4 if lod == 0 else 1
				for k in sprays:
					var f0: = float(k) / sprays * 0.75
					var f1: = 1.0 if lod == 1 else minf(f0 + 0.45, 1.0)

					var p0: = Vector3(0, top - drop * f0 * f0, 0) + out_dir * reach * f0
					var p1: = Vector3(0, top - drop * f1 * f1, 0) + out_dir * reach * f1
					var along: = p1 - p0
					var half_w: = along.length() * (0.45 if lod == 0 else 0.7)
					var tilt: = rng.randf_range(-0.35, 0.35)
					var across: = (side * cos(tilt) + Vector3.UP * sin(tilt)) * half_w
					var nrm: = (out_dir * 0.6 + Vector3.UP * 0.8).normalized()
					var q: = [p0 - across, p0 + across, p1 + across, p1 - across]
					var uvs: = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
					var sh: = shade * rng.randf_range(0.93, 1.05)
					for kk in [0, 1, 2, 0, 2, 3]:
						st.set_color(Color(tint.r * sh, tint.g * sh, tint.b * sh))
						st.set_normal(nrm)
						st.set_uv(uvs[kk])
						st.add_vertex(q[kk])
		st.commit(out[1 + lod * 2])



static func _limb(st: SurfaceTool, a: Vector3, b: Vector3, r0: float, r1: float, col: Color) -> void :
	var f: = (b - a).normalized()
	var side: = f.cross(Vector3.UP).normalized()
	var up: = side.cross(f).normalized()
	for i in 6:
		var a0: = TAU * i / 6.0
		var a1: = TAU * (i + 1) / 6.0
		var n0: = side * cos(a0) + up * sin(a0)
		var n1: = side * cos(a1) + up * sin(a1)
		var quad: = [[a + n0 * r0, n0], [a + n1 * r0, n1], [b + n1 * r1, n1], [b + n0 * r1, n0]]
		for q in [0, 1, 2, 0, 2, 3]:
			st.set_color(col)
			st.set_normal(quad[q][1])
			st.set_uv(Vector2.ZERO)
			st.add_vertex(quad[q][0])




static func _stars(leaves: ArrayMesh) -> ArrayMesh:
	var out: = ArrayMesh.new()
	if leaves.get_surface_count() == 0:
		return out
	var box: = leaves.get_aabb()
	var mid: = box.get_center()
	var half: = box.size * 0.5
	var rng: = RandomNumberGenerator.new()
	rng.seed = 34
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hs: = 0.4
	for k in 40:
		var d: = Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		var at: = mid + d * half * rng.randf_range(0.75, 1.05)
		var offs: = [Vector2( - hs, - hs), Vector2(hs, - hs), Vector2(hs, hs), Vector2( - hs, hs)]
		var uvs: = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for q in [0, 1, 2, 0, 2, 3]:
			st.set_color(Color(1, 1, 1))
			st.set_normal(Vector3.UP)
			st.set_uv(uvs[q] + Vector2(float(k) * 0.37, float(k) * 0.61))
			st.set_uv2(offs[q])
			st.add_vertex(at)
	st.commit(out)
	out.custom_aabb = out.get_aabb().grow(hs * 2.0)
	return out





static func _grey(path: String) -> ImageTexture:

	var img: Image
	if ResourceLoader.exists(path):
		img = (load(path) as Texture2D).get_image()
	else:
		img = Image.load_from_file(preload("res://asset_path.gd").of(path))
	img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var sum: = 0.0
	var n: = 0
	for y in img.get_height():
		for x in img.get_width():
			var c: = img.get_pixel(x, y)
			if c.a > 0.5:
				sum += c.get_luminance()
				n += 1
	var k: = 0.75 / maxf(sum / maxf(n, 1), 0.01)
	for y in img.get_height():
		for x in img.get_width():
			var c: = img.get_pixel(x, y)
			var l: = clampf(c.get_luminance() * k, 0.0, 1.0)
			img.set_pixel(x, y, Color(l, l, l, c.a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)



static func _big_leaf() -> ImageTexture:
	var img: = Image.create(128, 256, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.75, 0.75, 0.75, 0.0))
	for y in 256:
		var u: = 1.0 - float(y) / 255.0
		var half: = 0.0
		if u > 0.1:
			var t: = (u - 0.1) / 0.9
			half = 58.0 * pow(sin(t * PI), 0.75) * (1.0 - 0.3 * t)
		for x in 128:
			var v: = absf(x - 63.5)
			if u <= 0.1 and v < 2.5:
				img.set_pixel(x, y, Color(0.55, 0.55, 0.55, 1.0))
			elif v <= half:
				var e: = v / maxf(half, 0.01)
				var k: = 0.86 - 0.12 * e * e
				if v < 1.6:
					k *= 0.78
				elif fmod(v * 0.9 - (u * 255.0) * 0.55, 22.0) < 1.6:
					k *= 0.9
				img.set_pixel(x, y, Color(k, k, k, 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
