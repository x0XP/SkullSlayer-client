extends AudioStreamPlayer3D






const WorldFx: = preload("res://world_fx.gd")
const WebColour: = preload("res://web_colour.gd")
const SPARKLE_TEX: = 34
const LEAF_TEX: = 8
const SOUND: = 3134
const GAIN_DB: = -16.0
const REACH: = 7.0
const WIND_BOOST: = 1.6
const SCROLL: = 0.78

const WIND: = "\r\nuniform float wind = 1.0;\r\ninstance uniform vec3 pivot = vec3(0.0);       // the trunk's foot, in the mesh's own space\r\ninstance uniform vec3 up_local = vec3(0.0, 1.0, 0.0);\r\ninstance uniform float tree_height = 3.0;       // along up_local, in the mesh's own units\r\nvarying vec3 wp;\r\n\r\nvoid vertex() {\r\n\tfloat h = clamp(dot(VERTEX - pivot, up_local) / max(tree_height, 0.001), 0.0, 1.0);\r\n\twp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\r\n\tvec3 wpiv = (MODEL_MATRIX * vec4(pivot, 1.0)).xyz;\r\n\tfloat ph = wpiv.x * 0.31 + wpiv.z * 0.27;\r\n\tfloat w = wind * h * h;\r\n\t// the crown leans slowly, the leaves shiver a little on top (world tiles, as WorldFx's TREE_SHADER)\r\n\tvec3 off = vec3(sin(TIME * 0.8 + ph) * 0.06 + sin(TIME * 2.6 + wp.z * 2.3 + ph) * 0.015, 0.0,\r\n\t\t\tcos(TIME * 0.65 + ph * 1.3) * 0.045 + cos(TIME * 2.2 + wp.x * 2.1 + ph) * 0.012) * w;\r\n\tVERTEX += (inverse(MODEL_MATRIX) * vec4(off, 0.0)).xyz;\r\n}\r\n"



















const LEAF_SHADER: = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
""" + WIND + "\r\nvoid fragment() {\r\n\tvec4 t = texture(tex, UV);\r\n\tvec3 c = COLOR.rgb;\r\n\tc = mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));     // the cache's colours are sRGB\r\n\tALBEDO = c * t.rgb;\r\n\tALPHA = t.a;\r\n\tALPHA_SCISSOR_THRESHOLD = 0.5;\r\n\tROUGHNESS = 0.9;\r\n}\r\n"











const SPARKLE_SHADER: = """
shader_type spatial;
render_mode cull_disabled, unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap;
uniform float scroll = 0.78;
uniform float glow = 1.5;
""" + WIND + "\r\nvoid fragment() {\r\n\tvec2 uv = UV - vec2(0.0, TIME * scroll);                      // the stars drift down, as OSRS animates the texture\r\n\tvec4 t = texture(tex, uv);\r\n\t// each star twinkles on its own beat: a hash of its cell in the texture picks the speed and phase\r\n\tfloat r = fract(sin(dot(floor(uv * 6.0), vec2(12.9898, 78.233))) * 43758.5453);\r\n\tfloat tw = pow(0.5 + 0.5 * sin(TIME * (1.6 + 3.2 * r) + r * 6.2832), 2.0);\r\n\tALBEDO = t.rgb * glow * (0.25 + 0.75 * tw);\r\n\tALPHA = t.a;\r\n}\r\n"











static var _leaf_mat: ShaderMaterial
static var _sparkle_mat: ShaderMaterial



static func dress(root: Node) -> int:
	var groups: = {}
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi: = c as MeshInstance3D
		if mi.mesh != null and mi.mesh.get_surface_count() > 0 and _tex_of(mi, 0) != -2:
			var g: Array = groups.get(mi.get_parent(), [])
			g.append(mi)
			groups[mi.get_parent()] = g
	var n: = 0
	for parent in groups:
		var meshes: Array = groups[parent]
		if not meshes.any( func(m): return _has_tex(m, SPARKLE_TEX)):
			continue
		if (parent as Node).has_node("MagicTreeSound"):
			continue
		n += 1
		_make_mats()
		var mi0: MeshInstance3D = meshes[0]
		var up: Vector3 = (mi0.transform.basis.inverse() * Vector3.UP).normalized()
		var box: AABB = mi0.mesh.get_aabb()
		for m in meshes:
			box = box.merge((m as MeshInstance3D).mesh.get_aabb())
		var lo: = INF
		var hi: = - INF
		for i in 8:
			var d: = box.get_endpoint(i).dot(up)
			lo = minf(lo, d)
			hi = maxf(hi, d)
		var mid: = box.get_center()
		var pivot: = mid + up * (lo - mid.dot(up))
		for m in meshes:
			var mi: = m as MeshInstance3D
			var swayed: = false
			for s in mi.mesh.get_surface_count():
				var t: = _tex_of(mi, s)
				if t != SPARKLE_TEX and t != LEAF_TEX:
					continue
				var mat: Material = _sparkle_mat if t == SPARKLE_TEX else _leaf_mat
				if str(mi.mesh.surface_get_name(s)).begins_with("cat_"):
					mi.set_surface_override_material(s, mat)
				else:
					mi.material_override = mat
				swayed = true
			if swayed:
				mi.set_instance_shader_parameter("pivot", pivot)
				mi.set_instance_shader_parameter("up_local", up)
				mi.set_instance_shader_parameter("tree_height", maxf(hi - lo, 0.001))
		var snd: AudioStreamPlayer3D = load("res://magic_tree_fx.gd").new()
		snd.name = "MagicTreeSound"
		snd.position = mi0.transform * (pivot + up * (hi - lo) * 0.6)
		(parent as Node).add_child(snd)
	return n




static func _tex_of(mi: MeshInstance3D, s: int) -> int:
	if not (mi.mesh is ArrayMesh):
		return -2
	var sn: = str(mi.mesh.surface_get_name(s))
	if sn.begins_with("cat_"):
		return int(sn.substr(4)) if sn.substr(4).is_valid_int() else -1
	var nm: = String(mi.name)
	var last: = nm.get_slice("_", nm.get_slice_count("_") - 1)
	if last == "n":
		return -1
	if last.begins_with("t") and last.substr(1).is_valid_int():
		return int(last.substr(1))
	return -2


static func _has_tex(mi: MeshInstance3D, tex: int) -> bool:
	for s in mi.mesh.get_surface_count():
		if _tex_of(mi, s) == tex:
			return true
	return false


static func _make_mats() -> void :
	if _leaf_mat != null:
		return
	var A = load("res://world/wb_assets.gd")
	var wind: = WIND_BOOST * (float(WorldFx.gfx.p["wind_strength"]) if WorldFx.gfx != null else 1.0)
	_leaf_mat = ShaderMaterial.new()
	_leaf_mat.shader = Shader.new()
	WebColour.set_code(_leaf_mat.shader, LEAF_SHADER)
	_leaf_mat.set_shader_parameter("tex", A.cache_texture(LEAF_TEX))
	_leaf_mat.set_shader_parameter("wind", wind)
	_sparkle_mat = ShaderMaterial.new()
	_sparkle_mat.shader = Shader.new()
	WebColour.set_code(_sparkle_mat.shader, SPARKLE_SHADER)
	_sparkle_mat.set_shader_parameter("tex", A.cache_texture(SPARKLE_TEX))
	_sparkle_mat.set_shader_parameter("scroll", SCROLL)
	_sparkle_mat.set_shader_parameter("wind", wind)




var _check: = 0.0


func _ready() -> void :
	max_distance = REACH
	unit_size = 2.0
	attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	var main: = get_tree().current_scene
	var sfx = main.get("sfx") if main != null else null
	var one: AudioStreamWAV = sfx.stream(SOUND) if sfx != null else null
	if one == null:
		set_process(false)
		return
	var s: AudioStreamWAV = one.duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = s.data.size() / (4 if s.stereo else 2) - 1
	stream = s
	pitch_scale = randf_range(0.94, 1.06)



func _process(delta: float) -> void :
	_check -= delta
	if _check > 0.0:
		return
	_check = 0.5
	var sfx = get_tree().current_scene.get("sfx")
	var g: float = float(sfx.volume) * float(sfx.ambience) if sfx != null else 0.0
	if not get_parent().get_children().any( func(c): return c is MeshInstance3D and c.visible):
		g = 0.0
	if g < 0.002:
		if playing:
			stop()
		return
	volume_db = GAIN_DB + linear_to_db(g)
	if not playing:
		play(randf() * (stream as AudioStreamWAV).get_length())
