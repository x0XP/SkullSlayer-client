@tool
extends RefCounted
























const LIB_PATH: = "res://world/materials/library.json"
const THEME_DIR: = "res://world/materials/themes"
const GLOBAL_PATH: = "res://world/materials/global.json"
const TEX_DIR: = "res://world/materials/textures"
const A: = preload("res://world/wb_assets.gd")

var materials: = {}
var global: = {}
var themes: = {}
var lib_path: = LIB_PATH
var theme_dir: = THEME_DIR
var global_path: = GLOBAL_PATH
var tex_dir: = TEX_DIR
var _built: = {}
var _tex: = {}
static var _shared: RefCounted


static func shared() -> RefCounted:
	if _shared == null:
		_shared = load("res://world/wb_materials.gd").new()
		_shared.reload()
	return _shared


func reload() -> void :
	materials = _read(lib_path).get("materials", {})
	global = _read(global_path)
	themes = {}
	var d: = DirAccess.open(theme_dir)
	if d != null:
		for f in d.get_files():
			if f.ends_with(".json"):
				themes[f.get_basename()] = _read(theme_dir.path_join(f))
	_built.clear()


static func _read(p: String) -> Dictionary:
	if not FileAccess.file_exists(p):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(p))
	return d if d is Dictionary else {}


static func _write(p: String, data: Dictionary) -> String:
	DirAccess.make_dir_recursive_absolute(preload("res://asset_path.gd").of(p.get_base_dir()))
	var tmp: = p + ".tmp"
	var f: = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return "cannot write " + tmp
	f.store_string(JSON.stringify(data, " ", false))
	f.close()
	if FileAccess.file_exists(p):
		DirAccess.copy_absolute(p, p + ".bak")
	return "" if DirAccess.rename_absolute(tmp, p) == OK else "cannot replace " + p


func save_library() -> String:
	_built.clear()
	return _write(lib_path, {"version": 1, "materials": materials})


func save_global() -> String:
	return _write(global_path, global)


func save_theme(id: String) -> String:
	return _write(theme_dir.path_join(id + ".json"), themes.get(id, {}))


static func default_material(name_: String) -> Dictionary:
	return {"name": name_, "albedo": "", "color": [1, 1, 1, 1], "normal": "", "roughness": 0.9, "metallic": 0.0, "emission": [0, 0, 0], 
		"emission_energy": 1.0, "transparency": "opaque", "uv_scale": [1, 1], "uv_offset": [0, 0], "uv_rotation_deg": 0.0, 
		"mapping": "world", "vertex_colour": false, "cull": "none", "provenance": {"origin": "original", "licence": "", "author": "", "source_path": ""}}





func material(id: String) -> Material:
	if id == "" or not materials.has(id):
		return null
	if _built.has(id):
		return _built[id]
	var d: Dictionary = materials[id]
	var m: = StandardMaterial3D.new()
	m.resource_name = id
	_fill(m, d)
	if absf(float(d.get("uv_rotation_deg", 0.0))) > 0.01:
		_built[id] = _rotated(d, m)
		return _built[id]
	_built[id] = m
	return m




func refresh(id: String) -> bool:
	var m = _built.get(id)
	var d: Dictionary = materials.get(id, {})
	var turned: = absf(float(d.get("uv_rotation_deg", 0.0))) > 0.01
	if m == null or d.is_empty() or turned or not (m is StandardMaterial3D):
		forget(id)
		return false
	_fill(m, d)
	return true


func _fill(m: StandardMaterial3D, d: Dictionary) -> void :
	var c: Array = d.get("color", [1, 1, 1, 1])
	m.albedo_color = Color(float(c[0]), float(c[1]), float(c[2]), float(c[3]) if c.size() > 3 else 1.0)
	m.albedo_texture = texture(str(d.get("albedo", "")))
	var nt: = texture(str(d.get("normal", "")))
	m.normal_enabled = nt != null
	m.normal_texture = nt
	m.roughness = float(d.get("roughness", 0.9))
	m.metallic = float(d.get("metallic", 0.0))
	var e: Array = d.get("emission", [0, 0, 0])
	m.emission_enabled = false
	m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	if float(e[0]) + float(e[1]) + float(e[2]) > 0.0:
		m.emission_enabled = true
		m.emission = Color(float(e[0]), float(e[1]), float(e[2]))
		m.emission_energy_multiplier = float(d.get("emission_energy", 1.0))
	match str(d.get("transparency", "opaque")):
		"alpha":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		"scissor":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.5
	m.vertex_color_use_as_albedo = bool(d.get("vertex_colour", false))
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED if str(d.get("cull", "none")) == "none" else BaseMaterial3D.CULL_BACK
	var sc: Array = d.get("uv_scale", [1, 1])
	var off: Array = d.get("uv_offset", [0, 0])
	m.uv1_triplanar = false
	m.uv1_world_triplanar = false
	if str(d.get("mapping", "world")) == "world":
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_triplanar_sharpness = 4.0
		m.uv1_scale = Vector3(float(sc[0]), 1.0, float(sc[1]))
		m.uv1_offset = Vector3(float(off[0]), 0.0, float(off[1]))
	else:
		m.uv1_scale = Vector3(float(sc[0]), float(sc[1]), 1.0)
		m.uv1_offset = Vector3(float(off[0]), float(off[1]), 0.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC



func _rotated(d: Dictionary, m: StandardMaterial3D) -> ShaderMaterial:
	if _rot_shader == null:
		_rot_shader = Shader.new()
		_rot_shader.code = ROT_SHADER
	var sm: = ShaderMaterial.new()
	sm.resource_name = m.resource_name
	sm.shader = _rot_shader
	sm.set_shader_parameter("albedo", m.albedo_color)
	sm.set_shader_parameter("albedo_tex", m.albedo_texture)
	sm.set_shader_parameter("has_tex", m.albedo_texture != null)
	var sc: Array = d.get("uv_scale", [1, 1])
	var off: Array = d.get("uv_offset", [0, 0])
	sm.set_shader_parameter("uv_scale", Vector2(float(sc[0]), float(sc[1])))
	sm.set_shader_parameter("uv_offset", Vector2(float(off[0]), float(off[1])))
	sm.set_shader_parameter("uv_rotation", deg_to_rad(float(d.get("uv_rotation_deg", 0.0))))
	sm.set_shader_parameter("world", str(d.get("mapping", "world")) == "world")
	sm.set_shader_parameter("vertex_colour", bool(d.get("vertex_colour", false)))
	sm.set_shader_parameter("roughness", m.roughness)
	sm.set_shader_parameter("metallic", m.metallic)
	sm.set_shader_parameter("emission", m.emission * (m.emission_energy_multiplier if m.emission_enabled else 0.0))
	return sm


var _rot_shader: Shader
const ROT_SHADER: = "\r\nshader_type spatial;\r\nrender_mode cull_disabled;\r\nuniform vec4 albedo : source_color = vec4(1.0);\r\nuniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;\r\nuniform bool has_tex = false;\r\nuniform vec2 uv_scale = vec2(1.0);\r\nuniform vec2 uv_offset = vec2(0.0);\r\nuniform float uv_rotation = 0.0;\r\nuniform bool world = true;\r\nuniform bool vertex_colour = false;\r\nuniform float roughness = 0.9;\r\nuniform float metallic = 0.0;\r\nuniform vec3 emission = vec3(0.0);\r\nvarying vec3 wpos;\r\nvarying vec3 wnrm;\r\n\r\nvoid vertex() {\r\n\twpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\r\n\twnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);\r\n}\r\n\r\nvec2 turn(vec2 uv) {\r\n\tfloat c = cos(uv_rotation);\r\n\tfloat s = sin(uv_rotation);\r\n\treturn mat2(vec2(c, s), vec2(-s, c)) * uv * uv_scale + uv_offset;\r\n}\r\n\r\nvoid fragment() {\r\n\tvec4 t = vec4(1.0);\r\n\tif (has_tex) {\r\n\t\tif (world) {\r\n\t\t\tvec3 b = pow(abs(wnrm), vec3(4.0));\r\n\t\t\tb /= b.x + b.y + b.z;\r\n\t\t\tt = texture(albedo_tex, turn(wpos.zy)) * b.x + texture(albedo_tex, turn(wpos.xz)) * b.y + texture(albedo_tex, turn(wpos.xy)) * b.z;\r\n\t\t} else {\r\n\t\t\tt = texture(albedo_tex, turn(UV));\r\n\t\t}\r\n\t}\r\n\tvec3 c = albedo.rgb * t.rgb;\r\n\tif (vertex_colour) {\r\n\t\tc *= COLOR.rgb;\r\n\t}\r\n\tALBEDO = c;\r\n\tROUGHNESS = roughness;\r\n\tMETALLIC = metallic;\r\n\tEMISSION = emission;\r\n}\r\n"



















































const MAX_TEX: = 2048


func texture(ref: String) -> Texture2D:
	if ref == "":
		return null
	if _tex.has(ref):
		return _tex[ref]
	var t: Texture2D = null
	if ref.begins_with("cache:"):
		t = A.cache_texture(int(ref.get_slice(":", 1)))
	elif FileAccess.file_exists(ref):
		var img: = _load_image(ref)
		if img != null:
			var big: = maxi(img.get_width(), img.get_height())
			if big > MAX_TEX:
				img.resize(img.get_width() * MAX_TEX / big, img.get_height() * MAX_TEX / big, Image.INTERPOLATE_LANCZOS)
			img.generate_mipmaps()
			t = ImageTexture.create_from_image(img)
	_tex[ref] = t
	return t


func forget(id: = "") -> void :
	if id == "":
		_built.clear()
		_tex.clear()
	else:
		_built.erase(id)





func resolve_id(level, registry, asset_id: String, p: Dictionary, slot: String) -> String:
	var a: Dictionary = registry.get_asset(asset_id) if registry != null else {}
	var cat: = str(a.get("category", ""))
	var lm: Dictionary = level.materials if level != null else {}
	for d in [p.get("materials", {}), lm.get("asset:" + asset_id, {}), a.get("materials", {})]:
		var hit: = _pick(d, slot)
		if hit != "":
			return hit
	var s: = str(lm.get("slot:" + slot, {}).get("*", ""))
	if s != "":
		return s
	var hit2: = _pick(lm.get("category:" + cat, {}), slot)
	if hit2 != "":
		return hit2
	var g: = str(global.get("slot:" + slot, ""))
	if g != "":
		return g
	var th: Dictionary = themes.get(str(level.theme) if level != null else "", {}).get("roles", {})
	for role in ["slot:" + slot, "category:" + cat]:
		if th.has(role):
			return str(th[role])
	return _pick(lm.get("*", {}), slot)


static func _pick(d, slot: String) -> String:
	if not (d is Dictionary):
		return ""
	return str((d as Dictionary).get(slot, (d as Dictionary).get("*", "")))



func resolver(level, registry) -> Callable:
	return func(asset_id: String, p: Dictionary, slot: String) -> Material:
		return material(resolve_id(level, registry, asset_id, p, slot))




func ground_material(level, role: String) -> Material:
	var id: = str((level.materials if level != null else {}).get("ground:" + role, {}).get("*", ""))
	if id == "":
		var th: Dictionary = themes.get(str(level.theme) if level != null else "", {}).get("roles", {})
		id = str(th.get("ground:" + role, ""))
	return material(id)






func import_texture(src_path: String) -> Array:
	var ext: = src_path.get_extension().to_lower()
	if not (ext in ["png", "jpg", "jpeg", "webp"]):
		return ["", "only PNG, JPG and WebP images can be imported (%s)" % ext, {}]
	var img: = Image.load_from_file(src_path)
	if img == null or img.is_empty():
		return ["", "could not read " + src_path, {}]
	var bytes: = FileAccess.get_file_as_bytes(src_path)
	var hash: = _sha(bytes)
	DirAccess.make_dir_recursive_absolute(preload("res://asset_path.gd").of(tex_dir))
	var dir: = DirAccess.open(tex_dir)
	for f in dir.get_files():
		if f.contains(hash) and not f.ends_with(".import"):
			return [tex_dir.path_join(f), "", {"width": img.get_width(), "height": img.get_height(), "reused": true}]
	var base: = src_path.get_file().get_basename().to_snake_case().validate_filename()


	var dst: = tex_dir.path_join("%s_%s.%s.raw" % [base, hash, "jpg" if ext == "jpeg" else ext])
	var err: = DirAccess.copy_absolute(src_path, preload("res://asset_path.gd").of(dst))
	if err != OK:
		return ["", "could not copy into %s (%s)" % [dst, error_string(err)], {}]
	return [dst, "", {"width": img.get_width(), "height": img.get_height(), "reused": false}]



static func _load_image(ref: String) -> Image:
	if not ref.ends_with(".raw"):
		return Image.load_from_file(preload("res://asset_path.gd").of(ref))
	var bytes: = FileAccess.get_file_as_bytes(ref)
	var img: = Image.new()
	var err: = ERR_FILE_UNRECOGNIZED
	match ref.trim_suffix(".raw").get_extension().to_lower():
		"png":
			err = img.load_png_from_buffer(bytes)
		"jpg", "jpeg":
			err = img.load_jpg_from_buffer(bytes)
		"webp":
			err = img.load_webp_from_buffer(bytes)
	return img if err == OK else null


static func _sha(bytes: PackedByteArray) -> String:
	var ctx: = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	return ctx.finish().hex_encode().left(12)
