extends RefCounted




const SHADER: = "\r\nshader_type spatial;\r\nrender_mode cull_disabled, specular_disabled;\r\n\r\nuniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;\r\nuniform float flow_speed = 0.045;\r\nuniform float glow = 0.85;\r\nuniform float bubble_scale = 1.25;      // bubble cells per tile\r\nuniform float bubble_speed = 0.32;\r\nuniform vec3 bubble_color : source_color = vec3(1.0, 0.82, 0.30);\r\n\r\nvarying vec3 wpos;\r\n\r\nvec2 hash22(vec2 p) {\r\n\tvec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));\r\n\tq += dot(q, q.yzx + 33.33);\r\n\treturn fract((q.xx + q.yz) * q.zy);\r\n}\r\n\r\nfloat hash21(vec2 p) {\r\n\tvec3 q = fract(vec3(p.xyx) * 0.1031);\r\n\tq += dot(q, q.yzx + 33.33);\r\n\treturn fract((q.x + q.y) * q.z);\r\n}\r\n\r\nvoid vertex() {\r\n\twpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\r\n}\r\n\r\nvoid fragment() {\r\n\t// flowing, warped lava: two layers moving against each other\r\n\tvec2 warp = vec2(sin(wpos.z * 1.7 + TIME * 0.8), cos(wpos.x * 1.9 + TIME * 0.7)) * 0.025;\r\n\tvec3 a = texture(tex, UV + vec2(0.0, -TIME * flow_speed) + warp).rgb;\r\n\tvec3 b = texture(tex, UV * 1.6 + vec2(TIME * flow_speed * 0.7, TIME * flow_speed * 0.3) - warp).rgb;\r\n\tvec3 lava = mix(a, b, 0.45);\r\n\tfloat heat = dot(lava, vec3(0.30, 0.59, 0.11));\r\n\t// slow pulse of the glowing cracks, out of phase across the surface\r\n\tfloat pulse = 0.82 + 0.18 * sin(TIME * 1.3 + wpos.x * 0.9 + wpos.z * 0.7);\r\n\r\n\t// bubbles: a jittered grid in world space; each cell has a bubble that swells, brightens and pops\r\n\tvec2 g = wpos.xz * bubble_scale;\r\n\tvec2 cell = floor(g);\r\n\tvec2 f = fract(g);\r\n\tfloat dome = 0.0;\r\n\tfloat rim = 0.0;\r\n\tfloat flash = 0.0;\r\n\tfor (int j = -1; j <= 1; j++) {\r\n\t\tfor (int i = -1; i <= 1; i++) {\r\n\t\t\tvec2 n = vec2(float(i), float(j));\r\n\t\t\tvec2 id = cell + n;\r\n\t\t\tif (hash21(id + 7.0) > 0.7) { continue; }          // not every cell has a bubble\r\n\t\t\tvec2 centre = n + 0.2 + 0.6 * hash22(id);\r\n\t\t\tfloat t = fract(TIME * bubble_speed * (0.7 + 0.6 * hash21(id + 3.0)) + hash21(id));\r\n\t\t\tfloat r = (0.10 + t * 0.34) * (0.75 + 0.5 * hash21(id + 11.0));\r\n\t\t\tfloat d = length(f - centre);\r\n\t\t\tdome += smoothstep(r, r * 0.3, d) * (1.0 - t * 0.5);\r\n\t\t\trim += smoothstep(0.07, 0.0, abs(d - r)) * (1.0 - t * 0.7);\r\n\t\t\tflash += smoothstep(r * 1.6, 0.0, d) * smoothstep(0.9, 1.0, t);   // the pop\r\n\t\t}\r\n\t}\r\n\tvec3 col = lava * pulse;\r\n\tALBEDO = col * 0.25;\r\n\tALBEDO *= 1.0 - clamp(rim * 0.6, 0.0, 0.6);   // a darker skin stretched at the bubble edge\r\n\tEMISSION = col * col * glow * (0.5 + heat) + bubble_color * (dome * 0.55 + rim * 1.0 + flash * 1.8);\r\n\tROUGHNESS = 0.9;\r\n}\r\n"



































































static var _shader: Shader



static func is_lava_image(img: Image) -> bool:
	var r: = 0.0
	var g: = 0.0
	var b: = 0.0
	var n: = 0
	for x in range(4, img.get_width(), 16):
		for y in range(4, img.get_height(), 16):
			var c: = img.get_pixel(x, y)
			if c.a < 0.2:
				continue
			r += c.r
			g += c.g
			b += c.b
			n += 1
	return n > 0 and r / n > 0.8 and b / n < 0.3 and r > g * 1.3


static func make(tex: Texture2D) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var m: = ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("tex", tex)
	return m




const GLOW_SHADER: = "\r\nshader_type spatial;\r\nrender_mode unshaded, cull_disabled, @MODES@;\r\n\r\nuniform float opacity = 1.0;\r\nuniform float intensity = 0.8;\r\nvarying vec3 wpos;\r\n\r\nvoid vertex() {\r\n\twpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\r\n}\r\n\r\nvoid fragment() {\r\n\tfloat l = dot(COLOR.rgb, vec3(0.30, 0.59, 0.11));\r\n\tfloat hot = smoothstep(0.10, 0.55, l);                       // dark model faces stay dark rock\r\n\tfloat flick = 0.78 + 0.16 * sin(TIME * 2.1 + wpos.x * 1.1 + wpos.z * 1.6) + 0.08 * sin(TIME * 5.3 + wpos.x * 3.1 - wpos.z * 2.7);\r\n\tvec3 ember = mix(vec3(0.75, 0.05, 0.005), vec3(1.0, 0.22, 0.02), hot);\r\n\tALBEDO = ember * hot * intensity * flick * @CORE@;\r\n\tALPHA = opacity;\r\n}\r\n"





















static var _glow_core: Shader
static var _glow_halo: Shader
static var _glow_materials: = {}




static func make_glow(bucket: int) -> ShaderMaterial:
	if _glow_materials.has(bucket):
		return _glow_materials[bucket]
	var core: = bucket <= 1
	if core and _glow_core == null:
		_glow_core = Shader.new()
		_glow_core.code = GLOW_SHADER.replace("@MODES@", "blend_mix, depth_draw_opaque").replace("@CORE@", "1.0")
	if not core and _glow_halo == null:
		_glow_halo = Shader.new()
		_glow_halo.code = GLOW_SHADER.replace("@MODES@", "blend_add, depth_draw_never").replace("@CORE@", "0.17")
	var m: = ShaderMaterial.new()
	m.shader = _glow_core if core else _glow_halo
	m.set_shader_parameter("opacity", 1.0 if core else 1.0 - bucket / 255.0)
	m.render_priority = 0 if core else 1
	_glow_materials[bucket] = m
	return m




const SMOKE_SHADER: = "\r\nshader_type spatial;\r\nrender_mode unshaded, cull_disabled, blend_mix, depth_draw_never;\r\n\r\nuniform float opacity = 0.5;\r\nuniform float rise_height = 3.2;\r\nuniform float rise_speed = 0.11;\r\nvarying float life;\r\n\r\nvoid vertex() {\r\n\t// UV.x is the vent's phase: every vent (and each of its two puff groups) runs on its own clock\r\n\tlife = fract(TIME * rise_speed + UV.x);\r\n\tVERTEX.y += life * rise_height;\r\n\tVERTEX.x += sin(TIME * 0.6 + UV.x * 25.0) * 0.35 * life;\r\n\tVERTEX.z += cos(TIME * 0.5 + UV.x * 17.0) * 0.30 * life;\r\n}\r\n\r\nvoid fragment() {\r\n\t// lit orange from the vent at the bottom, cooling to dim grey-brown smoke as it rises\r\n\tALBEDO = mix(vec3(1.0, 0.42, 0.12), vec3(0.34, 0.27, 0.25), smoothstep(0.0, 0.45, life)) * (0.5 + 0.5 * COLOR.r);\r\n\tALPHA = opacity * smoothstep(0.0, 0.18, life) * (1.0 - smoothstep(0.55, 1.0, life));\r\n}\r\n"























static var _smoke_shader: Shader
static var _smoke_materials: = {}



static func make_smoke(bucket: int) -> ShaderMaterial:
	if _smoke_materials.has(bucket):
		return _smoke_materials[bucket]
	if _smoke_shader == null:
		_smoke_shader = Shader.new()
		_smoke_shader.code = SMOKE_SHADER
	var m: = ShaderMaterial.new()
	m.shader = _smoke_shader
	m.set_shader_parameter("opacity", clampf((1.0 - bucket / 255.0) * 6.0, 0.15, 0.7))
	m.render_priority = 2
	_smoke_materials[bucket] = m
	return m



static var _surface_material: ShaderMaterial

static func make_surface() -> ShaderMaterial:
	if _surface_material != null:
		return _surface_material
	var material: = ShaderMaterial.new()
	var shader: = Shader.new()
	shader.code = SHADER.replace("vec3 a = texture(tex, UV + vec2(0.0, -TIME * flow_speed) + warp).rgb;", "vec3 a = COLOR.rgb * (0.82 + 0.18 * sin(wpos.x * 2.0 + wpos.z * 1.4 - TIME));").replace("vec3 b = texture(tex, UV * 1.6 + vec2(TIME * flow_speed * 0.7, TIME * flow_speed * 0.3) - warp).rgb;", "vec3 b = COLOR.rgb;")
	material.shader = shader
	_surface_material = material
	return material
