extends SceneTree









const WorldFx: = preload("res://world_fx.gd")
const X0: = 16
const X1: = 65
const Y0: = 19
const Y1: = 69
const PX: = 128
const GRID: = 65
const UP: = 600.0
const BLOCK: = 8

const DEPTH_SHADER: = "\r\nshader_type spatial;\r\nrender_mode unshaded, fog_disabled, depth_test_disabled, depth_draw_never, cull_disabled;\r\nuniform sampler2D depth_tex : hint_depth_texture, filter_nearest;\r\nuniform float cam_y = 600.0;\r\nvoid vertex() {\r\n\tPOSITION = vec4(VERTEX.xy * 2.0, 0.0, 1.0);          // (a quad over the whole view)\r\n}\r\nvoid fragment() {\r\n\tfloat d = texture(depth_tex, SCREEN_UV).r;\r\n\tvec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);\r\n\tfloat h = clamp(cam_y + v.z / v.w + 64.0, 0.0, 1023.0) / 1024.0;   // world height + 64, in 0 .. 1024 tiles\r\n\tfloat hi = floor(h * 255.0) / 255.0;\r\n\tvec3 want = vec3(hi, floor((h - hi) * 255.0 * 255.0) / 255.0, 0.0);\r\n\t// (the view turns linear light into sRGB on the way out: give it the linear value of the bytes we want)\r\n\tALBEDO = mix(want / 12.92, pow((want + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), want));\r\n}\r\n"


















var _wp
var _gfx
var _vp: SubViewport
var _cam: Camera3D
var _depth: MeshInstance3D
var _todo: Array = []
var _i: = 0
var _step: = 0
var _sq: Node3D
var _key: = Vector2i.ZERO
var _colour: Image
var _out: = {}
var _counts: = {}
var _t0: = 0
var _dir: = ""
var _saved: Array = []
var _tex: = {}
var _png: = false


func _initialize() -> void :
	_wp = preload("res://world_pack.gd").new()
	if not _wp.load_pack():
		push_error("world_lod_bake: no world pack (assets/world)")
		quit(1)
		return
	var holder: = Node3D.new()
	root.add_child(holder)
	_vp = SubViewport.new()
	_vp.size = Vector2i(PX, PX)
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.own_world_3d = true
	holder.add_child(_vp)
	_gfx = preload("res://render_quality.gd").new()
	_gfx.persist = false
	var scene: = Node3D.new()
	_vp.add_child(scene)
	_gfx.setup(scene, _vp)
	WorldFx.gfx = _gfx
	_gfx.set_atmosphere(0)
	_gfx.set_param("sun_pitch", 62.0)
	_gfx.env.fog_enabled = false
	_vp.use_taa = false
	_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	_vp.scaling_3d_scale = 1.0
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 64.0
	_cam.near = 1.0
	_cam.far = UP + 200.0
	_cam.rotation_degrees = Vector3(-90, 0, 0)
	scene.add_child(_cam)
	_cam.current = true
	if _gfx.clouds != null:
		_gfx.clouds.visible = false
	var q: = QuadMesh.new()
	var m: = ShaderMaterial.new()
	var sh: = Shader.new()
	sh.code = DEPTH_SHADER
	m.shader = sh
	m.set_shader_parameter("cam_y", UP)
	q.material = m
	_depth = MeshInstance3D.new()
	_depth.mesh = q
	_depth.extra_cull_margin = 16384.0
	_depth.visible = false
	_cam.add_child(_depth)
	_depth.position = Vector3(0, 0, -2)
	var args: = OS.get_cmdline_user_args()
	for a in args:
		if String(a).begins_with("out="):
			_dir = String(a).substr(4)
			continue
		if String(a) == "png":
			_png = true
			continue
		var p: = String(a).split(",")
		if p.size() == 2:
			_todo.append(Vector2i(int(p[0]), int(p[1])))
	if not _todo.is_empty() and _dir == "":
		push_error("world_lod_bake: a few squares go to out=<dir> (a block file holds 64: writing part of one would lose the rest)")
		quit(1)
		return
	if _todo.is_empty():
		for x in range(X0, X1 + 1):
			for y in range(Y0, Y1 + 1):
				if _wp.has(Vector2i(x, y)):
					_todo.append(Vector2i(x, y))
	print("world_lod_bake: %d squares" % _todo.size())
	_t0 = Time.get_ticks_msec()



func _process(_delta: float) -> bool:
	if _todo.is_empty():
		return true
	match _step:
		0:
			if _i >= _todo.size():
				_write()
				print("world_lod_bake: done in %d s" % ((Time.get_ticks_msec() - _t0) / 1000))
				return true
			_key = _todo[_i]
			_build(_key)
			_step = 1
		1, 2, 3:
			_step += 1
		4:
			_colour = _vp.get_texture().get_image()
			_heights_on(true)
			_step = 5
		5, 6:
			_step += 1
		7:
			var hi: = _vp.get_texture().get_image()
			_heights_on(false)
			_keep(_key, _colour, hi)
			_sq.queue_free()
			_sq = null
			_wp.forget_tiles({}, 0)
			_i += 1
			if _i % 50 == 0:
				print("world_lod_bake: %d / %d" % [_i, _todo.size()])
			_step = 0
	return false


func _build(key: Vector2i) -> void :
	_sq = Node3D.new()
	_sq.position = Vector3(key.x * 64, 0, - key.y * 64)
	_cam.get_parent().add_child(_sq)
	var roots: Dictionary = _wp.build_square(key)
	for lv in roots:
		_sq.add_child(roots[lv])
	for mi in _sq.find_children("*", "MeshInstance3D", true, false):
		_dress(mi)
	_cam.position = Vector3(key.x * 64 + 32.0, UP, - (key.y * 64 + 32.0))



func _dress(mi: MeshInstance3D) -> void :
	var name: = String(mi.name)
	mi.material_override = WorldFx.object_material()
	if name.begins_with("resa_") and name.get_slice("_", 4).begins_with("t"):
		name = "objtex_" + name.get_slice("_", 4).substr(1)
	elif name.begins_with("resd_"):
		mi.visible = false
	if not (name.begins_with("terrain_") or name.begins_with("terrtex_")):
		mi.visible = false
		return
	if name.begins_with("terrain_"):
		mi.material_override = WorldFx.terrain_material()
	elif name.begins_with("terrtex_") or name.begins_with("objtex_"):
		var tid: = int(name.split("_")[1])
		if not _tex.has(tid):
			var img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/tex/%d.png" % tid)) if tid >= 0 else null
			if img != null:
				img.generate_mipmaps()
			_tex[tid] = ImageTexture.create_from_image(img) if img != null else null
		if _tex[tid] == null:
			mi.visible = false
		else:
			mi.material_override = WorldFx.surface_material(_tex[tid], name.begins_with("objtex_"))



func _heights_on(on: bool) -> void :
	_depth.visible = on
	var env: Environment = _gfx.env
	if on:
		_saved = [env.tonemap_mode, env.tonemap_exposure, env.tonemap_white, env.glow_enabled, env.adjustment_enabled, _vp.msaa_3d]
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		env.tonemap_exposure = 1.0
		env.tonemap_white = 1.0
		env.glow_enabled = false
		env.adjustment_enabled = false
		_vp.msaa_3d = Viewport.MSAA_DISABLED
	elif not _saved.is_empty():
		env.tonemap_mode = _saved[0]
		env.tonemap_exposure = _saved[1]
		env.tonemap_white = _saved[2]
		env.glow_enabled = _saved[3]
		env.adjustment_enabled = _saved[4]
		_vp.msaa_3d = _saved[5]



func _keep(key: Vector2i, colour: Image, depth: Image) -> void :
	var hs: = PackedFloat32Array()
	hs.resize(GRID * GRID)
	var lo: = 1000000000.0
	var hi: = -1000000000.0
	for j in GRID:
		for i in GRID:
			var c: = depth.get_pixel(mini(i * PX / 64, PX - 1), mini(j * PX / 64, PX - 1))
			var h: = (c.r + c.g / 255.0) * 1024.0 - 64.0
			hs[j * GRID + i] = h
			if h < -60.0:
				continue
			lo = minf(lo, h)
			hi = maxf(hi, h)
	if lo > hi:
		lo = 0.0
		hi = 0.0
	for k in GRID * GRID:
		if hs[k] < -60.0:
			hs[k] = lo
	hi = maxf(hi, lo + 0.01)
	var e: = PackedByteArray()
	e.resize(16)
	e.encode_u16(0, key.x)
	e.encode_u16(2, key.y)
	e.encode_float(4, lo)
	e.encode_float(8, hi)
	colour.convert(Image.FORMAT_RGB8)
	var webp: = colour.save_webp_to_buffer(true, 0.82)
	e.encode_u32(12, webp.size())
	e.append_array(webp)
	var g: = PackedByteArray()
	g.resize(GRID * GRID)
	for k in GRID * GRID:
		g[k] = clampi(roundi((hs[k] - lo) / (hi - lo) * 255.0), 0, 255)
	e.append_array(g)
	if _png and _dir != "":
		DirAccess.make_dir_recursive_absolute(_dir)
		colour.save_png(_dir.path_join("c_%d_%d.png" % [key.x, key.y]))
		var hm: = Image.create(GRID, GRID, false, Image.FORMAT_L8)
		hm.set_data(GRID, GRID, false, Image.FORMAT_L8, g)
		hm.save_png(_dir.path_join("h_%d_%d.png" % [key.x, key.y]))
		print("square %d,%d: heights %.1f .. %.1f" % [key.x, key.y, lo, hi])
	var b: = Vector2i(key.x / BLOCK, key.y / BLOCK)
	if not _out.has(b):
		_out[b] = PackedByteArray()
		_counts[b] = 0
	var all: PackedByteArray = _out[b]
	all.append_array(e)
	_out[b] = all
	_counts[b] += 1


func _write() -> void :
	var dir: = _dir if _dir != "" else preload("res://asset_path.gd").of("res://assets/worldlod")
	DirAccess.make_dir_recursive_absolute(dir)
	for b in _out:
		var f: = FileAccess.open(dir.path_join("b_%d_%d.bin" % [b.x, b.y]), FileAccess.WRITE)
		f.store_buffer("WLOD1".to_ascii_buffer())
		f.store_16(int(_counts[b]))
		f.store_buffer(_out[b])
		f.close()
	print("world_lod_bake: %d files in %s" % [_out.size(), dir])
