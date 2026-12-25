extends RefCounted










const PAL: = {
	"smoke": [Color("1d1613"), Color("8f3a10"), Color("e8902a"), Color("2b2320"), Color("c65a18")], 
	"shadow": [Color("0b0714"), Color("28154a"), Color("4b2f7c"), Color("180d2a"), Color("6b45a0")], 
	"blood": [Color("2a0507"), Color("43080b"), Color("620f0d"), Color("37070a"), Color("711512")], 
	"ice": [Color("274f74"), Color("86bcd8"), Color("dff0f8"), Color("5f9fc4"), Color("dcedf5")], 
	"zaros": [Color("0a0414"), Color("3d1470"), Color("7a35c4"), Color("1a0b2e"), Color("8a45cc")], 
	"rot": [Color("1c1d0e"), Color("545a1e"), Color("959b3e"), Color("30341a"), Color("8a9038")], 
}
const LAY: = 0.035
const BODIES: = 10


const COMMON: = "\r\nuniform float u = 0.0;\r\nuniform float amount = 1.0;\r\nuniform float floor_y = 0.0;\r\nuniform float wide = 0.085;\r\nuniform float heave = 0.12;\r\nuniform float fill = 0.0;\r\nuniform float clench = 0.0;\r\nuniform vec3 deep : source_color;\r\nuniform vec3 seep : source_color;\r\nuniform vec3 hot : source_color;\r\nuniform vec4 bodies[10];                // x, z, radius of everyone standing near: nothing grows through them\r\nuniform vec3 from_at;\r\nuniform vec3 to_at;\r\nuniform float girth = 0.09;\r\nuniform float arch = 0.5;\r\nvarying vec3 col;\r\nvarying vec3 world;\r\nvarying vec4 info;                      // mode, alpha, textured, hidden\r\nfloat st(float a, float b, float x) { return smoothstep(a, b, x); }\r\nvec3 lin(vec3 c) { return pow(c, vec3(2.2)); }\r\nmat3 turn(vec3 e) {\r\n\tvec3 s = sin(e); vec3 c = cos(e);\r\n\treturn mat3(vec3(c.y, 0.0, -s.y), vec3(0.0, 1.0, 0.0), vec3(s.y, 0.0, c.y)) * mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c.x, s.x), vec3(0.0, -s.x, c.x)) * mat3(vec3(c.z, s.z, 0.0), vec3(-s.z, c.z, 0.0), vec3(0.0, 0.0, 1.0));\r\n}\r\nfloat room(vec2 p) {\r\n\tfloat r = 1.0;\r\n\tfor (int i = 0; i < 10; i++) if (bodies[i].z > 0.0) r = min(r, smoothstep(bodies[i].z * 0.7, bodies[i].z * 1.12, distance(p, bodies[i].xy)));\r\n\treturn r;\r\n}\r\nvec3 path(float f, float k, vec3 side) {\r\n\tfloat e = sin(f * PI);\r\n\treturn mix(from_at, to_at, f) + vec3(0.0, e * arch * (0.7 + 0.3 * k) + 0.1 * e * sin(f * 11.0 + k * 3.0), 0.0) + side * e * 0.28 * sin(f * 8.0 + k * 2.1 + u * 7.0);\r\n}\r\n"


































const SOLID: = """shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D stone : source_color, filter_linear, repeat_enable;
uniform vec3 gain = vec3(1.0);
""" + COMMON + "\r\nvoid vertex() {\r\n\tvec4 a = CUSTOM0; vec4 b = CUSTOM1; vec4 d = CUSTOM2;\r\n\tint mode = int(b.x + 0.5);\r\n\tfloat t = u < 1.0 ? u : max(1.0, u - d.w);\r\n\tfloat gone = st(1.45, 2.0, t);\r\n\tvec3 v = VERTEX; col = lin(COLOR.rgb); info = vec4(b.x, 1.0, 0.0, 0.0); float pull = 0.0;\r\n\tif (mode == 0 || mode == 1) {\r\n\t\tfloat hit = st(1.0, 1.08, t) * (1.0 - st(1.08, 1.6, t));\r\n\t\tfloat open = (wide * st(a.z, a.z + 0.55, t) * a.w * (1.0 + 0.45 * hit) + fill * 0.34 * st(a.z + 0.2, a.z + 0.85, t)) * (1.0 - gone) * amount;\r\n\t\tvec3 c = vec3(a.x, v.y, a.y); float r = max(distance(c, v), 0.01);\r\n\t\tfloat lit = st(a.z + 0.22, a.z + 0.7, t);\r\n\t\tif (mode == 0) {\r\n\t\t\tif (b.z > 0.5) v = mix(v, c, clamp(open * (b.y > 0.5 ? (fill < 0.05 ? 0.5 : 0.8) : 1.0) / r, 0.0, 0.96));\r\n\t\t\tfloat heat = clamp(st(0.55, 1.0, t) * (1.0 - st(1.15, 1.7, t)) * (0.45 + 0.75 * d.x), 0.0, 1.0);\r\n\t\t\tcol = b.y > 0.5 ? mix(deep, mix(seep, hot, heat), lit) : deep;\r\n\t\t\tv.y += 0.035 * (1.0 + 0.15 * b.y); pull = 0.03 + 0.012 * b.y;\r\n\t\t\tif (open < 0.004) v = c;\r\n\t\t} else {\r\n\t\t\tfloat t0 = d.y * 0.35; float up = heave * (0.4 + d.x * 1.6) * st(0.35 + t0, 1.0, t) * (1.0 - st(1.35, 1.9, t)) * amount;\r\n\t\t\tif (t > 1.0) up += heave * 3.2 * sin(clamp((t - 1.0) / 0.4, 0.0, 1.0) * PI) * (0.4 + d.x) * amount;\r\n\t\t\tvec3 off = mix(v, c, clamp(open / r, 0.0, 0.96)) - c;\r\n\t\t\tif (up < 0.006) v = c;\r\n\t\t\telse if (b.y > 2.5) { v = c + off * b.z + vec3(0.0, 0.031, 0.0); col = deep; pull = 0.02; }\r\n\t\t\telse {\r\n\t\t\t\tvec3 ax = normalize(vec3(fract(d.x * 37.7) - 0.5, 0.0, fract(d.x * 91.3) - 0.5) + vec3(0.001, 0.0, 0.0)); float g = clamp(up * 0.9, 0.0, 0.5);\r\n\t\t\t\tvec3 o = off * (b.y > 0.5 ? 0.8 : 0.97) * b.z; o = o * cos(g) + cross(ax, o) * sin(g) + ax * dot(ax, o) * (1.0 - cos(g));\r\n\t\t\t\tUV = v.xz * 0.4; info.z = b.y < 0.2 ? 1.0 : 0.0;\r\n\t\t\t\tv = c + o + vec3(0.0, 0.035 + up + (b.y > 0.5 ? -0.16 : 0.02), 0.0);\r\n\t\t\t\tcol = info.z > 0.5 ? vec3(1.0 + ax.x * 0.12) : mix(lin(vec3(0.30, 0.335, 0.44)), seep, 0.25 * st(0.6, 1.0, t)) * (0.8 + 0.3 * fract(d.x * 13.0 + b.w));\r\n\t\t\t}\r\n\t\t}\r\n\t} else if (mode == 2) {\r\n\t\tfloat k = b.y; float w = (d.z > 0.5 && t >= 1.0) ? max(1.45, 1.0 + st(1.0, 1.1, t) * 0.9) : t;\r\n\t\tfloat f = w < 1.0 ? b.z * st(a.w, 1.0, w) : mix(b.z, 1.0, st(1.0, 1.13 + k * 0.05, w));\r\n\t\tf *= (1.0 - st(1.42 + k * 0.12, 1.85 + k * 0.1, w)) * amount * room(d.xy);\r\n\t\tv = f < 0.015 ? vec3(d.x, floor_y - 0.3, d.y) : v - a.xyz * (1.0 - f);\r\n\t} else if (mode == 3) {\r\n\t\tfloat k = b.y; float f = t < 1.0 ? 0.2 * st(a.w, a.w + 0.35, t) : 0.2 + 0.8 * st(1.0, 1.12, t);\r\n\t\tf *= (1.0 - st(1.25 + 0.3 * k, 1.75 + 0.2 * k, t)) * amount * (0.35 + 0.65 * room(a.xz));\r\n\t\tfloat h = b.w * f * (0.55 + 0.45 * abs(sin(TIME * 9.0 + k * 20.0 + b.z * 2.1))); float y = v.y;\r\n\t\tv = a.xyz + vec3(v.x, 0.0, v.z) * (0.5 + 0.7 * f) + vec3(sin(TIME * 7.0 + k * 9.0 + b.z), 0.0, cos(TIME * 6.0 + k * 5.0)) * h * 0.2 * y * y + vec3(0.0, y * h, 0.0);\r\n\t\tif (f < 0.03) v = a.xyz - vec3(0.0, 0.3, 0.0);\r\n\t} else if (mode == 4) {\r\n\t\tfloat q = (t - 1.0) / 0.6; bool on = q > 0.0 && q < 1.0;\r\n\t\tv = on ? a.xyz + turn(vec3(b.y * 9.0 * q, b.w, b.z * 8.0 * q)) * v * (1.0 - st(0.75, 1.0, q)) + vec3(b.y * 0.8 * q, 4.0 * a.w * q * (1.0 - q) + 0.05, b.z * 0.8 * q) : vec3(a.x, floor_y - 0.3, a.z);\r\n\t} else if (mode == 5) {\r\n\t\tfloat f = b.y < 0.5 ? (t < 1.0 ? 0.55 * st(0.35, 1.0, t) : mix(0.55, 1.0, st(1.0, 1.12, t))) : st(0.25, 1.0, t);\r\n\t\tf *= (1.0 - st(1.6, 2.0, t)) * amount; float cl = b.y < 0.5 ? st(1.0, 1.14, t) : clench;\r\n\t\tv += a.xyz * cl - vec3(0.0, a.w * (1.0 - f), 0.0);\r\n\t\tif (f < 0.015) v.y = floor_y - 0.5;\r\n\t} else if (mode == 6) {\r\n\t\tfloat h0 = st(0.0, 0.55, u); float h1 = st(0.45, 1.0, u); float f = mix(h1, h0, a.x);\r\n\t\tvec3 s = normalize(cross(to_at - from_at, vec3(0.0, 1.0, 0.0)) + vec3(0.0001, 0.0, 0.0));\r\n\t\tfloat g = girth * (0.35 + 0.65 * a.x) * (1.0 - 0.22 * a.y) * (h0 > 0.02 && h1 < 0.98 ? 1.0 : 0.0);\r\n\t\tv = path(f, a.y, s) + (s * a.z + vec3(0.0, a.w, 0.0)) * g;\r\n\t} else if (mode == 10) {\r\n\t\tbool dart = d.x < 0.0; float near = st(0.1, dart ? 0.82 : 1.0, t);\r\n\t\tfloat r = mix(a.z, b.z, near); float w = a.x + b.y * min(t, dart ? 0.82 : 1.2) + (d.w > 0.5 ? TIME * 0.7 : 0.0);\r\n\t\tvec3 o = vec3(sin(w), 0.0, cos(w)); float dash = dart ? clamp((t - 0.82 - 0.06 * fract(a.x * 1.7)) / 0.12, 0.0, 1.0) : 0.0;\r\n\t\tvec3 at = o * r + vec3(0.0, max(mix(a.y, b.w, near) + (b.z > 0.0 ? 0.04 * sin(TIME * 4.0 + a.x * 3.0) * (1.0 - dash) : 0.0), 0.2), 0.0);\r\n\t\tif (dart) {          // (it turns its point to them, darts in, reaches them at the hit and comes out behind)\r\n\t\t\tvec3 c = vec3(0.0, d.y, 0.0); vec3 f = normalize(c - at);\r\n\t\t\to = normalize(mix(o, -f, st(0.3, 0.75, t))); at = mix(at, c, dash * dash) - f * (d.x * st(1.0, 1.1, t));\r\n\t\t}\r\n\t\tvec3 s = normalize(cross(vec3(0.0, 1.0, 0.0), o)); vec3 h = cross(o, s);\r\n\t\tv = to_at + at + (s * v.x + h * v.y + o * v.z) * st(a.w, a.w + 0.35, t) * (1.0 - st(1.16 + d.z, 1.45 + d.z, t)) * amount;\r\n\t} else if (mode == 11) {          // (a spiked ball flies from her to just over them, breaks up, and every piece homes in and pierces them at the hit)\r\n\t\tvec3 top = to_at + vec3(0.0, 3.0, 0.0); vec3 c = to_at + vec3(0.0, d.y, 0.0); float open = st(0.6, 0.7, t);\r\n\t\tfloat w0 = a.x + TIME * 5.0; float w = a.x + b.y * st(0.6, 0.95, t); float k0 = sqrt(max(1.0 - a.y * a.y, 0.0));\r\n\t\tvec3 e = vec3(sin(w0) * k0, a.y, cos(w0) * k0); vec3 mid = to_at + vec3(sin(w) * a.z, a.w, cos(w) * a.z);\r\n\t\tfloat fly = st(0.2 + b.z, 0.62, t); vec3 ball = mix(from_at, top, fly) + vec3(0.0, 0.5 * sin(fly * PI), 0.0);\r\n\t\tfloat x = clamp((t - 0.6 - 0.04 * fract(a.x * 1.7)) / 0.36, 0.0, 1.0);\r\n\t\tfloat q = x < 0.5 ? 0.5 * (1.0 - pow(1.0 - 2.0 * x, 1.7)) : 0.5 + 0.5 * pow(2.0 * x - 1.0, 1.8);\r\n\t\tvec3 p1 = 2.0 * mid - 0.5 * (top + c); vec3 way = normalize(2.0 * (1.0 - q) * (p1 - top) + 2.0 * q * (c - p1) + vec3(0.0001, 0.0, 0.0));\r\n\t\tvec3 f = normalize(mix(way, normalize(c - mid), st(0.25, 0.5, q) * (1.0 - st(0.6, 0.9, q))));\r\n\t\tvec3 at = t < 0.6 ? ball : (1.0 - q) * (1.0 - q) * top + 2.0 * q * (1.0 - q) * p1 + q * q * c;\r\n\t\tat += e * b.w * (1.0 - open) + f * d.x * st(1.0, 1.1, t);\r\n\t\tvec3 o = normalize(mix(-e, -f, open) + vec3(0.0001, 0.0, 0.0)); vec3 s = normalize(cross(vec3(0.0, 1.0, 0.0), o) + vec3(0.0, 0.0, 0.0001)); vec3 h = cross(o, s);\r\n\t\tv = at + (s * v.x + h * v.y + o * v.z) * st(b.z, b.z + 0.16, t) * (1.0 - st(1.16 + d.z, 1.45 + d.z, t)) * amount;\r\n\t} else if (mode == 7) {\r\n\t\tv += a.xyz * step(b.y, st(1.0, 1.12, t)) * (1.0 - st(1.45, 1.95, t)) * amount; v.y += 0.05 + 0.01 * b.z; pull = 0.05 + 0.012 * b.z;\r\n\t} else if (mode == 8) {\r\n\t\tfloat k = st(b.z, b.z + 0.3, t) * (1.0 - st(1.4, 1.95, t)) * amount;\r\n\t\tv += a.xyz * k * (b.y > 0.5 ? 0.5 : 1.0); v.y += 0.04 + 0.006 * b.y; pull = 0.04 + 0.012 * b.y;\r\n\t\tcol = b.y > 0.5 ? mix(deep, mix(seep, hot, st(0.6, 1.0, t) * 0.7), st(b.z + 0.12, b.z + 0.5, t)) : deep;\r\n\t}\r\n\tworld = v; VERTEX = v;\r\n\tvec4 e = MODELVIEW_MATRIX * vec4(v, 1.0); e.xyz -= normalize(e.xyz) * pull; POSITION = PROJECTION_MATRIX * e;\r\n}\r\nvoid fragment() {\r\n\tif (world.y < floor_y - 0.02) discard;\r\n\tALBEDO = col;\r\n}\r\n"































































































const LIT_GAIN: = Vector3(3.6, 3.3, 2.5)
const LIT_END: = "\tNORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);\r\n\tALBEDO = min((info.z > 0.5 ? texture(stone, UV).rgb * col : col) * gain, vec3(1.0));\r\n\tROUGHNESS = 1.0; SPECULAR = 0.0;\r\n}\r\n"




const SOFT: = """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, blend_mix;
""" + COMMON + "\r\nvoid vertex() {\r\n\tvec4 a = CUSTOM0; vec4 b = CUSTOM1; vec4 d = CUSTOM2;\r\n\tfloat t = u < 1.0 ? u : max(1.0, u - d.w);\r\n\tfloat q = (t - a.w) / b.z; bool on = q > 0.0 && q < 1.0;\r\n\tcol = mix(lin(COLOR.rgb), lin(vec3(d.x, d.y, d.z)), clamp(q * 1.7 + 0.15, 0.0, 1.0)) * (0.55 + 0.5 * (VERTEX.y * 0.5 + 0.5) + 0.1 * VERTEX.z);\r\n\tinfo = vec4(9.0, on ? 0.5 * st(0.0, 0.18, q) * (1.0 - st(0.6, 1.0, q)) * amount : 0.0, 0.0, 0.0);\r\n\tvec3 v = a.xyz + vec3(0.0, on ? b.x * q : -1.0, 0.0) + VERTEX * (on ? b.y * (0.35 + 0.8 * q) : 0.0);\r\n\tif (b.w > 1.5) {          // (power escaping: 2 a faint shaft out of a crack, 3 a spark rising from it, 4 the flash of a shot at the height a.y over `to_at`)\r\n\t\tfloat k = st(b.y, 1.0, t) * 0.6 + 0.8 * st(1.0, 1.06, t) * (1.0 - st(1.08, 1.5, t)); k *= (1.0 - st(1.2, 1.7, t)) * amount;\r\n\t\tcol = lin(mix(hot * 0.95 / max(max(hot.r, hot.g), max(hot.b, 0.01)), vec3(1.0), 0.15)); float flick = 0.8 + 0.2 * sin(TIME * 6.0 + b.z * 40.0);\r\n\t\tif (b.w < 2.5) { v = a.xyz + VERTEX * vec3(1.0, b.x * k * flick, 1.0); info.y = 0.75 * k * flick * (1.0 - clamp(VERTEX.y, 0.0, 1.0)); }\r\n\t\telse if (b.w < 3.5) { float f = fract(TIME * (0.5 + 0.4 * b.z) + b.z * 7.0); v = a.xyz + vec3(0.06 * sin(f * 9.0 + b.z * 30.0), 0.05 + b.x * f, 0.06 * cos(f * 8.0 + b.z * 20.0)) + VERTEX * (1.0 - f) * min(k * 1.6, 1.0); info.y = min(1.6 * k, 0.9) * (1.0 - f * f); }\r\n\t\telse { float g = st(a.w, a.w + 0.1, t); v = to_at + vec3(0.0, a.y, 0.0) + VERTEX * (0.3 + 0.7 * g) * step(a.w, t); info.y = 0.45 * a.x * step(a.w, t) * (1.0 - st(a.w + 0.04, a.w + 0.24, t)) * amount; }\r\n\t} else if (b.w > 0.5) {          // (the block of ice round `to_at`: it closes from the feet up, and falls apart along its faces)\r\n\t\tfloat g = st(0.0, 1.0, t); float off = st(1.29, 1.65, t);\r\n\t\tcol = lin(COLOR.rgb); info.y = b.y * st(0.0, 0.4, t) * (1.0 - st(1.4, 1.65, t)) * amount;\r\n\t\tv = to_at + mix(VERTEX, a.xyz, off * 0.6) * vec3(mix(0.8, 1.0, g), g, mix(0.8, 1.0, g)) + vec3(a.x, 0.25, a.z) * off * 0.9;\r\n\t}\r\n\tworld = v; VERTEX = v;\r\n}\r\nvoid fragment() { if (info.y < 0.01 || world.y < floor_y) discard; ALBEDO = col; ALPHA = info.y; }\r\n"






















static var _kept: = {}
static var _solid: Shader
static var _soft: Shader
static var _lit: Shader


class Geo:
	static func hs(x: float, z: float) -> float:
		return fposmod(sin(x * 12.9898 + z * 78.233) * 43758.5453, 1.0)

	static func hp(p: Vector3) -> float:
		return hs(snappedf(p.x, 0.01), snappedf(p.z, 0.01))

	static func inside(z: Dictionary, p: Vector3) -> bool:
		var c: Vector3 = z["c"]
		var x: = p.x - c.x
		var y: = p.z - c.z
		match z["k"]:
			"c": return x * x + y * y <= float(z["r"]) * float(z["r"])
			"b": return absf(x) <= z["r"] and absf(y) <= z["r"]
			"w":
				var l: = sqrt(x * x + y * y)
				return l <= z["r"] and l > 0.35 and absf(angle_difference(atan2(x, y), z["yaw"])) <= z["arc"] * 0.5
			"p": return off(z, p).x <= z["w"]
		return false


	static func off(z: Dictionary, p: Vector3) -> Vector2:
		var pts: PackedVector3Array = z["pts"]
		var q: = Vector2(p.x, p.z)
		var best: = Vector2(q.distance_to(Vector2(pts[0].x, pts[0].z)), 0.0)
		var gone: = 0.0
		for i in range(1, pts.size()):
			var a: = Vector2(pts[i - 1].x, pts[i - 1].z)
			var d: = Vector2(pts[i].x, pts[i].z) - a
			var l: = d.length()
			if l < 0.001:
				continue
			var k: = (q - a).dot(d) / l
			var at: = a + d / l * clampf(k, 0.0, l)
			if q.distance_to(at) < best.x:
				best = Vector2(q.distance_to(at), gone + (maxf(k, 0.0) if i == pts.size() - 1 else clampf(k, 0.0, l)))
			gone += l
		return best


	static func reach(z: Dictionary, p: Vector3) -> float:
		if z["k"] == "p":
			return clampf(off(z, p).y / float(z["e"]), 0.0, 1.0)
		var c: Vector3 = z["c"]
		return clampf(Vector2(p.x - c.x, p.z - c.z).length() / float(z["e"]), 0.0, 1.0)




static func circle(c: Vector3, r: float) -> Dictionary:
	return {"k": "c", "c": c, "r": r, "e": r}


static func box(c: Vector3, half: float) -> Dictionary:
	return {"k": "b", "c": c, "r": half, "e": half * 1.35}



static func wedge(c: Vector3, r: float, yaw: float, arc: float) -> Dictionary:
	return {"k": "w", "c": c, "r": r, "e": r, "yaw": yaw, "arc": arc}




static func path(points: PackedVector3Array, half: float, lag: = 0.0) -> Dictionary:
	var box_: = AABB(points[0], Vector3.ZERO)
	var long: = 0.0
	for i in range(1, points.size()):
		box_ = box_.expand(points[i])
		long += points[i].distance_to(points[i - 1])
	return {"k": "p", "c": box_.get_center(), "pts": points, "w": half, "len": long, "r": maxf(box_.size.x, box_.size.z) * 0.5 + half, "e": long + half, "lag": lag}



static func along(z: Dictionary, k: float) -> Vector3:
	var pts: PackedVector3Array = z["pts"]
	var left: float = float(z["len"]) * k
	for i in range(1, pts.size()):
		var d: = pts[i].distance_to(pts[i - 1])
		if left <= d and d > 0.0:
			return pts[i - 1].lerp(pts[i], left / d)
		left -= d
	return pts[-1]



class Build:
	var open: Callable
	var rng: = RandomNumberGenerator.new()
	var parts: = [_part(), _part(), _part()]
	var into: = 0
	var a0: = [0.0, 0.0, 0.0, 0.0]
	var a1: = [0.0, 0.0, 0.0, 0.0]
	var a2: = [0.0, 0.0, 0.0, 0.0]
	var jitter: = 0.06
	var low: = Vector3(INF, INF, INF)
	var high: = - Vector3(INF, INF, INF)
	var lamps: = []
	var _stones: = {}
	var opts: = {}

	func _init(floor_at: = Callable()) -> void :
		open = floor_at
		rng.seed = 5

	static func _part() -> Dictionary:
		return {"v": PackedVector3Array(), "c": PackedColorArray(), "0": PackedFloat32Array(), "1": PackedFloat32Array(), "2": PackedFloat32Array()}

	func is_open(p: Vector3) -> bool:
		return not open.is_valid() or open.call(p)

	func fits(p: Vector3, r: float) -> bool:
		for i in 8:
			if not is_open(p + Vector3(sin(i * PI / 4), 0, cos(i * PI / 4)) * r):
				return false
		return is_open(p)

	func vert(p: Vector3, col: Color) -> void :
		var q: Dictionary = parts[into]
		q["v"].append(p)
		q["c"].append(col)
		q["0"].append_array(a0)
		q["1"].append_array(a1)
		q["2"].append_array(a2)

	func grow_box(p: Vector3, r: = 0.5) -> void :
		low = low.min(p - Vector3(r, r, r))
		high = high.max(p + Vector3(r, r, r))


	func tri(a: Vector3, b: Vector3, d: Vector3, col: Color) -> void :
		var n: = (b - a).cross(d - a)
		if n.length_squared() < 1e-10:
			return
		var s: = n.normalized().dot(Vector3(0.349, 0.799, 0.479))
		var k: = 0.66 + 0.34 * absf(s) + (0.1 if s > 0.0 else -0.06) + rng.randf_range( - jitter, jitter)
		var c: = Color(clampf(col.r * k, 0, 1), clampf(col.g * k, 0, 1), clampf(col.b * k, 0, 1))
		vert(a, c)
		vert(b, c)
		vert(d, c)

	func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color) -> void :
		tri(a, b, d, col)
		tri(a, d, e, col)


	func stones(z: Dictionary, size: = 0.72) -> Array:
		if _stones.has(size):
			return _stones[size]
		var out: = []
		var c: Vector3 = z["c"]
		var n: = int(ceil(float(z["r"]) / size)) + 1
		var seeds: = {}
		for i in range( - n - 2, n + 3):
			for j in range( - n - 2, n + 3):
				seeds[Vector2i(i, j)] = Vector2(c.x + (i + (0.5 if j % 2 != 0 else 0.0) + (Geo.hs(i * 3.1 + c.x, j * 1.7) - 0.5) * 0.75) * size, c.z + (j + (Geo.hs(j * 2.3, i * 5.9 + c.z) - 0.5) * 0.75) * size)
		for i in range( - n, n + 1):
			for j in range( - n, n + 1):
				var p0: Vector2 = seeds[Vector2i(i, j)]
				if not near(z, p0, size):
					continue
				var poly: = PackedVector2Array([p0 + Vector2(-2, -2) * size, p0 + Vector2(2, -2) * size, p0 + Vector2(2, 2) * size, p0 + Vector2(-2, 2) * size])
				for a in range(-2, 3):
					for d in range(-2, 3):
						if (a == 0 and d == 0) or poly.size() < 3:
							continue
						var q: Vector2 = seeds[Vector2i(i + a, j + d)]
						var m: = (p0 + q) * 0.5
						var dir: = q - p0
						var cut: = PackedVector2Array()
						for e in poly.size():
							var s: = poly[e]
							var t: = poly[(e + 1) % poly.size()]
							var ds: = (s - m).dot(dir)
							var dt: = (t - m).dot(dir)
							if ds <= 0.0:
								cut.append(s)
							if (ds < 0.0 and dt > 0.0) or (ds > 0.0 and dt < 0.0):
								cut.append(s.lerp(t, ds / (ds - dt)))
						poly = cut
				if poly.size() < 3:
					continue
				var ce: = Vector2.ZERO
				for e in poly:
					ce += e
				ce /= poly.size()
				var c3: = Vector3(ce.x, c.y, ce.y)
				var pts: = []
				for e in poly.size():
					var s: = poly[e]
					var t: = poly[(e + 1) % poly.size()]
					if s.distance_to(t) < 0.04:
						continue
					pts.append(Vector3(s.x, c.y, s.y))
					var m: = (s + t) * 0.5
					var flip: = s.x + s.y * 0.37 < t.x + t.y * 0.37
					m += ((t - s) if flip else (s - t)).orthogonal().normalized() * (Geo.hs(snappedf(m.x, 0.01), snappedf(m.y, 0.01)) - 0.5) * 0.12 * size
					pts.append(Vector3(m.x, c.y, m.y))

				if not here(z, c3):
					var sum: = Vector3.ZERO
					var k: = 0
					for e in pts:
						for f in [1.0, 0.6]:
							if here(z, c3.lerp(e, f)):
								sum += c3.lerp(e, f)
								k += 1
					c3 = sum / maxi(k, 1)
					if k == 0 or not here(z, c3):
						continue
				var area: = 0.0
				for e in pts.size():
					if not here(z, pts[e]):
						var lo: = 0.0
						var hi: = 1.0
						for cut in 6:
							var mid: = (lo + hi) * 0.5
							if here(z, c3.lerp(pts[e], mid)):
								lo = mid
							else:
								hi = mid
						pts[e] = c3.lerp(pts[e], lo)
					if e > 0:
						area += absf((pts[e] - c3).cross(pts[e - 1] - c3).y) * 0.5
				if pts.size() > 2 and area > 0.02:
					out.append({"c": c3, "p": pts, "h": Geo.hs(c3.x, c3.z)})
					grow_box(c3, 1.0)
		_stones[size] = out
		return out

	func here(z: Dictionary, p: Vector3) -> bool:
		return Geo.inside(z, p) and is_open(p)

	func near(z: Dictionary, p: Vector2, size: float) -> bool:
		return z["k"] != "p" or Geo.off(z, Vector3(p.x, 0, p.y)).x < z["w"] + size


	func ground(z: Dictionary, wide: = 0.085, heave: = 0.1, fill: = 0.0, size: = 0.72, shift: = 0.0) -> void :
		opts = {"wide": wide, "heave": heave, "fill": fill}
		var lag: float = z.get("lag", 0.0)
		for s in stones(z, size):
			var pts: Array = s["p"]
			var n: = pts.size()
			var c: Vector3 = s["c"]
			var h: float = s["h"]
			var far: = Geo.reach(z, c)
			var own: = []
			for p in pts:
				own.append([c.x, c.z, shift + (Geo.reach(z, p) * 0.62 + Geo.hp(p) * 0.1) * (1.0 - shift), 0.35 + Geo.hs(p.z * 1.3, p.x)])
			a2 = [h, far, 0.0, lag * far]
			for i in n:
				var j: = (i + 1) % n
				for lay in 2:
					for q in [[i, 0], [j, 0], [j, 1], [i, 0], [j, 1], [i, 1]]:
						a0 = own[q[0]]
						a1 = [0.0, lay, q[1], 0.0]
						vert(pts[q[0]], Color.WHITE)
				if h >= 0.42 or heave <= 0.0:
					continue

				for q in [[i, 3.0, 0.0], [i, 3.0, 1.0], [j, 3.0, 1.0], [i, 0.0, 0.0], [i, 0.0, 1.0], [j, 0.0, 1.0], [i, 0.4, 1.0], [j, 0.4, 1.0], [j, 1.0, 1.0], [i, 0.4, 1.0], [j, 1.0, 1.0], [i, 1.0, 1.0]]:
					a0 = own[q[0]]
					a1 = [1.0, q[1], q[2], float(i % 5) * 0.2]
					into = 0 if q[1] == 3.0 else 2
					vert(pts[q[0]], Color.WHITE)
				into = 0
		leak(z, size, shift)


	func leak(z: Dictionary, size: float, shift: float) -> void :
		var lag: float = z.get("lag", 0.0)
		var sums: = {}
		for s in stones(z, size):
			var third: = int(minf(Geo.reach(z, s["c"]), 0.99) * 3.0) if z["k"] == "p" else 0
			var q: Array = sums.get(third, [Vector3.ZERO, 0])
			sums[third] = [q[0] + s["c"], q[1] + 1]
		for k in sums:
			lamps.append([sums[k][0] / float(sums[k][1]), k / 3.0 * lag, 4.5 if z["k"] == "p" else clampf(sqrt(sums[k][1]) * 0.75, 3.5, 6.0)])
		into = 1
		for p in corners(z, 0.95, -0.05, size):
			rng.seed = int(Geo.hp(p) * 99991) + 5
			var far: = Geo.reach(z, p)
			var from: = clampf(maxf(shift, 0.3) + 0.3 * far, 0.3, 0.85)
			a0 = [p.x, p.y + 0.03, p.z, 0.0]
			a2 = [0.0, 0.0, 0.0, lag * far]
			a1 = [rng.randf_range(1.0, 2.1), from, rng.randf(), 2.0]
			var w: = rng.randf_range(0.09, 0.18)
			var lean: = Vector3(rng.randf_range(-0.1, 0.1), 1.0, rng.randf_range(-0.1, 0.1))
			for i in 3:
				var a: = TAU * i / 3.0
				var b: = TAU * (i + 1) / 3.0
				vert(Vector3(sin(a), 0, cos(a)) * w, Color.WHITE)
				vert(Vector3(sin(b), 0, cos(b)) * w, Color.WHITE)
				vert(lean, Color.WHITE)
			a1 = [rng.randf_range(0.8, 1.5), from, rng.randf(), 3.0]
			_spark(0.06)
		into = 0

	func _spark(r: float) -> void :
		for i in 3:
			for y in [-1.0, 1.0]:
				vert(Vector3(sin(TAU * i / 3.0), 0, cos(TAU * i / 3.0)) * r, Color.WHITE)
				vert(Vector3(sin(TAU * (i + 1) / 3.0), 0, cos(TAU * (i + 1) / 3.0)) * r, Color.WHITE)
				vert(Vector3(0, y * r * 1.6, 0), Color.WHITE)


	func flash( when : float, high: float, long: float) -> void :
		into = 1
		a2 = [0.0, 0.0, 0.0, 0.0]
		a1 = [0.0, 0.0, 0.0, 4.0]
		for i in 14:
			var y: = 1.0 - 2.0 * (i + 0.5) / 14.0
			var d: = Vector3(sin(TAU * i * 0.38196600000000003) * sqrt(1.0 - y * y), y, cos(TAU * i * 0.38196600000000003) * sqrt(1.0 - y * y))
			var side: = d.cross(Vector3.UP).normalized() * 0.05
			var up: = d.cross(side).normalized() * 0.05
			for q in [side, up]:
				for v in [q, - q, d * long * (1.0 if i % 2 else 0.65)]:
					a0 = [0.0 if v.length() > 0.2 else 1.0, high, 0.0, when ]
					vert(v, Color.WHITE)
		into = 0


	func corners(z: Dictionary, gap: = 0.5, r: = 0.13, size: = 0.72, skip: = 0.0) -> Array:
		var out: = []
		var c: Vector3 = z["c"]
		for s in stones(z, size):
			for i in range(0, s["p"].size(), 2):
				var p: Vector3 = s["p"][i]
				if (skip > 0.0 and Vector2(p.x - c.x, p.z - c.z).length() < skip) or not fits(p, r + 0.05):
					continue
				var free: = true
				for o in out:
					if (o as Vector3).distance_squared_to(p) < gap * gap:
						free = false
						break
				if free:
					out.append(p)
		return out


	func jag(p: Vector3, tip: Vector3, r: float, col: Color, tc: Color, n: = 4, kink: = 0.16) -> void :
		var ax: = tip - p
		var l: = ax.length()
		var d: = ax / l
		var u: = d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var w: = d.cross(u)
		var rings: = []
		var tw: = rng.randf() * TAU
		for k in 3:
			var o: = (u * rng.randf_range(-1, 1) + w * rng.randf_range(-1, 1)) * l * kink * (0.0 if k == 0 else 0.55)
			var g: = []
			for i in n:
				var a: = tw + TAU * i / n + rng.randf_range(-0.3, 0.3)
				g.append(p + ax * ([0.0, 0.34, 0.68][k] + (0.0 if k == 0 else rng.randf_range(-0.06, 0.06))) + o + (u * cos(a) + w * sin(a)) * r * [1.0, 0.78, 0.42][k] * rng.randf_range(0.7, 1.25))
			rings.append(g)
		for k in 2:
			for i in n:
				quad(rings[k][i], rings[k][(i + 1) % n], rings[k + 1][(i + 1) % n], rings[k + 1][i], col.lerp(tc, 0.35 * k))
		for i in n:
			tri(rings[2][i], rings[2][(i + 1) % n], tip, tc)


	func spike(p: Vector3, th: String, h: float, r: float, lean: = Vector3.ZERO, tipat: = 0.6, show: = 0.24, snap: = false, lag: = 0.0) -> void :
		var k: = Geo.hp(p)
		var hh: = h * (0.65 + 0.7 * Geo.hs(p.z, p.x))
		var t: = clampf(tipat + 0.22 * (k - 0.5), 0.1, 0.92)
		var tip: Color = PAL[th][4]
		var ax: = Vector3(0, hh, 0) + lean * hh + Vector3(k - 0.5, 0, Geo.hs(p.x, p.z * 3) - 0.5) * hh * 0.3
		rng.seed = int(k * 99991) + 1
		a0 = [ax.x, ax.y, ax.z, t]
		a1 = [2.0, k, show, 0.0]
		a2 = [p.x, p.z, 1.0 if snap else 0.0, lag]
		jag(p, p + ax, r * (0.8 + 0.5 * k), PAL[th][3], tip, 5, 0.09)
		for i in 2:
			var a: = TAU * (k * 7 + i * 0.37)
			var o: = Vector3(sin(a), 0, cos(a))
			var a3: = ax * (0.38 + 0.2 * i) + o * hh * 0.12
			a0 = [a3.x, a3.y, a3.z, t]
			jag(p + o * r * 0.7, p + o * r * 0.7 + a3, r * 0.62, PAL[th][3], tip, 4, 0.08)
		grow_box(p + ax, 0.5)

	func spikes(at: Array, c: Vector3, th: String, z: Dictionary, h: float, r: float, lean: = 0.0) -> void :
		for p in at:
			var o: Vector3 = p - c
			o.y = 0.0
			var far: = Geo.reach(z, p)
			spike(p, th, h * (1.1 - 0.35 * far), r, o.normalized() * lean, 0.55 + 0.2 * far, 0.24, false, float(z.get("lag", 0.0)) * far)


	func ring(c: Vector3, r: float, n: int, th: String, h: float, rad: float, lean: = 0.0, tipat: = 0.3, show: = 0.6, snap: = false, square: = false) -> void :
		for i in n:
			var a: = TAU * (i + (Geo.hs(i, c.x) - 0.5) * 0.6) / n
			var o: = Vector3(sin(a), 0, cos(a))
			var q: = (r / maxf(absf(o.x), absf(o.z)) if square else r) * (0.92 + 0.16 * Geo.hs(c.z, i))
			for pull in [1.0, 0.85, 0.7, 0.58]:
				if fits(c + o * q * pull, rad):
					spike(c + o * q * pull, th, h, rad, o * lean, tipat, show, snap)
					break


	func flames(at: Array, z: Dictionary, h: float) -> void :
		for p in at:
			var k: = Geo.hp(p)
			for i in 3:
				var a: = TAU * (k * 3 + i / 3.0)
				var o: = Vector3(sin(a), 0, cos(a)) * 0.14
				rng.seed = int(k * 999) + i
				var far: = Geo.reach(z, p)
				a0 = [p.x, p.y + LAY, p.z, 0.5 + 0.35 * far + 0.1 * k]
				a1 = [3.0, k, i, h * (1.0 if i == 0 else 0.7)]
				a2 = [0.0, 0.0, 0.0, float(z.get("lag", 0.0)) * far]
				jag(o, o + Vector3(0, 1, 0), 0.085, PAL["smoke"][1], (PAL["smoke"][2] as Color).lerp(Color("f0b84a"), 0.5 * Geo.hs(i, k)), 3, 0.05)
			grow_box(p, h + 0.5)


	func chips(z: Dictionary, th: String, n: int, h: float, sz: = 0.09, size: = 0.72) -> void :
		var s: = stones(z, size)
		if s.is_empty():
			return
		for i in n:
			rng.seed = 900 + i
			var c: Vector3 = s[rng.randi() % s.size()]["c"]
			a0 = [c.x, c.y, c.z, h * rng.randf_range(0.5, 1.1)]
			a1 = [4.0, rng.randf_range(-1, 1), rng.randf_range(-1, 1), i]
			a2 = [0.0, 0.0, 0.0, float(z.get("lag", 0.0)) * Geo.reach(z, c)]
			slab(Vector3.ZERO, sz * rng.randf_range(0.6, 1.4), PAL[th][0], Color("6f7896") if i % 3 else PAL[th][4])
		grow_box(z["c"], h + 1.0)

	func slab(c: Vector3, r: float, under: Color, top: Color) -> void :
		var n: = rng.randi_range(4, 6)
		var up: = []
		var dn: = []
		for i in n:
			var a: = TAU * (i + rng.randf_range(-0.3, 0.3)) / n
			var p: = Vector3(sin(a), 0, cos(a)) * r * rng.randf_range(0.65, 1.1)
			up.append(c + p + Vector3(0, r * 0.16, 0))
			dn.append(c + p * 0.8 - Vector3(0, r * 0.2, 0))
		for i in n:
			var j: = (i + 1) % n
			tri(up[0], up[i], up[j], top)
			quad(up[i], up[j], dn[j], dn[i], under)
			tri(dn[0], dn[i], dn[j], under)


	func smoke(c: Vector3, inner: float, rad: float, from: float, to: float, n: int, h: float, sz: float, dark: Color, lit: Color, life: = 0.55, lag: = 0.0) -> void :
		into = 1
		for i in n:
			rng.seed = 50 + i + int(absf(c.x) * 10.0)
			var a: = rng.randf() * TAU
			var d: = lerpf(inner, maxf(rad, inner + 0.25), sqrt(rng.randf()))
			var p: = c + Vector3(sin(a) * d, 0.15, cos(a) * d)
			if not is_open(p):
				continue
			a0 = [p.x, p.y, p.z, lerpf(from, to, float(i) / n)]
			a1 = [h * rng.randf_range(0.7, 1.2), sz * rng.randf_range(0.75, 1.15), life, 0.0]
			a2 = [dark.r, dark.g, dark.b, lag]
			var g: = []
			for j in 5:
				var row: = []
				for q in 6:
					var b: = TAU * q / 6 + j * 0.4
					row.append(Vector3(sin(PI * j / 4.0) * sin(b), cos(PI * j / 4.0) * 0.86, sin(PI * j / 4.0) * cos(b)) * rng.randf_range(0.92, 1.08))
				g.append(row)
			for j in 4:
				for q in 6:
					var w: = (q + 1) % 6
					for v in [g[j][q], g[j][w], g[j + 1][w], g[j][q], g[j + 1][w], g[j + 1][q]]:
						vert(v, lit)
		into = 0
		grow_box(c, rad + h + 0.5)


	func fissure(a: Vector3, d: Vector3, t0: float, t1: float, w: = 0.1, wild: = 0.35) -> void :
		var l: = a.distance_to(d)
		if l < 0.6:
			return
		var n: = int(l / 0.32) + 2
		var dir: = (d - a).normalized()
		var s: = dir.cross(Vector3.UP).normalized()
		var sd: float = Geo.hs(a.x + d.x, d.z * 3 + a.z)
		var pts: = []
		for i in n + 1:
			var f: = float(i) / n
			pts.append(a.lerp(d, f) + s * ((Geo.hs(i * 1.7, sd * 90) - 0.5) * wild * 1.3 + sin(f * 7 + sd * 20) * wild * 0.35) * minf(1.0, sin(f * PI) * 2.5))
			grow_box(pts[i], 0.6)
		a2 = [0.0, 0.0, 0.0, 0.0]
		for lay in 2:
			for i in n:
				if not (is_open(pts[i]) and is_open(pts[i + 1])):
					continue
				for q in [[i, -1.0], [i, 1.0], [i + 1, 1.0], [i, -1.0], [i + 1, 1.0], [i + 1, -1.0]]:
					var o: Vector3 = s * float(q[1]) * w * (0.45 + 0.9 * Geo.hs(q[0], sd * 50))
					a0 = [o.x, 0.0, o.z, 0.0]
					a1 = [8.0, lay, lerpf(t0, t1, float(q[0]) / n), 0.0]
					vert(pts[q[0]], Color.WHITE)


	func gouges(z: Dictionary, th: String) -> void :
		var c: Vector3 = z["c"]
		var arc: float = z["arc"] * 0.92
		a2 = [0.0, 0.0, 0.0, 0.0]
		for k in 3:
			var r: float = z["r"] * (0.56 + 0.16 * k)
			for i in 12:
				var at: = []
				for q in 2:
					var a: float = z["yaw"] + arc * ((i + q) / 12.0 - 0.5)
					var o: = Vector3(sin(a), 0, cos(a))
					at.append([c + o * r, o * 0.13 * sin(PI * (i + q) / 12.0)])
				if not (is_open(at[0][0]) and is_open(at[1][0])):
					continue
				for lay in 2:
					for q in [[0, -1.0], [0, 1.0], [1, 1.0], [0, -1.0], [1, 1.0], [1, -1.0]]:
						var o: Vector3 = at[q[0]][1] * float(q[1]) * (0.4 if lay == 1 else 1.0)
						a0 = [o.x, 0.0, o.z, 0.0]
						a1 = [7.0, i / 12.0, lay, 0.0]
						vert(at[q[0]][0], PAL[th][4] if lay == 1 else PAL[th][0])


	func limb(pts: Array, shut: Array, r0: float, r1: float, col: Color, col2: Color, depth: float, kind: int, sharp: = true) -> void :
		var rings: = []
		var n: = pts.size()
		for i in n:
			var d: Vector3 = (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
			var u: = d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
			var w: = d.cross(u)
			var r: = 0.004 if sharp and i == n - 1 else lerpf(r0, r1, float(i) / (n - 1)) * rng.randf_range(0.9, 1.15)
			var g: = []
			for k in 5:
				g.append(pts[i] + (u * cos(TAU * k / 5) + w * sin(TAU * k / 5)) * r)
			rings.append(g)
			grow_box(pts[i], 0.6)
		a1 = [5.0, kind, 0.0, 0.0]
		a2 = [0.0, 0.0, 0.0, 0.0]
		for i in n - 1:
			for k in 5:
				var j: = (k + 1) % 5
				var cc: = col.lerp(col2, float(i) / maxi(n - 2, 1))
				var nn: = ((rings[i][j] - rings[i][k]) as Vector3).cross(rings[i + 1][k] - rings[i][k]).normalized()
				var s: = 0.7 + 0.3 * absf(nn.dot(Vector3(0.349, 0.799, 0.479))) + rng.randf_range(-0.05, 0.05)
				for q in [[i, k], [i, j], [i + 1, j], [i, k], [i + 1, j], [i + 1, k]]:
					var m: Vector3 = shut[q[0]]
					a0 = [m.x, m.y, m.z, depth]
					vert(rings[q[0]][q[1]], Color(cc.r * s, cc.g * s, cc.b * s))


	func hook(pts: Array, r: float, col: Color, tip: Color) -> void :
		var n: = pts.size()
		var rings: = []
		for i in n:
			var d: Vector3 = (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
			var u: = d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
			var w: = d.cross(u)
			var g: = []
			for k in 4:
				g.append(pts[i] + (u * cos(TAU * k / 4) + w * sin(TAU * k / 4)) * maxf(r * sin(PI * clampf((i + 0.35) / (n - 0.65), 0.0, 1.0)), 0.004))
			rings.append(g)
		for i in n - 1:
			for k in 4:
				quad(rings[i][k], rings[i][(k + 1) % 4], rings[i + 1][(k + 1) % 4], rings[i + 1][k], col.lerp(tip, float(i) / maxi(n - 2, 1)))




	func hang(a: float, h0: float, r0: float, h1: float, r1: float, turn: = 0.0, from: = 0.0, pierce: = 0.0, aim: = 1.1, late: = 0.0) -> void :
		a0 = [a, h0, r0, from]
		a1 = [10.0, turn, r1, h1]
		a2 = [ - pierce, aim, late, 0.0]



	func spell(kind: String, th: = "") -> void :
		var pal: Array = PAL[th if th != "" else {"choke": "rot", "drag": "smoke", "shell": "ice", "thorns": "zaros", "might": "zaros", "grip": "shadow"}.get(kind, kind)]
		rng.seed = 300
		match kind:
			"smoke":
				for i in 24:
					shard(i, 24, 1.25, 1.2, 1.6, 0.45)
					if i % 2 == 0:
						jag(Vector3(0, 0, 0.24), Vector3(0, 0, -0.32), 0.085, pal[0], pal[3], 4, 0.12)
					else:
						jag(Vector3(0, 0, 0.26), Vector3(0, 0, -0.36), 0.06, pal[4], pal[2], 4, 0.08)
			"shadow":
				for i in 16:
					shard(i, 16, 1.45, 1.4, 2.2, 0.6)
					var l: = 0.46 if i % 2 else 0.3
					var pts: = []
					for q in 7:
						var v: = q / 6.0
						pts.append(Vector3((0.16 if i % 4 < 2 else -0.16) * sin(PI * v), 0.0, lerpf(l, - l * 1.1, v)))
					hook(pts, 0.095 if i % 2 else 0.065, pal[3], pal[4])
			"blood":
				for i in 22:
					var big: = rng.randf_range(0.065, 0.1)
					shard(i, 22, 1.25, 1.15, 1.4, 0.4)
					hook([Vector3(0, 0, big * 2.0), Vector3(0, 0, big * 0.8), Vector3(0, 0, - big), Vector3(0, 0, - big * 4.4)], big, Color("5d0f0e"), Color("a3231b"))
			"ice":
				for i in 18:
					var l: = rng.randf_range(0.5, 0.72) if i % 2 else rng.randf_range(0.3, 0.42)
					shard(i, 18, 1.2, 1.75, 0.8, 0.45)
					jag(Vector3(0, 0, l * 0.5), Vector3(0, 0, - l * 0.6), 0.095 if i % 2 else 0.06, pal[3], pal[4], 5, 0.06)
			"zaros":
				for i in 20:
					if i % 5 == 0:
						shard(i, 20, 1.6, 1.45, 1.0, 0.6, 1.1, 0.1)
						jag(Vector3(0, 0, 0.45), Vector3(0, 0, -0.55), 0.12, pal[3], pal[4], 4, 0.03)
						for x in [-1.0, 1.0]:
							jag(Vector3(0, 0, 0.12), Vector3(x * 0.24, 0, 0.3), 0.055, pal[1], pal[4], 4, 0.05)
					else:
						shard(i, 20, 1.2, 1.3, -1.8, 0.45)
						jag(Vector3(0, 0, 0.22), Vector3(0, 0, -0.32), 0.065, pal[1] if i % 2 else pal[3], pal[2] if i % 3 else pal[4], 4, 0.08)
			"choke":
				for i in 20:
					shard(i, 20, 1.15, 1.7, 2.6, 0.12, 1.5, 0.4)
					jag(Vector3(0, 0, 0.24), Vector3(0, 0, -0.32), 0.07, pal[0] if i % 3 == 0 else pal[3], pal[2] if i % 2 else pal[4], 4, 0.1)
			"drag":
				for i in 14:
					if i % 2 == 0:
						shard(i, 14, 1.4, 1.5, 0.6, 0.03, 1.1, 0.45)
						hook([Vector3(0, 0.0, 0.6), Vector3(0, 0.2, 0.48), Vector3(0, 0.28, 0.24), Vector3(0, 0.18, 0.02), Vector3(0, 0.0, -0.14)], 0.095, pal[3], pal[2])
					else:
						shard(i, 14, 1.2, 1.2, 1.4, 0.35)
						jag(Vector3(0, 0, 0.22), Vector3(0, 0, -0.3), 0.065, pal[0], pal[4], 4, 0.1)
			"shell":
				_block(pal)
			"grip":
				for i in 8:
					hang(TAU * i / 8.0, 0.7 + 0.45 * (i % 3), 1.5, 0.8 + 0.4 * (i % 3), 1.1, 0.7, 0.03 * i, 0.05, 1.1, 0.4)
					hook([Vector3(0, -0.05, 0.36), Vector3(0, 0.16, 0.24), Vector3(0, 0.2, 0.02), Vector3(0, 0.05, -0.24)], 0.08, pal[3], pal[4])
			"thorns":
				for i in 16:
					hang(TAU * i / 16.0, 1.0 + 0.55 * (i % 2), 1.9, 1.0 + 0.55 * (i % 2), 1.6, 1.0, 0.02 * i)
					a2[3] = 1.0
					jag(Vector3(0, 0, -0.2), Vector3(0.1, 0.06, 0.34), 0.07, pal[3], pal[2] if i % 4 == 0 else pal[4], 4, 0.1)
			"might":
				for i in 22:
					var v: = i / 21.0
					hang(TAU * v * 2.5, 0.6 + v * 2.2, 1.7, 0.6 + v * 2.2, 1.25, 3.0, 0.35 * v, 0.1, 1.7)
					jag(Vector3(0, 0, 0.16), Vector3(0, 0, -0.24), 0.06, pal[1], pal[4], 4, 0.1)
		if kind in ["smoke", "shadow", "blood", "ice", "zaros", "choke", "drag"]:
			flash(0.58, 3.0, 1.1)
			flash(0.98, 1.5 if kind == "choke" else 1.1, 0.9)



	func shard(i: int, n: int, far: float, high: float, turn: float, pierce: float, aim: = 1.1, late: = 0.0) -> void :
		a0 = [TAU * i * 0.38196600000000003, 1.0 - 2.0 * (i + 0.5) / n, far * rng.randf_range(0.85, 1.15), high + rng.randf_range(-0.45, 0.45)]
		a1 = [11.0, turn, 0.07 * i / n, 0.2]
		a2 = [pierce, aim, late, 0.0]

	func _block(pal: Array) -> void :
		var rows: = [[0.04, 0.66], [0.55, 0.86], [1.5, 0.8], [2.1, 0.55], [2.3, 0.2]]
		var ring: = []
		for row in rows:
			var g: = []
			for k in 7:
				var a: = TAU * (k + rng.randf_range(-0.18, 0.18)) / 7.0
				g.append(Vector3(sin(a) * row[1], row[0] + rng.randf_range(-0.07, 0.07), cos(a) * row[1]) * rng.randf_range(0.95, 1.06))
			ring.append(g)
		into = 1
		a2 = [0.0, 0.0, 0.0, 0.0]
		for y in 4:
			for k in 7:
				var f: = [ring[y][k], ring[y][(k + 1) % 7], ring[y + 1][(k + 1) % 7], ring[y + 1][k]]
				var m: Vector3 = (f[0] + f[1] + f[2] + f[3]) / 4.0
				a0 = [m.x, m.y, m.z, 0.0]
				a1 = [0.0, rng.randf_range(0.42, 0.6), 1.0, 1.0]
				var c: Color = pal[3].lerp(pal[4], rng.randf_range(0.1, 0.75))
				quad(f[0], f[1], f[2], f[3], c)
		var lid: = Vector3(0, 2.36, 0)
		for k in 7:
			a0 = [0.0, 2.3, 0.0, 0.0]
			tri(ring[4][k], ring[4][(k + 1) % 7], lid, pal[4])
		into = 0
		for k in 7:
			for y in 3:
				var p: Vector3 = ring[y][k]
				var q: Vector3 = ring[y + 1][k]
				hang(0.0, 0.2, 0.0, 0.2, 0.0, 0.0, 0.1 * y, 0.0, 1.1, 0.14)
				jag(p - Vector3(0, 0.2, 0), q - Vector3(0, 0.2, 0), 0.035, pal[2], pal[4], 3, 0.03)
		for k in 6:
			var p: Vector3 = ring[1 + k % 2][k]
			hang(0.0, 0.2, 0.0, 0.2, 0.0, 0.0, 0.3, 0.0, 1.1, 0.14)
			jag(p * 0.95 - Vector3(0, 0.2, 0), p * 1.0 + Vector3(p.x, 0.45, p.z).normalized() * 0.36 - Vector3(0, 0.2, 0), 0.1, pal[3], pal[4], 5, 0.06)


	func stream(col: Color, col2: Color) -> void :
		a1 = [6.0, 0.0, 0.0, 0.0]
		a2 = [0.0, 0.0, 0.0, 0.0]
		for k in 3:
			for i in 11:
				for e in 5:
					var s: = 0.75 + 0.25 * absf(cos(TAU * e / 5 + 0.4))
					var cc: = col.lerp(col2, i / 10.0)
					for q in [[i, e], [i, e + 1], [i + 1, e + 1], [i, e], [i + 1, e + 1], [i + 1, e]]:
						a0 = [q[0] / 11.0, k, cos(TAU * q[1] / 5), sin(TAU * q[1] / 5)]
						vert(Vector3.ZERO, Color(cc.r * s, cc.g * s, cc.b * s))






static func meshes(b: Build) -> Array:
	var out: = []
	for i in 3:
		var q: Dictionary = b.parts[i]
		if q["v"].is_empty():
			continue
		var arrays: = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = q["v"]
		arrays[Mesh.ARRAY_COLOR] = q["c"]
		var flags: = 0
		for k in 3:
			arrays[Mesh.ARRAY_CUSTOM0 + k] = q[str(k)]
			flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + k * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
		var mesh: = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
		out.append([i, mesh])
	return out



static func kept(key: String) -> bool:
	return _kept.has(key)


static func keep(key: String, b: Build) -> void :
	if not _kept.has(key):
		_kept[key] = meshes(b)


static func instance(b: Build, th: String, floor_y: float, stone: Texture2D = null, key: = "") -> Node3D:
	if key != "":
		keep(key, b)
	if _solid == null:
		_solid = Shader.new()
		_solid.code = SOLID
		_soft = Shader.new()
		_soft.code = SOFT
		_lit = Shader.new()

		_lit.code = SOLID.replace("\r", "").replace("unshaded, ", "").replace("\tALBEDO = col;\n}\n", LIT_END)
	var root: = Node3D.new()
	var mats: = []
	for part in (_kept[key] if key != "" else meshes(b)):
		var i: int = part[0]
		var m: = ShaderMaterial.new()
		m.shader = [_solid, _soft, _lit][i]
		m.set_shader_parameter("floor_y", floor_y)
		if i == 2:
			m.set_shader_parameter("stone", stone)
			m.set_shader_parameter("gain", LIT_GAIN)
		for k in b.opts:
			m.set_shader_parameter(k, b.opts[k])
		var mi: = MeshInstance3D.new()
		mi.mesh = part[1]
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(b.low, b.high - b.low) if b.low.x < INF else AABB(Vector3(-100000.0, -1000.0, -100000.0), Vector3(200000.0, 2000.0, 200000.0))
		root.add_child(mi)
		mats.append(m)
	root.set_meta("mats", mats)
	root.set_meta("bodies", PackedVector4Array())
	paint(root, th)
	return root


static func put(node: Node3D, key: String, value: Variant) -> void :
	for m in node.get_meta("mats"):
		(m as ShaderMaterial).set_shader_parameter(key, value)


static func paint(node: Node3D, th: String) -> void :
	put(node, "deep", PAL[th][0])
	put(node, "seep", PAL[th][1])
	put(node, "hot", PAL[th][2])


static func drive(node: Node3D, u: float, amount: float, bodies: PackedVector4Array) -> void :
	put(node, "u", u)
	put(node, "amount", amount)
	if node.get_meta("bodies") != bodies:
		node.set_meta("bodies", bodies.duplicate())
		put(node, "bodies", bodies)


static func link(node: Node3D, a: Vector3, b: Vector3) -> void :
	put(node, "from_at", a)
	put(node, "to_at", b)
