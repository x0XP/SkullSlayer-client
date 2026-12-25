extends RefCounted








const Bundle: = preload("res://asset_bundle.gd")
const DIR: = "res://assets/worldlod"
const BLOCK: = 8
const GRID: = 65
const STEP: = 2
const FADE: = 1.5
const LIFT: = 1.0

const PROXY_DIR: = "res://assets/worldproxy"

var _proxies: = {}
var _blocks: = {}
var _lock: = Mutex.new()


func has(key: Vector2i) -> bool:
	return _entry(key) != null




func mesh(key: Vector2i) -> MeshInstance3D:
	var pm: = _proxy_mesh(key)
	var e = _entry(key)
	if e == null:
		return pm
	var img: = Image.new()
	if img.load_webp_from_buffer(e[2]) != OK:
		return null
	img.generate_mipmaps()
	var lo: float = e[0]
	var hi: float = e[1]
	var hs: PackedByteArray = e[3]
	var n: = 64 / STEP + 1
	var pos: = PackedVector3Array()
	var uv: = PackedVector2Array()
	var idx: = PackedInt32Array()
	pos.resize(n * n)
	uv.resize(n * n)
	for j in n:
		for i in n:
			var gi: = i * STEP
			var gj: = j * STEP
			var h: = lo + float(hs[gj * GRID + gi]) / 255.0 * (hi - lo)
			pos[j * n + i] = Vector3(gi, h, - (64 - gj))
			uv[j * n + i] = Vector2(float(gi) / 64.0, float(gj) / 64.0)
	for j in n - 1:
		for i in n - 1:
			var v: = j * n + i
			idx.append_array([v, v + 1, v + n, v + 1, v + n + 1, v + n])
	var nrm: = PackedVector3Array()
	nrm.resize(n * n)
	for j in n:
		for i in n:
			var hl: = pos[j * n + maxi(i - 1, 0)].y
			var hr: = pos[j * n + mini(i + 1, n - 1)].y
			var hn: = pos[maxi(j - 1, 0) * n + i].y
			var hs2: = pos[mini(j + 1, n - 1) * n + i].y
			nrm[j * n + i] = Vector3( - (hr - hl) / (2.0 * STEP), 1.0, - (hs2 - hn) / (2.0 * STEP)).normalized()
	var arr: = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m: = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi: = MeshInstance3D.new()
	mi.name = "lod_%d_%d" % [key.x, key.y]
	mi.mesh = m


	var tex: = ImageTexture.create_from_image(img)
	mi.set_meta("lod_img", tex)
	mi.material_override = material(tex)
	if pm != null:
		mi.add_child(pm)
		mi.set_meta("proxy_child", pm)
	return mi




static func material(tex: Texture2D) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_HASH
	m.albedo_color = Color(LIFT, LIFT, LIFT, 0.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.texture_repeat = false
	return m



static func fade_in(owner: Node, m: StandardMaterial3D) -> void :
	var tw: = owner.create_tween()
	tw.tween_property(m, "albedo_color:a", 1.0, FADE)
	tw.tween_callback( func(): m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED)



func _proxy_mesh(key: Vector2i) -> MeshInstance3D:
	var b: = Vector2i(floori(key.x / float(BLOCK)), floori(key.y / float(BLOCK)))
	_lock.lock()
	if not _proxies.has(b):
		_proxies[b] = _read_proxies(b)
	var d = (_proxies[b] as Dictionary).get(key)
	_lock.unlock()
	if d == null:
		return null
	var raw: PackedByteArray = d

	if raw.is_empty(): return null
	var nv: = raw.size() / 12
	var pos: = PackedVector3Array()
	var nrm: = PackedVector3Array()
	var col: = PackedColorArray()
	pos.resize(nv)
	nrm.resize(nv)
	col.resize(nv)
	for v in nv:
		var o: = v * 12
		pos[v] = Vector3(raw.decode_s16(o) / 512.0, raw.decode_s16(o + 4) / 64.0, raw.decode_s16(o + 2) / 512.0)
		nrm[v] = Vector3(raw.decode_s8(o + 6), raw.decode_s8(o + 7), raw.decode_s8(o + 8)) / 127.0
		col[v] = Color8(raw[o + 9], raw[o + 10], raw[o + 11])
	var arr: = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_COLOR] = col
	var m: = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	var mi: = MeshInstance3D.new()
	mi.name = "proxy_%d_%d" % [key.x, key.y]
	mi.mesh = m
	mi.set_meta("proxy", true)
	return mi


static func _read_proxies(b: Vector2i) -> Dictionary:
	var out: = {}
	var z: = Bundle.bytes(PROXY_DIR + "/b_%d_%d.bin" % [b.x, b.y])
	if z.size() < 8:
		return out
	var d: = z.slice(4).decompress(z.decode_u32(0), FileAccess.COMPRESSION_DEFLATE)
	if d.size() < 6 or d.slice(0, 4).get_string_from_ascii() != "WPR1":
		return out
	var p: = 6
	for _i in d.decode_u16(4):
		var key: = Vector2i(d.decode_u16(p), d.decode_u16(p + 2))
		var nv: = d.decode_u32(p + 4)
		p += 8
		out[key] = d.slice(p, p + nv * 12)
		p += nv * 12
	return out


func _entry(key: Vector2i):
	var b: = Vector2i(floori(key.x / float(BLOCK)), floori(key.y / float(BLOCK)))
	_lock.lock()
	if not _blocks.has(b):
		_blocks[b] = _read(b)
	var e = (_blocks[b] as Dictionary).get(key)
	_lock.unlock()
	return e


static func _read(b: Vector2i) -> Dictionary:
	var out: = {}
	var d: = Bundle.bytes(DIR + "/b_%d_%d.bin" % [b.x, b.y])
	if d.size() < 7 or d.slice(0, 5).get_string_from_ascii() != "WLOD1":
		return out
	var count: = d.decode_u16(5)
	var p: = 7
	for _i in count:
		var key: = Vector2i(d.decode_u16(p), d.decode_u16(p + 2))
		var lo: = d.decode_float(p + 4)
		var hi: = d.decode_float(p + 8)
		var n: = d.decode_u32(p + 12)
		p += 16
		var webp: = d.slice(p, p + n)
		p += n
		var hs: = d.slice(p, p + GRID * GRID)
		p += GRID * GRID
		out[key] = [lo, hi, webp, hs]
	return out
