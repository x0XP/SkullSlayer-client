extends SceneTree









const KEEP_SHAPES: = [0, 1, 2, 3, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21]
const SMALL: = 1.3
const STEP: = 2
const KIND_DOOR: = 1
const KIND_RES: = 2
const KIND_CROP: = 3
const DOOR: = 200
const FLIP: = 100

var _wp


func _initialize() -> void :
	var args: = OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("usage: -- <out dir> rx,ry ...")
		quit(1)
		return
	_wp = preload("res://world_pack.gd").new()
	if not _wp.load_pack():
		push_error("no world pack")
		quit(1)
		return
	var out: String = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var n: = 0
	for a in args.slice(1):
		var p: = String(a).split(",")
		var key: = Vector2i(int(p[0]), int(p[1]))
		if not _wp.has(key):
			continue
		_export(key, out.path_join("%d_%d.raw" % [key.x, key.y]))
		_wp.forget_tiles({}, 0)
		n += 1
	print("world_proxy_export: %d squares" % n)
	quit()


func _export(key: Vector2i, path: String) -> void :
	var sq = _wp._square(key)
	var base: = key * 64
	var ctx: = {"hs": _wp._heights_around(key), "ents": {}, "lights": {}}
	var recs: Array = []
	var pl: PackedByteArray = sq["pl"]
	var p: = 0
	for _i in int(sq["pl_n"]):
		var loc: = pl.decode_u16(p)
		var lx: = pl[p + 2]
		var ly: = pl[p + 3]
		var level: = pl[p + 4] & 3
		var shape: = pl[p + 5]
		var angle: = pl[p + 6]
		var kind: = pl[p + 7]
		p += 8
		if kind == KIND_DOOR or kind == KIND_RES:
			p += 3
		var def = _wp._defs.get(loc)
		if def == null or kind == KIND_CROP or not shape in KEEP_SHAPES:
			continue
		var pieces: Array
		if kind == KIND_DOOR:
			pieces = [[angle, DOOR]]
		elif shape == 2:
			pieces = [[angle, shape + FLIP], [(angle + 1) & 3, shape]]
		else:
			pieces = [[angle, shape]]
		for pc in pieces:
			var placed: Array = _wp._place(ctx, loc, pc[1], pc[0], lx, ly, level, base, def)
			if placed.is_empty():
				continue
			if shape == 10 or shape == 11:
				var lo: = INF
				var hi: = - INF
				for cat in placed:
					for v in (cat[1] as PackedVector3Array):
						lo = minf(lo, v.y)
						hi = maxf(hi, v.y)
				if hi - lo < SMALL and def[0] <= 1.0 and def[1] <= 1.0:
					continue
			for cat in placed:
				var ckey: int = cat[0]
				var cp: PackedVector3Array = cat[1]
				var cc: PackedColorArray = cat[3]
				if cp.is_empty() or cc.size() != cp.size():
					continue
				var tint: Color = Color.WHITE
				if ckey != _wp.MAIN:
					tint = _wp._tex_rgb.get(ckey, Color(0.5, 0.5, 0.5)) if ckey >= 0 else Color(0.2, 0.2, 0.2, 0.0)
				recs.append([cp, cc, tint])
	var f: = FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer("WPX2".to_ascii_buffer())
	f.store_32(recs.size())
	for r in recs:
		var cp: PackedVector3Array = r[0]
		var t: Color = r[2]
		f.store_32(cp.size())
		f.store_float(t.r)
		f.store_float(t.g)
		f.store_float(t.b)
		f.store_float(t.a)
		f.store_buffer(cp.to_byte_array())
		f.store_buffer((r[1] as PackedColorArray).to_byte_array())
	_ground(key, f)
	f.close()



func _ground(key: Vector2i, f: FileAccess) -> void :
	var d: PackedByteArray = _wp._unpack(_wp.DIR + "/sq/%d_%d.bin" % [key.x, key.y])
	var n: = 64 / STEP + 1
	f.store_16(n)
	var hp: = 4
	var up: = hp + 8192
	var op: = up + 8192
	var hs: = PackedFloat32Array()
	var cs: = PackedByteArray()
	for j in n:
		for i in n:
			var tx: = i * STEP
			var ty: = 64 - j * STEP
			var h: float = _wp.height(key.x * 64 + tx, key.y * 64 + ty, 0)
			hs.append(h)
			var lx: = mini(tx, 63)
			var ly: = mini(ty, 63)
			var t: = lx * 64 + ly
			var c: = Color(0.3, 0.3, 0.3)
			if d.size() >= op + 8192:
				var ov: = d.decode_u16(op + t * 2) - 1
				var un: = d.decode_u16(up + t * 2) - 1
				var shown: = false
				if ov >= 0 and _wp._over.has(ov):
					var o: Array = _wp._over[ov]
					if int(o[0]) != 16711935:
						c = _wp._tex_rgb.get(int(o[1]), Color(0.18, 0.37, 0.62)) if (int(o[1]) != -1 and int(o[0]) == 0) else _wp._rgb(int(o[0]))
						shown = true
				if not shown and un >= 0 and _wp._under.has(un):
					c = _wp._under[un]
			cs.append_array([int(clampf(c.r, 0, 1) * 255), int(clampf(c.g, 0, 1) * 255), int(clampf(c.b, 0, 1) * 255)])
	f.store_buffer(hs.to_byte_array())
	f.store_buffer(cs)
