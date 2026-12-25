extends RefCounted






const Inst: = preload("res://instanced.gd")
const TYPE: = 0
const MODEL: = 1
const SEQ: = 2
const FGROUP: = 3
const FBASE: = 4
const COLOURS: = 5
const LOC: = 6
const HEAD: = 7
const KIT_SLOTS: = [8, 11, 4, 6, 9, 7, 10]
const MESANIM: = 8
const TEX_FALLBACK: = Color(0.45, 0.4, 0.35)
const ANGLE: = TAU / 2048.0

var path: = ""
var ok: = false
var _colours: = PackedByteArray()
var _bases: = {}
var _groups: = {}
var _footprints: = {}
var _built: = {}
var _built_locs: = {}
var _built_heads: = {}
var _mutex: = Mutex.new()
var _revision: = 0

static var _shared
static var _custom



static func custom() -> Dictionary:
	if _custom == null:
		_custom = {}
		var f: = FileAccess.open("res://custom_npcs.json", FileAccess.READ)
		var raw = JSON.parse_string(f.get_as_text()) if f != null else null
		if raw is Dictionary:
			for k in raw:
				if String(k).is_valid_int() and raw[k] is Dictionary:
					_custom[int(k)] = raw[k]
	return _custom



static func _source(type_id: int) -> int:
	var c = custom().get(type_id)
	return int(c["base"]) if c != null else type_id



static func shared():
	if _shared == null:
		_shared = load("res://npc_pack.gd").new()
		_shared.load_pack()
	return _shared


func load_pack() -> bool:
	path = preload("res://asset_path.gd").of("res://assets/world/npc.pack")
	if not FileAccess.file_exists(path):
		return false
	_colours = Inst._pack_bytes(path, COLOURS, 0)
	_revision = Inst.pack_revision(path)
	ok = _colours.size() == 65536 * 3
	return ok


func _sync_pack() -> void :
	var revision: = Inst.pack_revision(path)
	_mutex.lock()
	if revision != _revision:
		_built.clear()
		_built_locs.clear()
		_built_heads.clear()
		_bases.clear()
		_groups.clear()
		_footprints.clear()
		_revision = revision
	_mutex.unlock()



func footprint(type_id: int) -> int:
	_mutex.lock()
	var known = _footprints.get(type_id)
	_mutex.unlock()
	if known != null:
		return known
	_sync_pack()
	var raw: = Inst._pack_bytes(path, TYPE, _source(type_id))
	var value: = 1
	if not raw.is_empty():
		var r: = Rd.new(raw)
		r.text()
		var models: = r.u8()
		r.p += models * 4
		var recolours: = r.u8()
		r.p += recolours * 4
		r.p += 4
		value = maxi(1, r.u8())
	_mutex.lock()
	_footprints[type_id] = value
	_mutex.unlock()
	return value


func has(type_id: int) -> bool:
	_sync_pack()
	if not ok:
		return false


	_mutex.lock()
	var hit = _built.get(type_id)
	_mutex.unlock()
	if hit != null:
		return not (hit as Array).is_empty()
	return Inst.pack_has(path, TYPE, _source(type_id))




func is_built(type_id: int) -> bool:
	_mutex.lock()
	var hit: = _built.has(type_id)
	_mutex.unlock()
	return hit


func build(type_id: int) -> Array:
	_sync_pack()
	_mutex.lock()
	var hit = _built.get(type_id)
	_mutex.unlock()
	if hit != null:
		return hit
	var out: = _build(type_id)
	_mutex.lock()
	_built[type_id] = out
	_mutex.unlock()
	return out



func forget(key) -> void :
	_mutex.lock()
	_built.erase(key)
	_mutex.unlock()





func build_wearing(type_id: int, worn: Array, tag: String) -> Array:
	_sync_pack()
	var cache_key: = "%d+%s" % [type_id, tag]
	_mutex.lock()
	var hit = _built.get(cache_key)
	_mutex.unlock()
	if hit != null:
		return hit
	var out: = _build(type_id, TYPE, worn)
	_mutex.lock()
	_built[cache_key] = out
	_mutex.unlock()
	return out



func has_head(type_id: int) -> bool:
	_sync_pack()
	_mutex.lock()
	var hit: = _built_heads.has(type_id)
	_mutex.unlock()
	return ok and (hit or Inst.pack_has(path, HEAD, _source(type_id)))



func build_head(type_id: int) -> Array:
	_sync_pack()
	_mutex.lock()
	var hit = _built_heads.get(type_id)
	_mutex.unlock()
	if hit != null:
		return hit
	var out: = _build(type_id, HEAD)
	_mutex.lock()
	_built_heads[type_id] = out
	_mutex.unlock()
	return out




func build_player_head(worn: Array, look: Array = []) -> Array:
	_sync_pack()
	var raw: = Inst._pack_bytes(path, 9, 0)
	if raw.is_empty():
		return []
	var table = JSON.parse_string(raw.get_string_from_utf8())
	if not table is Dictionary:
		return []
	var kit_heads: Dictionary = table.get("kitheads", {})
	var own: = look.size() >= 13 and not kit_heads.is_empty()
	var swap: Dictionary = load("res://character.gd").look_swap(look) if own else {}
	var parts: Array = []
	var hidden: = {}
	for slot in worn.size():
		var entry = worn[slot]
		var id: = int(entry[0]) if entry is Array and not entry.is_empty() else -1
		var item: Array = table.get("items", {}).get(str(id), [])
		if id < 0:
			continue
		if item.is_empty():
			continue
		parts.append([item[3], _then(item[4], swap)])
		hidden[int(item[1])] = true
		hidden[int(item[2])] = true


	if own:
		for p in 7:
			var kit: Array = kit_heads.get(str(int(look[1 + p])), [])
			if not kit.is_empty() and not hidden.has(KIT_SLOTS[p]):
				parts.append([kit[0], _then(kit[1], swap)])
	else:
		for slot in table.get("kits", {}):
			if not hidden.has(int(slot)):
				parts.append([table.kits[slot], table.get("recol", [])])
	var wanted: Array = []
	for seq in [588, 589, 590, 591]:
		wanted.append([str(seq), seq])
	var expressions = JSON.parse_string(expressions_json())
	if expressions is Dictionary:
		for seqs in expressions.values():
			for seq in seqs:
				if not wanted.has([str(int(seq)), int(seq)]):
					wanted.append([str(int(seq)), int(seq)])
	return _build_models("Player", -2, parts, wanted, 128, 128, HEAD)



static func _then(pairs: Array, swap: Dictionary) -> Dictionary:
	var out: = swap.duplicate()
	for pair in pairs:
		out[int(pair[0])] = int(swap.get(int(pair[1]), int(pair[1])))
	return out



func expressions_json() -> String:
	var raw: = Inst._pack_bytes(path, MESANIM, 0)
	return raw.get_string_from_utf8() if not raw.is_empty() else ""



func has_loc(loc_id: int) -> bool:
	_sync_pack()
	_mutex.lock()
	var hit: = _built_locs.has(loc_id)
	_mutex.unlock()
	return ok and (hit or Inst.pack_has(path, LOC, loc_id))



func build_loc(loc_id: int) -> Array:
	_sync_pack()
	_mutex.lock()
	var hit = _built_locs.get(loc_id)
	_mutex.unlock()
	if hit != null:
		return hit
	var out: = _build(loc_id, LOC)
	_mutex.lock()
	_built_locs[loc_id] = out
	_mutex.unlock()
	return out




class Rd:
	var d: PackedByteArray
	var p: = 0

	func _init(data: PackedByteArray, at: = 0) -> void :
		d = data
		p = at

	func u8() -> int:
		p += 1
		return d[p - 1]

	func u16le() -> int:
		p += 2
		return d.decode_u16(p - 2)

	func s32le() -> int:
		p += 4
		return d.decode_s32(p - 4)

	func u16be() -> int:
		p += 2
		return (d[p - 2] << 8) | d[p - 1]

	func s_smart() -> int:
		if d[p] < 128:
			return u8() - 64
		return u16be() - 49152

	func text() -> String:
		var n: = u8()
		p += n
		return d.slice(p - n, p).get_string_from_ascii()


func _build(type_id: int, kind: = TYPE, worn: Array = []) -> Array:
	var own = custom().get(type_id) if kind != LOC else null
	var raw: = Inst._pack_bytes(path, kind, int(own["base"]) if own != null else type_id)
	if raw.is_empty():
		return []
	var r: = Rd.new(raw)
	var name: = r.text()
	var model_ids: Array = []
	for _i in r.u8():
		model_ids.append(r.s32le())
	var recol: = {}
	for _i in r.u8():
		var a: = r.u16le()
		recol[a] = r.u16le()
	var resize_h: = r.u16le()
	var resize_v: = r.u16le()
	r.u8()
	var wanted: Array = []
	for _i in r.u8():
		var role: = r.text()
		wanted.append([role, r.s32le()])
	if own != null:
		name = String(own.get("name", name))
		var swap: Dictionary = own.get("head_models" if kind == HEAD else "models", {})
		for i in model_ids.size():
			model_ids[i] = int(swap.get(str(model_ids[i]), model_ids[i]))
		var extra: Dictionary = own.get("recol", {})
		for k in extra:
			recol[int(k)] = int(extra[k])
	return _build_models(name, type_id, [[model_ids, recol]], wanted, resize_h, resize_v, kind, worn)





static func _squash(vy: PackedFloat32Array, cfg: Dictionary) -> void :
	for i in vy.size():
		vy[i] = _squash_y(vy[i], cfg)






static var _paint_images: = {}

static func _paints(own, kind: int) -> Array:
	var out: Array = []
	if own == null:
		return out
	for p in own.get("paint", []):
		if not p is Dictionary or String(p.get("on", "type")) != ("head" if kind == HEAD else "type"):
			continue
		var img = _paint_image(String(p.get("image", "")))
		if img == null:
			continue
		var models: = {}
		for m in p.get("models", []):
			models[int(m)] = true
		var colours: = {}
		for c in p.get("colours", []):
			colours[int(c)] = true
		out.append({"models": models, "colours": colours, "box": p.get("box", [0, 0, 1, 1]), "subdivide": int(p.get("subdivide", 0)), 
			"facing": float(p.get("facing", 0.3)), "img": img})
	return out


static var _paint_lock: = Mutex.new()


static func _paint_image(res: String):
	_paint_lock.lock()
	var known: = _paint_images.has(res)
	var hit = _paint_images.get(res)
	_paint_lock.unlock()
	if known:
		return hit
	var raw = JSON.parse_string(FileAccess.get_file_as_string(res)) if FileAccess.file_exists(res) else null
	var img = null
	if raw is Dictionary and int(raw.get("w", 0)) > 0 and int(raw.get("h", 0)) > 0:
		var rgb: = String(raw.get("rgb", "")).hex_decode()
		if rgb.size() == int(raw["w"]) * int(raw["h"]) * 3:
			img = {"w": int(raw["w"]), "h": int(raw["h"]), "rgb": rgb}
	_paint_lock.lock()
	_paint_images[res] = img
	_paint_lock.unlock()
	return img



static func _paint_of(paints: Array, mid: int, hsl: int, tri: Array):
	for p in paints:
		if not p["models"].has(mid) or ( not p["colours"].is_empty() and not p["colours"].has(hsl)):
			continue
		var a: Vector3 = tri[0]
		var n: = ((tri[1] as Vector3) - a).cross((tri[2] as Vector3) - a)
		if n.length_squared() == 0.0 or n.normalized().z > - float(p["facing"]):
			continue
		var mid_pt: = (a + (tri[1] as Vector3) + (tri[2] as Vector3)) / 3.0
		var box: Array = p["box"]
		if mid_pt.x < float(box[0]) or mid_pt.x > float(box[2]) or mid_pt.y < float(box[1]) or mid_pt.y > float(box[3]):
			continue
		return p
	return null



static func _split(tris: Array) -> Array:
	var out: Array = []
	for t in tris:
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		var c: Vector3 = t[2]
		var ab: = (a + b) * 0.5
		var bc: = (b + c) * 0.5
		var ca: = (c + a) * 0.5
		out.append([a, ab, ca, t[3], t[3], t[5]])
		out.append([ab, b, bc, t[3], t[4], t[4]])
		out.append([ca, bc, c, t[5], t[4], t[5]])
		out.append([ab, bc, ca, t[3], t[4], t[5]])
	return out



static func _sample(p: Dictionary, at: Vector3, fallback: Color) -> Color:
	var box: Array = p["box"]
	var img: Dictionary = p["img"]
	var u: = (at.x - float(box[0])) / (float(box[2]) - float(box[0]))
	var v: = (at.y - float(box[1])) / (float(box[3]) - float(box[1]))
	if u < 0.0 or u > 1.0 or v < 0.0 or v > 1.0:
		return fallback
	var x: = clampi(int(u * img["w"]), 0, img["w"] - 1)
	var y: = clampi(int(v * img["h"]), 0, img["h"] - 1)
	var i: int = (y * img["w"] + x) * 3
	var rgb: PackedByteArray = img["rgb"]
	return Color(rgb[i] / 255.0, rgb[i + 1] / 255.0, rgb[i + 2] / 255.0)





static func _hump(x: float, y: float, z: float, cfg: Dictionary) -> Vector2:
	var zs: Array = cfg.get("z", [])
	var from_y: = float(cfg.get("from_y", 0))
	if zs.size() != 3 or y >= from_y or z <= float(zs[0]) or z >= float(zs[2]):
		return Vector2(x, y)
	var z1: = float(zs[1])
	var u: = (z - z1) / (z1 - float(zs[0])) if z < z1 else (z - z1) / (float(zs[2]) - z1)
	var w: = sqrt(maxf(0.0, 1.0 - u * u))
	var up: = minf(1.0, (from_y - y) / float(cfg.get("ease", 12)))
	return Vector2(x * (1.0 + float(cfg.get("widen", 0)) * w * up), from_y + (y - from_y) * (1.0 + (float(cfg.get("lift", 1)) - 1.0) * w))


static func _squash_y(y: float, cfg: Dictionary) -> float:
	var ground: = float(cfg.get("ground", 0))
	var cuts: Array = cfg.get("cuts", [])
	var scales: Array = cfg.get("scales", [])
	if scales.size() != cuts.size() + 1:
		return y
	var up: = ground - y
	var base: = 0.0
	var zone_bottom: = 0.0
	for z in scales.size():
		var zone_top: = ground - float(cuts[z]) if z < cuts.size() else INF
		if up <= zone_top:
			return ground - (base + (up - zone_bottom) * float(scales[z]))
		base += (zone_top - zone_bottom) * float(scales[z])
		zone_bottom = zone_top
	return y


func _build_models(name: String, type_id: int, parts: Array, wanted: Array, resize_h: int, resize_v: int, kind: int, worn: Array = []) -> Array:

	var vx: = PackedFloat32Array()
	var vy: = PackedFloat32Array()
	var vz: = PackedFloat32Array()
	var vg: = PackedInt32Array()
	var faces: = PackedInt32Array()
	var cols: = PackedColorArray()
	var opac: Array = []
	var fm: = PackedInt32Array()
	var fh: = PackedInt32Array()
	var fgrp: = PackedInt32Array()
	var fal: = PackedInt32Array()
	for part in parts:
		var recol: = {}
		if part[1] is Dictionary:
			recol = part[1]
		else:
			for pair in part[1]:
				recol[int(pair[0])] = int(pair[1])
		for mid in part[0]:
			var m: = Inst._pack_bytes(path, MODEL, int(mid))
			if m.is_empty():
				return []
			var off: = vx.size()
			var nv: = m.decode_u16(0)
			var p: = 2
			var run: = 0
			var planar: = PackedInt32Array()
			planar.resize(nv * 3)
			for i in nv * 3:
				run += m.decode_s16(p)
				planar[i] = run
				p += 2
			for i in nv:
				vx.append(planar[i])
				vy.append(planar[nv + i])
				vz.append(planar[2 * nv + i])
				vg.append(m[p + i])
			p += nv
			var nf: = m.decode_u16(p)
			p += 2
			var last: = 0
			for i in nf * 3:
				last += m.decode_s16(p)
				faces.append(last + off)
				p += 2
			for i in nf:
				var hsl: = m.decode_u16(p)
				p += 2
				fm.append(int(mid))
				fh.append(hsl)
				if hsl == 65535:
					cols.append(TEX_FALLBACK)
				else:
					hsl = recol.get(hsl, hsl)
					cols.append(Color(_colours[hsl * 3] / 255.0, _colours[hsl * 3 + 1] / 255.0, _colours[hsl * 3 + 2] / 255.0))
			for i in nf:
				opac.append(snappedf(1.0 - m[p + i] / 255.0, 0.001) if p + nf <= m.size() else 1.0)

			var grouped: = m.size() == p + nf * 2 + 2 and m[p + nf] == 70 and m[p + nf + 1] == 76
			for i in nf:
				fgrp.append(m[p + nf + 2 + i] if grouped else -1)
				fal.append(m[p + i] if p + nf <= m.size() else 0)
	if faces.is_empty():
		return [{"name": name, "npc": type_id, "invisible": true}, {}] if kind == TYPE else []
	var own = custom().get(type_id) if kind == TYPE or kind == HEAD else null
	var squash: Dictionary = own["squash"] if own != null and kind == TYPE and own.get("squash") is Dictionary else {}
	var hump: Dictionary = own["hump"] if own != null and kind == TYPE and own.get("hump") is Dictionary else {}
	var vx_lib: = vx
	var vy_lib: = vy
	if not hump.is_empty():
		vx_lib = vx.duplicate()
		vy_lib = vy.duplicate()
		for i in vx.size():
			var h: = _hump(vx[i], vy[i], vz[i], hump)
			vx_lib[i] = h.x
			vy_lib[i] = h.y
	if not squash.is_empty():
		vy_lib = vy_lib.duplicate()
		_squash(vy_lib, squash)
	var library: Dictionary
	if worn.is_empty():
		library = _library(vx_lib, vy_lib, vz, vg, wanted)
	else:

		var lx: = vx_lib.duplicate()
		var ly: = vy_lib.duplicate()
		var lz: = vz.duplicate()
		var lg: = vg.duplicate()
		for item in worn:
			var ip: Array = item.get("pos", [])
			var il: Array = item.get("label", [])
			for i in mini(il.size(), ip.size() / 3):
				lx.append(float(ip[i * 3]))
				ly.append(float(ip[i * 3 + 1]))
				lz.append(float(ip[i * 3 + 2]))
				lg.append(int(il[i]))
		library = _library(lx, ly, lz, lg, wanted)
	var pos: Array = []
	var labels: Array = []
	var colors: Array = []
	var paints: = _paints(own, kind)
	var face_count: = 0
	var out_opac: Array = []
	var out_src: = PackedInt32Array()
	for f in cols.size():
		var corners: = [faces[f * 3], faces[f * 3 + 1], faces[f * 3 + 2]]
		var tris: Array = [[Vector3(vx[corners[0]], vy[corners[0]], vz[corners[0]]), Vector3(vx[corners[1]], vy[corners[1]], vz[corners[1]]), 
			Vector3(vx[corners[2]], vy[corners[2]], vz[corners[2]]), vg[corners[0]], vg[corners[1]], vg[corners[2]]]]
		var paint = _paint_of(paints, fm[f], fh[f], tris[0])
		if paint != null:
			for _l in int(paint.get("subdivide", 0)):
				tris = _split(tris)
		for t in tris:
			for k in 3:
				var v: Vector3 = t[k]
				if not hump.is_empty():
					var h: = _hump(v.x, v.y, v.z, hump)
					v = Vector3(h.x, h.y, v.z)
				pos.append_array([v.x, _squash_y(v.y, squash) if not squash.is_empty() else v.y, v.z])
				labels.append(t[3 + k])
			var c: Color = cols[f]
			if paint != null:
				c = _sample(paint, ((t[0] as Vector3) + (t[1] as Vector3) + (t[2] as Vector3)) / 3.0, c)
			colors.append_array([c.r, c.g, c.b])
			out_opac.append(opac[f])
			out_src.append(f)
			face_count += 1
	var sx: = resize_h / 128.0 / 128.0
	var sy: = resize_v / 128.0 / 128.0
	var data: = {"name": name, "faces": face_count, "rs": [sx, sy, sx], "pos": pos, "label": labels, "colors": colors, "npc": type_id}
	if out_opac.any( func(o): return o < 1.0):
		data["opac"] = out_opac
	var alpha: = _alpha_image(library, fgrp, fal, out_src)
	if not alpha.is_empty():
		data["alpha_img"] = alpha[0]
		data["alpha_anim"] = alpha[1]
	return [data, library]






static func _alpha_image(library: Dictionary, fgrp: PackedInt32Array, fal: PackedInt32Array, out_src: PackedInt32Array) -> Array:
	var rows: Array = library.get("alpha", [])
	if rows.is_empty() or out_src.is_empty() or out_src.size() > 16384:
		return []
	var moving: = {}
	for deltas in rows:
		for g in deltas:
			if int(deltas[g]) != 0:
				moving[int(g)] = true
	var anim: = PackedByteArray()
	anim.resize(out_src.size())
	var any: = false
	for f in out_src.size():
		if moving.has(fgrp[out_src[f]]):
			anim[f] = 1
			any = true
	if not any:
		return []
	var values: = PackedFloat32Array()
	values.resize(out_src.size() * rows.size())
	for r in rows.size():
		var deltas: Dictionary = rows[r]
		for f in out_src.size():
			var src: = out_src[f]
			var a: = clampi(fal[src] + int(deltas.get(fgrp[src], 0)) * 8, 0, 255)
			values[r * out_src.size() + f] = 1.0 - a / 255.0
	return [Image.create_from_data(out_src.size(), rows.size(), false, Image.FORMAT_RF, values.to_byte_array()), anim]




func _base(id: int) -> Dictionary:
	_mutex.lock()
	var hit = _bases.get(id)
	_mutex.unlock()
	if hit != null:
		return hit
	var d: = Inst._pack_bytes(path, FBASE, id)
	var out: = {}
	if not d.is_empty():
		var r: = Rd.new(d)
		var count: = r.u8()
		var types: = d.slice(1, 1 + count)
		r.p = 1 + count
		var lens: Array = []
		for _i in count:
			lens.append(r.u8())
		var groups: Array = []
		for i in count:
			groups.append(d.slice(r.p, r.p + int(lens[i])))
			r.p += int(lens[i])
		out = {"types": types, "groups": groups}
	_mutex.lock()
	_bases[id] = out
	_mutex.unlock()
	return out


func _frame_bytes(group: int, file: int) -> PackedByteArray:
	_mutex.lock()
	var g = _groups.get(group)
	_mutex.unlock()
	if g == null:
		g = {}
		var d: = Inst._pack_bytes(path, FGROUP, group)
		if not d.is_empty():
			var n: = d.decode_u16(0)
			var p: = 2
			for _i in n:
				var fid: = d.decode_u16(p)
				var ln: = d.decode_u32(p + 2)
				g[fid] = d.slice(p + 6, p + 6 + ln)
				p += 6 + ln
		_mutex.lock()
		_groups[group] = g
		_mutex.unlock()
	return g.get(file, PackedByteArray())



func _frame(group: int, file: int) -> Dictionary:
	var data: = _frame_bytes(group, file)
	if data.size() < 3:
		return {}
	var r: = Rd.new(data)
	var base_id: = r.u16be()
	var base: = _base(base_id)
	if base.is_empty():
		return {}
	var types: PackedByteArray = base["types"]
	var length: = r.u8()
	var d: = Rd.new(data, r.p + length)
	var idx: = PackedInt32Array()
	var ft: = PackedInt32Array()
	var xs: = PackedInt32Array()
	var ys: = PackedInt32Array()
	var zs: = PackedInt32Array()
	var last: = -1
	for i in length:
		var flags: = r.u8()
		if flags <= 0:
			continue
		if i < types.size() and types[i] != 0:
			for j in range(i - 1, last, -1):
				if types[j] == 0:
					idx.append(j)
					ft.append(0)
					xs.append(0)
					ys.append(0)
					zs.append(0)
					break
		var tp: int = types[i] if i < types.size() else 0
		var dflt: = 128 if tp == 3 else 0
		xs.append(d.s_smart() if flags & 1 else dflt)
		ys.append(d.s_smart() if flags & 2 else dflt)
		zs.append(d.s_smart() if flags & 4 else dflt)
		idx.append(i)
		ft.append(tp)
		last = i
	return {"base_id": base_id, "groups": base["groups"], "idx": idx, "types": ft, "x": xs, "y": ys, "z": zs}


static func _rows(a00: float, a01: float, a02: float, a10: float, a11: float, a12: float, a20: float, a21: float, a22: float) -> Basis:
	return Basis(Vector3(a00, a10, a20), Vector3(a01, a11, a21), Vector3(a02, a12, a22))



static func _rot(xa: int, ya: int, za: int) -> Basis:
	var m: = Basis.IDENTITY
	if za:
		var s: = sin(za * ANGLE)
		var c: = cos(za * ANGLE)
		m = _rows(c, s, 0, - s, c, 0, 0, 0, 1) * m
	if xa:
		var s: = sin(xa * ANGLE)
		var c: = cos(xa * ANGLE)
		m = _rows(1, 0, 0, 0, c, - s, 0, s, c) * m
	if ya:
		var s: = sin(ya * ANGLE)
		var c: = cos(ya * ANGLE)
		m = _rows(c, 0, s, 0, 1, 0, - s, 0, c) * m
	return m



static func _frame_matrices(stats: Dictionary, fr: Dictionary) -> Dictionary:
	var mats: = {}
	var o: = Vector3.ZERO
	var groups: Array = fr["groups"]
	var types: PackedInt32Array = fr["types"]
	var fidx: PackedInt32Array = fr["idx"]
	var xs: PackedInt32Array = fr["x"]
	var ys: PackedInt32Array = fr["y"]
	var zs: PackedInt32Array = fr["z"]
	for k in types.size():
		var t: = types[k]
		var a: = xs[k]
		var b: = ys[k]
		var c: = zs[k]
		if fidx[k] >= groups.size():
			continue
		var labels: PackedByteArray = groups[fidx[k]]
		if t == 0:
			var n: = 0
			var sum: = Vector3.ZERO
			for label in labels:
				var st = stats.get(label)
				if st == null:
					continue
				if not mats.has(label):
					mats[label] = Transform3D.IDENTITY
				var xf: Transform3D = mats[label]
				sum += (xf * (st[1] as Vector3)) * float(st[0])
				n += int(st[0])
			o = sum / n + Vector3(a, b, c) if n else Vector3(a, b, c)
		elif t == 1:
			var step: = Transform3D(Basis.IDENTITY, Vector3(a, b, c))
			for label in labels:
				mats[label] = step * (mats.get(label, Transform3D.IDENTITY) as Transform3D)
		elif t == 2:
			var rb: = _rot((a & 255) * 8, (b & 255) * 8, (c & 255) * 8)
			var step: = Transform3D(rb, o - rb * o)
			for label in labels:
				mats[label] = step * (mats.get(label, Transform3D.IDENTITY) as Transform3D)
		elif t == 3:
			var sb: = Basis.from_scale(Vector3(a / 128.0, b / 128.0, c / 128.0))
			var step: = Transform3D(sb, o - sb * o)
			for label in labels:
				mats[label] = step * (mats.get(label, Transform3D.IDENTITY) as Transform3D)
	return mats



func _library(vx: PackedFloat32Array, vy: PackedFloat32Array, vz: PackedFloat32Array, vg: PackedInt32Array, wanted: Array) -> Dictionary:
	var acc: = {}
	for i in vg.size():
		var e = acc.get(vg[i])
		if e == null:
			e = [0, Vector3.ZERO]
			acc[vg[i]] = e
		e[0] += 1
		e[1] += Vector3(vx[i], vy[i], vz[i])
	var stats: = {}
	for label in acc:
		stats[label] = [acc[label][0], (acc[label][1] as Vector3) / float(acc[label][0])]
	var baked: Array = []
	var touched: = {}
	var any_alpha: = false
	var skeleton: = -1
	for w in wanted:
		var s: = Inst._pack_bytes(path, SEQ, int(w[1]))
		if s.is_empty():
			continue
		var n: = s.decode_u16(0)
		var delays: = PackedInt32Array()
		var frames: Array = []
		var alphas: Array = []
		var good: = true
		for k in n:
			delays.append(s.decode_u16(2 + k * 6))
			var fr: = _frame(s.decode_u16(4 + k * 6), s.decode_u16(6 + k * 6))
			if fr.is_empty():
				good = false
				break
			if k == 0:
				if skeleton < 0:
					skeleton = fr["base_id"]
				elif fr["base_id"] != skeleton:
					good = false
					break
			frames.append(_frame_matrices(stats, fr))
			var fa: = {}
			var ft: PackedInt32Array = fr["types"]
			for t in ft.size():
				if ft[t] == 5:
					var fi: int = fr["idx"][t]
					for g in (fr["groups"][fi] if fi < (fr["groups"] as Array).size() else PackedByteArray()):
						fa[int(g)] = int(fa.get(int(g), 0)) + int(fr["x"][t])
			alphas.append(fa)
			any_alpha = any_alpha or not fa.is_empty()
		if not good or frames.is_empty():
			continue
		for f in frames:
			for label in f:
				touched[label] = true
		baked.append([w[0], int(w[1]), delays, frames, alphas])
	var used: Array = []
	for label in touched:
		if acc.has(label):
			used.append(label)
	used.sort()
	var slots: = {}
	for i in used.size():
		slots[used[i]] = i + 1
	var slot_count: = used.size() + 1
	var values: = PackedFloat32Array()
	var anims: = {}
	var row: = 0
	var alpha_rows: Array = []
	for b in baked:
		if any_alpha:
			alpha_rows.append_array(b[4])
		anims[b[0]] = {"delays": b[2], "start": row, "count": (b[3] as Array).size(), "loop": true, "seq": b[1]}
		for f in b[3]:
			values.append_array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0])
			for label in used:
				var xf: Transform3D = (f as Dictionary).get(label, Transform3D.IDENTITY)
				var bs: = xf.basis
				values.append_array([bs.x.x, bs.y.x, bs.z.x, xf.origin.x, bs.x.y, bs.y.y, bs.z.y, xf.origin.y, 
					bs.x.z, bs.y.z, bs.z.z, xf.origin.z])
			row += 1
	var img: Image
	if row > 0 and slot_count > 0:
		img = Image.create_from_data(slot_count * 3, row, false, Image.FORMAT_RGBAF, values.to_byte_array())
	else:
		img = Image.create(maxi(slot_count, 1) * 3, 1, false, Image.FORMAT_RGBAF)
		for sl in slot_count:
			img.set_pixel(sl * 3, 0, Color(1, 0, 0, 0))
			img.set_pixel(sl * 3 + 1, 0, Color(0, 1, 0, 0))
			img.set_pixel(sl * 3 + 2, 0, Color(0, 0, 1, 0))


	return {"img": img, "slots": slots, "anims": anims, "frames": row, "alpha": alpha_rows}



static func lib_texture(library: Dictionary) -> void :
	if not library.has("tex") and library.has("img"):
		library["tex"] = ImageTexture.create_from_image(library["img"])
		library.erase("img")
