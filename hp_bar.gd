extends RefCounted





const WebColour: = preload("res://web_colour.gd")
const BODY: = "\r\nuniform float frac = 1.0;          // current health 0..1\r\nuniform float trail = 1.0;         // the lagging chip trail 0..1 (>= frac)\r\nuniform float flash = 0.0;         // 1 right after a hit, fades\r\nuniform float elite = 0.0;         // 1 = gold frame (bosses)\r\nuniform float aspect = 6.0;        // width / height of the quad\r\nuniform float segments = 4.0;\r\nuniform vec3 fill_lo = vec3(0.05, 0.38, 0.09);   // the fill's colours, bottom and top (green; the stamina bar sets yellow)\r\nuniform vec3 fill_hi = vec3(0.34, 0.92, 0.22);\r\nuniform float cd = -1.0;           // 0..1: a pale line along the bottom that fills (the dodge cooldown); < 0 = none\r\nuniform float pill = 0.0;          // 1 = the boss bar's pill: round ends, a bone rim\r\nuniform vec4 notch_a = vec4(-1.0); // up to eight black notches, each a place along the bar 0..1 (a boss's phase points); < 0 = none\r\nuniform vec4 notch_b = vec4(-1.0);\r\n\r\nvec4 bar_color(vec2 uv) {\r\n\tvec2 q = (uv - 0.5) * vec2(aspect, 1.0);\r\n\tq.x += q.y * mix(0.42, 0.0, pill);                    // slanted ends (the pill has none)\r\n\tfloat half_w = aspect * 0.5 - 0.18;\r\n\tfloat aa = 0.012 * aspect;\r\n\tfloat d_out = mix(max(abs(q.x) - half_w, abs(q.y) - 0.46), length(max(abs(q) - vec2(half_w - 0.46, 0.0), 0.0)) - 0.46, pill);\r\n\tfloat outer = smoothstep(aa, -aa, d_out);\r\n\tfloat t = mix(0.12, 0.15, elite);                      // frame thickness\r\n\tfloat in_w = half_w - t * 1.5;\r\n\tfloat in_h = 0.46 - t;\r\n\tfloat d_in = mix(max(abs(q.x) - in_w, abs(q.y) - in_h), length(max(abs(q) - vec2(in_w - in_h, 0.0), 0.0)) - in_h, pill);\r\n\tfloat inner = smoothstep(aa, -aa, d_in);\r\n\t// across / up the inside of the bar\r\n\tfloat u = clamp((q.x + in_w) / (2.0 * in_w), 0.0, 1.0);\r\n\tfloat v = clamp((q.y + in_h) / (2.0 * in_h), 0.0, 1.0);   // 0 bottom, 1 top\r\n\t// empty part: dark red that is a little brighter at the top\r\n\tvec3 col = mix(vec3(0.20, 0.02, 0.03), vec3(0.50, 0.07, 0.06), v);\r\n\t// chip trail: the health that was just lost\r\n\tif (u < trail) {\r\n\t\tcol = mix(vec3(0.95, 0.70, 0.30), vec3(1.0, 0.93, 0.62), v);\r\n\t}\r\n\t// the current health: a green with a glossy upper half, drains from the right\r\n\tfloat edge = smoothstep(frac + 0.004, frac - 0.004, u);\r\n\tvec3 green = mix(fill_lo, fill_hi, v);\r\n\tgreen += vec3(0.10, 0.16, 0.06) * smoothstep(0.66, 0.92, v);          // gloss band\r\n\tgreen *= 0.9 + 0.1 * sin(u * 90.0 + v * 6.0);                           // faint grain\r\n\tcol = mix(col, green, edge);\r\n\tcol = mix(col, vec3(0.75, 0.9, 1.0), step(v, 0.22) * step(u, cd) * step(0.0, cd));\r\n\t// a bright rim right at the cut so the drain edge reads\r\n\tcol += vec3(0.5, 0.6, 0.4) * smoothstep(0.014, 0.0, abs(u - frac)) * step(0.001, frac) * 0.6;\r\n\t// quarter notches\r\n\tfloat line = 1.0 - smoothstep(0.0, 0.012, min(fract(u * segments), 1.0 - fract(u * segments)));\r\n\tcol *= 1.0 - 0.45 * line * step(0.5, segments) * step(0.02, u) * step(u, 0.98);\r\n\t// phase notches: black strokes\r\n\tfloat nk = 0.0;\r\n\tfor (int i = 0; i < 4; i++) {\r\n\t\tnk = max(nk, (notch_a[i] >= 0.0 ? 1.0 : 0.0) * (1.0 - smoothstep(0.0035, 0.0065, abs(u - notch_a[i]))));\r\n\t\tnk = max(nk, (notch_b[i] >= 0.0 ? 1.0 : 0.0) * (1.0 - smoothstep(0.0035, 0.0065, abs(u - notch_b[i]))));\r\n\t}\r\n\tcol = mix(col, vec3(0.0), nk);\r\n\tcol += vec3(1.0, 0.95, 0.8) * flash * 0.7;\r\n\t// the frame: dark steel, or gold for elites, lit from the top\r\n\tvec3 steel = mix(vec3(0.07, 0.07, 0.09), vec3(0.36, 0.37, 0.42), smoothstep(0.30, 0.46, q.y));\r\n\tvec3 gold = mix(vec3(0.42, 0.28, 0.07), vec3(1.0, 0.82, 0.38), smoothstep(0.25, 0.46, q.y));\r\n\tgold = mix(gold, vec3(0.30, 0.19, 0.05), smoothstep(-0.2, -0.46, q.y));\r\n\tvec3 bone = mix(vec3(0.55, 0.48, 0.33), vec3(0.92, 0.86, 0.68), smoothstep(-0.3, 0.4, q.y));\r\n\tvec3 frame = mix(mix(steel, gold, elite), bone, pill);\r\n\tvec3 rgb = mix(frame, col, inner);\r\n\t// a soft dark shadow around the bar so it reads over any background\r\n\tfloat shadow = smoothstep(0.35, 0.0, d_out) * 0.5;\r\n\treturn vec4(rgb, max(outer, shadow * (1.0 - outer)));\r\n}\r\n"



































































const WORLD: = """
shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
""" + BODY + "\r\nvoid vertex() {\r\n\t// billboard: face the camera, keep the node's scale\r\n\tmat4 m = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);\r\n\tm[0] *= length(MODEL_MATRIX[0].xyz);\r\n\tm[1] *= length(MODEL_MATRIX[1].xyz);\r\n\tm[2] *= length(MODEL_MATRIX[2].xyz);\r\n\tMODELVIEW_MATRIX = VIEW_MATRIX * m;\r\n}\r\n\r\nvoid fragment() {\r\n\tvec4 c = bar_color(UV);\r\n\tALBEDO = pow(c.rgb, vec3(2.2));                      // the colours above are authored in sRGB\r\n\tALPHA = c.a;\r\n}\r\n"
















const HUD: = """
shader_type canvas_item;
""" + BODY + "\r\nvoid fragment() {\r\n\tCOLOR = bar_color(UV);\r\n}\r\n"








const OSRS_WORLD: = "\r\nshader_type spatial;\r\nrender_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;\r\nuniform sampler2D front : filter_nearest;\r\nuniform sampler2D back : filter_nearest;\r\nuniform float frac = 1.0;\r\nuniform float pixels = 30.0;\r\n\r\nvoid vertex() {\r\n\tmat4 m = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);\r\n\tm[0] *= length(MODEL_MATRIX[0].xyz);\r\n\tm[1] *= length(MODEL_MATRIX[1].xyz);\r\n\tm[2] *= length(MODEL_MATRIX[2].xyz);\r\n\tMODELVIEW_MATRIX = VIEW_MATRIX * m;\r\n}\r\n\r\nvoid fragment() {\r\n\tfloat fill = floor(frac * pixels + 0.0001);\r\n\tif (frac > 0.0) { fill = max(fill, 1.0); }\r\n\tvec4 c = floor(UV.x * pixels) < fill ? texture(front, UV) : texture(back, UV);\r\n\tALBEDO = pow(c.rgb, vec3(2.2));\r\n\tALPHA = c.a;\r\n}\r\n"
























static var _world_shader: Shader
static var _hud_shader: Shader
static var _osrs_shader: Shader



static func osrs_material() -> ShaderMaterial:
	if _osrs_shader == null:
		_osrs_shader = Shader.new()
		WebColour.set_code(_osrs_shader, OSRS_WORLD)
	var m: = ShaderMaterial.new()
	m.shader = _osrs_shader
	m.render_priority = 1
	var Win: = preload("res://osrs_window.gd")
	m.set_shader_parameter("front", Win.sprite("standard_health_30_0"))
	m.set_shader_parameter("back", Win.sprite("standard_health_30_1"))
	return m



static func world_material(elite: bool, width: float, height: float) -> ShaderMaterial:
	if _world_shader == null:
		_world_shader = Shader.new()
		WebColour.set_code(_world_shader, WORLD)
	var m: = ShaderMaterial.new()
	m.shader = _world_shader
	m.render_priority = 1
	m.set_shader_parameter("elite", 1.0 if elite else 0.0)
	m.set_shader_parameter("aspect", width / height)
	return m



static func stamina_material(width: float, height: float) -> ShaderMaterial:
	var m: = world_material(false, width, height)
	m.set_shader_parameter("segments", 1.0)
	m.set_shader_parameter("flash", 0.0)
	return m



static func stamina_tick(mat: ShaderMaterial, frac: float, tired: bool, cd: float) -> void :
	mat.set_shader_parameter("frac", frac)
	mat.set_shader_parameter("trail", frac)
	mat.set_shader_parameter("cd", cd)
	mat.set_shader_parameter("fill_lo", Vector3(0.5, 0.04, 0.03) if tired else Vector3(0.62, 0.45, 0.05))
	mat.set_shader_parameter("fill_hi", Vector3(0.95, 0.2, 0.15) if tired else Vector3(1.0, 0.85, 0.3))



static func prayer_tick(mat: ShaderMaterial, frac: float) -> void :
	mat.set_shader_parameter("frac", frac)
	mat.set_shader_parameter("trail", frac)
	mat.set_shader_parameter("fill_lo", Vector3(0.05, 0.28, 0.55))
	mat.set_shader_parameter("fill_hi", Vector3(0.36, 0.78, 1.0))



static func hud_material(elite: bool, size: Vector2) -> ShaderMaterial:
	if _hud_shader == null:
		_hud_shader = Shader.new()
		_hud_shader.code = HUD
	var m: = ShaderMaterial.new()
	m.shader = _hud_shader
	m.set_shader_parameter("elite", 1.0 if elite else 0.0)
	m.set_shader_parameter("aspect", size.x / size.y)
	m.set_shader_parameter("segments", 10.0 if elite else 4.0)
	return m




static func tick(mat: ShaderMaterial, st: Dictionary, frac: float, delta: float) -> void :
	if frac < float(st["shown"]) - 0.0005:
		st["flash"] = 1.0
		st["delay"] = 0.45
	st["shown"] = frac
	st["flash"] = maxf(float(st["flash"]) - delta * 5.0, 0.0)
	if float(st["trail"]) < frac:
		st["trail"] = frac
	st["delay"] = maxf(float(st["delay"]) - delta, 0.0)
	if float(st["delay"]) <= 0.0:
		st["trail"] = maxf(float(st["trail"]) - delta * 0.55, frac)
	mat.set_shader_parameter("frac", frac)
	mat.set_shader_parameter("trail", st["trail"])
	mat.set_shader_parameter("flash", st["flash"])



static func boss_style(mat: ShaderMaterial, percents: Array) -> void :
	mat.set_shader_parameter("pill", 1.0)
	mat.set_shader_parameter("segments", 0.0)
	var a: = Vector4(-1, -1, -1, -1)
	var b: = Vector4(-1, -1, -1, -1)
	for i in mini(percents.size(), 8):
		var v: = float(percents[i]) / 100.0
		if i < 4:
			a[i] = v
		else:
			b[i - 4] = v
	mat.set_shader_parameter("notch_a", a)
	mat.set_shader_parameter("notch_b", b)


static func boss_colour(mat: ShaderMaterial, frac: float) -> void :
	var lo: = Vector3(0.05, 0.38, 0.09)
	var hi: = Vector3(0.34, 0.92, 0.22)
	if frac <= 0.25:
		lo = Vector3(0.5, 0.04, 0.03)
		hi = Vector3(0.95, 0.2, 0.15)
	elif frac <= 0.5:
		lo = Vector3(0.7, 0.35, 0.03)
		hi = Vector3(1.0, 0.65, 0.15)
	elif frac <= 0.75:
		lo = Vector3(0.62, 0.55, 0.05)
		hi = Vector3(0.95, 0.9, 0.25)
	mat.set_shader_parameter("fill_lo", lo)
	mat.set_shader_parameter("fill_hi", hi)
