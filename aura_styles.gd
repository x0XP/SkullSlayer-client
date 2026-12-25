extends Node3D










const SkinFx: = preload("res://weapon_skin_fx.gd")
const UNITS: = 0.0078125
const FAR: = 30.0



const GALAXY: = "2a1458"
const TINTS: = {
	"2a1458": ["Galaxy", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO], 
	"9a5aff": ["Purple", Vector3(0.1, 0.01, 0.22), Vector3(0.48, 0.16, 0.85), Vector3(0.9, 0.75, 1.0)], 
	"f0f0f0": ["White", Vector3(0.45, 0.5, 0.6), Vector3(0.82, 0.86, 0.95), Vector3(1.0, 1.0, 1.0)], 
	"26222e": ["Black", Vector3(0.0, 0.0, 0.0), Vector3(0.03, 0.025, 0.045), Vector3(0.3, 0.27, 0.38)], 
	"e8281e": ["Red", Vector3(0.22, 0.0, 0.0), Vector3(0.9, 0.08, 0.04), Vector3(1.0, 0.65, 0.45)], 
	"2f7fff": ["Blue", Vector3(0.0, 0.04, 0.22), Vector3(0.12, 0.42, 1.0), Vector3(0.8, 0.95, 1.0)], 
	"ffc81a": ["Yellow", Vector3(0.3, 0.16, 0.0), Vector3(1.0, 0.78, 0.08), Vector3(1.0, 1.0, 0.8)], 
	"2fd85a": ["Green", Vector3(0.0, 0.14, 0.04), Vector3(0.12, 0.88, 0.28), Vector3(0.85, 1.0, 0.85)], 
	"b8d4ff": ["Silver", Vector3(0.3, 0.42, 0.75), Vector3(0.7, 0.85, 1.0), Vector3(1.0, 1.0, 1.0)], 
	"ff8fbd": ["Pink", Vector3(0.3, 0.02, 0.12), Vector3(1.0, 0.36, 0.6), Vector3(1.0, 0.86, 0.93)], 
}
const OWN_TINTS: = ["b8d4ff"]



const STYLES: = {
	"halo": {"frag": "halo", "tint": "f0f0f0"}, 
	"orbit": {"frag": "orbit", "spin": 1.8, "tint": "2f7fff"}, 
	"sigil": {"frag": "sigil", "tint": "9a5aff"}, 
	"storm": {"frag": "storm", "tint": "2f7fff"}, 
	"spiral": {"frag": "spiral", "spin": 1.1, "tint": "2fd85a"}, 
	"shards": {"frag": "shards", "spin": 0.8, "tint": "9a5aff"}, 
	"motes": {"frag": "motes", "tint": "ffc81a"}, 
	"vortex": {"frag": "vortex", "tint": "2a1458"}, 
	"petals": {"frag": "petals", "tint": "e8281e"}, 
	"runes": {"frag": "runes", "tint": "2f7fff"}, 
	"wisps": {"frag": "wisps", "tint": "2fd85a"}, 
	"sundisc": {"frag": "sundisc", "tint": "ffc81a"}, 
	"ripple": {"frag": "ripple", "tint": "2f7fff"}, 
	"starcrown": {"frag": "starcrown", "tint": "ffc81a"}, 
	"rift": {"frag": "rift", "tint": "2a1458"}, 
	"magma": {"frag": "magma", "tint": "e8281e"}, 
	"skulls": {"frag": "skulls", "tint": "f0f0f0"}, 
	"spikes": {"frag": "spikes", "tint": "2f7fff"}, 
	"energy": {"frag": "energy", "tint": "b8d4ff", "with": "motes"}, 
	"tentacles": {"frag": "tentacles", "tint": "9a5aff"}, 
	"hearts": {"frag": "hearts", "tint": "ff8fbd"}, 
	"smoke": {"frag": "smoke", "tint": "26222e"}, 
	"tornado": {"frag": "tornado", "tint": "f0f0f0"}, 
	"thunder": {"frag": "thunder", "tint": "2f7fff"}, 
	"shackles": {"chain": true, "tint": "f0f0f0"}, 
	"ballchain": {"chain": true, "tint": "26222e"}, 
	"draped": {"chain": true, "tint": "f0f0f0"}, 
	"warlord": {"chain": true, "tint": "26222e"}, 
	"heavycuffs": {"chain": true, "tint": "f0f0f0"}, 
}



const HAND_L: = 27
const HAND_R: = 28
const SHIN_L: = 32
const SHIN_R: = 38
const KNEE_R: = 37
const HIPS: = 39
const TORSO: = 8

const NOISE: = "\r\nfloat h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }\r\nfloat noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);\r\n\treturn mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y); }\r\nfloat fbm(vec2 p) { return noise(p) * 0.6 + noise(p * 2.1 + 7.0) * 0.3 + noise(p * 4.3 + 3.0) * 0.1; }\r\n"






const HEAD: = """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
uniform vec3 d = vec3(0.1, 0.01, 0.22);
uniform vec3 m = vec3(0.48, 0.16, 0.85);
uniform vec3 l = vec3(0.9, 0.75, 1.0);
uniform bool galaxy = false;
""" + NOISE + "\r\nvec3 paint(float hot, vec2 fc) {\r\n\tif (galaxy) {\r\n\t\tvec2 sp = fc / 7.0; vec2 cell = floor(sp);\r\n\t\tfloat star = step(0.955, h21(cell)) * smoothstep(0.45, 0.1, length(fract(sp) - 0.5)) * (0.5 + 0.5 * sin(TIME * 3.0 + h21(cell + 4.0) * 40.0));\r\n\t\tfloat neb = fbm(fc / 90.0 + vec2(TIME * 0.12, TIME * 0.05));\r\n\t\tvec3 sky = mix(vec3(0.02, 0.0, 0.06), vec3(0.2, 0.03, 0.38), smoothstep(0.3, 0.9, neb));\r\n\t\tsky = mix(sky, vec3(0.03, 0.12, 0.38), smoothstep(0.45, 1.0, fbm(fc / 45.0 + 9.0)));\r\n\t\treturn sky * 1.7 + vec3(1.0, 0.95, 1.0) * star * 1.4 + vec3(0.75, 0.3, 1.0) * hot * 1.1;\r\n\t}\r\n\tvec3 c = mix(d, m, smoothstep(0.0, 0.5, hot));\r\n\treturn mix(c, l, smoothstep(0.5, 1.0, hot)) * 1.25;\r\n}\r\nvec3 bb(vec3 c, vec2 o, mat4 mm, mat4 iv) {\r\n\tvec3 r = normalize((inverse(mm) * vec4(iv[0].xyz, 0.0)).xyz);\r\n\tvec3 u = normalize((inverse(mm) * vec4(iv[1].xyz, 0.0)).xyz);\r\n\treturn c + r * o.x + u * o.y;\r\n}\r\n"



















const SPIN: = "\r\nuniform float spin = 1.0;\r\nvoid vertex() {\r\n\tfloat a = TIME * spin * (1.0 + COLOR.r * 0.35) + COLOR.r * 2.1;\r\n\tVERTEX.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xz;\r\n}\r\n"








const LINK: = "\r\nvoid fragment() {\r\n\tif (COLOR.r > 0.5) {\r\n\t\tfloat shade = 0.15 + 0.35 * abs(dot(NORMAL, VIEW));\r\n\t\tfloat rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);\r\n\t\tALBEDO = paint(shade + rim * 0.5, FRAGCOORD.xy);\r\n\t\tALPHA = 1.0;\r\n\t} else {\r\n\t\tvec2 q = UV * 2.0 - 1.0;\r\n\t\tfloat e = length(q * vec2(1.0, 1.7));\r\n\t\tfloat link = 1.0 - smoothstep(0.16, 0.26, abs(e - 0.64));\r\n\t\tif (link < 0.05) { discard; }\r\n\t\tfloat shine = smoothstep(0.85, 1.0, sin(COLOR.g * 60.0 - TIME * 3.0));\r\n\t\tfloat side = 0.5 + 0.5 * q.y;\r\n\t\tALBEDO = paint(0.22 + link * 0.3 + side * 0.15 + shine * 0.55, FRAGCOORD.xy);\r\n\t\tALPHA = link;\r\n\t}\r\n}\r\n"



















const FRAG: = {
	"halo": """void fragment() {
	float sweep = smoothstep(0.85, 1.0, sin(UV.x * 12.566 - TIME * 3.0));
	float rim = 1.0 - abs(UV.y - 0.5) * 2.0;
	ALBEDO = paint(0.45 + 0.35 * rim + sweep * 0.5, FRAGCOORD.xy);
	ALPHA = clamp(0.55 + rim * 0.35 + sweep * 0.3, 0.0, 1.0);
}""", 
	"orbit": """void fragment() {
	float across = 1.0 - abs(UV.y - 0.5) * 2.0;
	float head = smoothstep(0.85, 1.0, UV.x);
	ALBEDO = paint(pow(UV.x, 3.0) * across + head * 0.6, FRAGCOORD.xy);
	ALPHA = clamp(pow(UV.x, 1.6) * pow(across, 0.7) * 1.2 + head * across, 0.0, 1.0);
}""", 
	"sigil": """float line(float v, float w) { return 1.0 - smoothstep(w * 0.5, w, abs(v)); }
float tri(vec2 p, float a) {
	float k = -1e9;
	for (int i = 0; i < 3; i++) { float t = a + float(i) * 2.0944; k = max(k, dot(p, vec2(cos(t), sin(t)))); }
	return k - 0.36;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float rings = max(line(r - 0.93, 0.03), line(r - 0.74, 0.02));
	float ra = ang + TIME * 0.35;
	float cell = floor(ra / 6.2832 * 18.0);
	float glyph = step(0.35, h21(vec2(cell, 1.0))) * step(0.2, fract(ra / 6.2832 * 18.0)) * step(fract(ra / 6.2832 * 18.0), 0.8)
		* line(r - 0.835, 0.07 * (0.4 + h21(vec2(cell, 2.0))));
	float a2 = -TIME * 0.25;
	float star = max(line(tri(p, a2), 0.025), line(tri(p, a2 + 1.0472), 0.025)) * step(r, 0.74);
	float k = max(max(rings, glyph), star) * (0.75 + 0.25 * sin(TIME * 2.0)) * step(r, 1.0);
	if (k < 0.01) { discard; }
	ALBEDO = paint(0.55 + k * 0.45, FRAGCOORD.xy);
	ALPHA = k;
}""", 
	"storm": """void fragment() {
	float id = floor(UV.x * 9.0);
	float lx = fract(UV.x * 9.0);
	float per = 1.2 + h21(vec2(id, 1.0)) * 1.6;
	float t = TIME + h21(vec2(id, 2.0)) * 9.0;
	float cyc = floor(t / per);
	float s = t - cyc * per;
	float fire = step(0.25, h21(vec2(cyc, id)));
	float life = (s < 0.12 ? 1.0 : exp(-(s - 0.12) * 3.0));
	float off = (noise(vec2(UV.y * 7.0, id + cyc * 3.7)) - 0.5) * 0.55 + (noise(vec2(UV.y * 22.0, id + floor(TIME * 8.0))) - 0.5) * 0.12;
	float dist = abs(lx - 0.5 - off);
	float core = 1.0 - smoothstep(0.035, 0.08, dist);
	float halo = pow(1.0 - smoothstep(0.0, 0.3, dist), 2.0);
	float head = smoothstep(min(s / 0.12, 1.0) + 0.05, min(s / 0.12, 1.0), 1.0 - UV.y);
	float edges = smoothstep(0.0, 0.12, UV.y) * smoothstep(1.0, 0.8, UV.y);
	float k = (core + halo * 0.55) * fire * life * head * edges;
	if (k < 0.01) { discard; }
	ALBEDO = paint(0.4 + core * 0.6, FRAGCOORD.xy);
	ALPHA = clamp(k, 0.0, 1.0);
}""", 
	"spiral": """void fragment() {
	float across = 1.0 - abs(UV.y - 0.5) * 2.0;
	float pulse = smoothstep(0.65, 1.0, fract(UV.x * 3.0 - TIME * 0.7 + COLOR.r * 0.5));
	float ends = smoothstep(0.0, 0.1, UV.x) * smoothstep(1.0, 0.82, UV.x);
	ALBEDO = paint(0.3 + pulse * 0.7, FRAGCOORD.xy);
	ALPHA = clamp((0.3 + 0.7 * pulse) * pow(across, 0.6) * ends, 0.0, 1.0);
}""", 
	"shards": """void fragment() {
	float glint = smoothstep(0.93, 1.0, sin(TIME * 1.7 + COLOR.r * 9.0 + COLOR.g * 4.0));
	ALBEDO = paint(0.25 + COLOR.g * 0.55 + glint * 0.5, FRAGCOORD.xy);
	ALPHA = 0.82 + glint * 0.18;
}""", 
	"motes": """void fragment() {
	vec2 g = vec2(UV.x * 16.0, UV.y * 7.0);
	float col = floor(g.x);
	g.y -= TIME * (0.5 + h21(vec2(col, 3.0)) * 0.6);
	vec2 cell = floor(g);
	vec2 at = vec2(0.25 + 0.5 * h21(cell), 0.25 + 0.5 * h21(cell + 7.0));
	float dot = smoothstep(0.22, 0.0, length(fract(g) - at)) * step(0.55, h21(cell + 13.0));
	float k = dot * (0.6 + 0.4 * sin(TIME * 5.0 + h21(cell + 2.0) * 30.0)) * smoothstep(0.0, 0.08, UV.y) * smoothstep(1.0, 0.55, UV.y);
	if (k < 0.01) { discard; }
	ALBEDO = paint(0.5 + k * 0.5, FRAGCOORD.xy);
	ALPHA = clamp(k * 1.4, 0.0, 1.0);
}""", 
	"vortex": """void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float arms = 0.5 + 0.5 * sin(ang * 3.0 + r * 10.0 - TIME * 2.6);
	float k = smoothstep(0.35, 1.0, arms) * smoothstep(1.0, 0.55, r) * smoothstep(0.12, 0.3, r);
	float rim = (1.0 - smoothstep(0.0, 0.05, abs(r - 0.2))) * (0.7 + 0.3 * sin(TIME * 4.0));
	float hole = smoothstep(0.2, 0.1, r);
	float a = clamp(k * 0.85 + rim + hole * 0.9, 0.0, 1.0);
	if (a < 0.01) { discard; }
	ALBEDO = hole > 0.5 ? vec3(0.0) : paint(0.3 + k * 0.5 + rim, FRAGCOORD.xy);
	ALPHA = a;
}""", 
	"petals": """void vertex() {
	float id = COLOR.r * 255.0;
	float hid = fract(sin(id * 12.9898) * 43758.5453);
	float y = fract(COLOR.g - TIME * (0.1 + 0.06 * hid)) * 2.3;
	float a = COLOR.b * 6.2832 + TIME * (0.4 + 0.3 * hid);
	float r = 0.42 + 0.18 * sin(TIME * 0.8 + id);
	float f = TIME * (2.0 + hid * 2.0) + id;
	vec3 lp = vec3(VERTEX.x * cos(f), VERTEX.y + VERTEX.x * sin(f) * 0.4, VERTEX.x * sin(f));
	float grow = smoothstep(0.0, 0.25, y) * smoothstep(2.3, 1.8, y);
	VERTEX = vec3(cos(a) * r, y, sin(a) * r) + lp * grow;
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float shape = 1.0 - smoothstep(0.75, 1.0, length(q * vec2(1.0, 0.6)));
	if (shape < 0.05) { discard; }
	ALBEDO = paint(0.35 + (1.0 - UV.y) * 0.45, FRAGCOORD.xy);
	ALPHA = shape;
}""", 
	"hearts": """void vertex() {
	float id = COLOR.r * 255.0;
	float hid = fract(sin(id * 12.9898) * 43758.5453);
	float y = fract(COLOR.g - TIME * (0.16 + 0.05 * hid));
	float a = COLOR.b * 6.2832 + TIME * 0.25;
	float r = 0.34 + 0.16 * hid;
	vec3 c = vec3(cos(a) * r + sin(TIME * 2.2 + id) * 0.04, 0.35 + y * 1.6, sin(a) * r);
	float s = smoothstep(0.0, 0.12, y) * smoothstep(1.0, 0.8, y) * (0.9 + 0.12 * sin(TIME * 6.0 + id * 1.7));
	VERTEX = bb(c, VERTEX.xy * s, MODEL_MATRIX, INV_VIEW_MATRIX);
}
float cell(ivec2 p) {
	if (p.x < 0 || p.y < 0 || p.x > 4 || p.y > 4) { return 0.0; }
	int row = p.y == 0 ? 10 : (p.y < 3 ? 31 : (p.y == 3 ? 14 : 4));
	return float((row >> (4 - p.x)) & 1);
}
void fragment() {
	ivec2 p = ivec2(floor(UV * 7.0)) - ivec2(1);
	float in_heart = cell(p);
	float edge = max(max(cell(p + ivec2(1, 0)), cell(p - ivec2(1, 0))), max(cell(p + ivec2(0, 1)), cell(p - ivec2(0, 1))));
	if (in_heart < 0.5 && edge < 0.5) { discard; }
	float hot = p == ivec2(1, 1) ? 1.0 : (p.y >= 3 ? 0.4 : 0.6);
	ALBEDO = in_heart > 0.5 ? paint(hot, FRAGCOORD.xy) : d * 0.5;
}""", 
	"runes": """void vertex() {
	float id = COLOR.r * 255.0;
	float a = TIME * 0.9 + id * 1.2566;
	vec3 c = vec3(cos(a) * 0.62, 1.05 + 0.08 * sin(TIME * 1.7 + id * 1.3) + (mod(id, 2.0) - 0.5) * 0.25, sin(a) * 0.62);
	VERTEX = bb(c, VERTEX.xy, MODEL_MATRIX, INV_VIEW_MATRIX);
}
float seg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	if (r > 0.95) { discard; }
	float id = floor(COLOR.r * 255.0 + 0.5);
	float g = 1e9;
	for (int i = 0; i < 3; i++) {
		vec2 a = vec2(h21(vec2(id, float(i))), h21(vec2(id, float(i) + 9.0))) - 0.5;
		vec2 b = vec2(h21(vec2(id, float(i) + 3.0)), h21(vec2(id, float(i) + 5.0))) - 0.5;
		g = min(g, seg(q, a, b));
	}
	float glyph = 1.0 - smoothstep(0.06, 0.11, g);
	float edge = smoothstep(0.78, 0.95, r);
	float pulse = 0.7 + 0.3 * sin(TIME * 3.0 + id);
	ALBEDO = mix(paint(0.08 + edge * 0.25, FRAGCOORD.xy) * 0.55, paint(0.85 + 0.15 * pulse, FRAGCOORD.xy), glyph);
	ALPHA = 1.0;
}""", 
	"wisps": """void vertex() {
	float id = COLOR.r * 255.0;
	float hid = fract(sin(id * 12.9898) * 43758.5453);
	float y = fract(COLOR.g + TIME * (0.12 + 0.05 * hid)) * 2.2;
	float a = COLOR.b * 6.2832 + TIME * 0.5 + sin(TIME * 1.3 + id) * 0.4;
	float r = 0.5 + 0.1 * sin(TIME * 2.0 + id);
	float grow = smoothstep(0.0, 0.3, y) * smoothstep(2.2, 1.7, y);
	VERTEX = bb(vec3(cos(a) * r, y, sin(a) * r), VERTEX.xy * grow, MODEL_MATRIX, INV_VIEW_MATRIX);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	q.y = -q.y;
	float head = length(q - vec2(0.0, 0.25)) - 0.5;
	float w = 0.5 * smoothstep(-1.0, 0.25, q.y);
	float tail = abs(q.x - sin(q.y * 6.0 + TIME * 7.0) * 0.12 * (0.25 - q.y)) - w;
	float body = min(head, q.y < 0.25 ? tail : 1.0);
	if (body > 0.0) { discard; }
	float eyes = step(length(vec2(abs(q.x) - 0.18, q.y - 0.3)), 0.09);
	float a = smoothstep(0.0, -0.15, body) * smoothstep(-1.0, -0.6, q.y);
	ALBEDO = eyes > 0.5 ? vec3(0.0) : paint(0.45 + smoothstep(-0.25, 0.0, body) * 0.5, FRAGCOORD.xy);
	ALPHA = clamp(a * 0.85 + eyes, 0.0, 1.0);
}""", 
	"sundisc": """void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float rays = pow(0.5 + 0.5 * sin(ang * 16.0 + TIME * 0.6), 6.0) * smoothstep(1.0, 0.45, r) * smoothstep(0.35, 0.5, r);
	float rays2 = pow(0.5 + 0.5 * sin(ang * 7.0 - TIME * 0.9), 10.0) * smoothstep(1.0, 0.5, r) * smoothstep(0.35, 0.5, r) * 0.7;
	float ring = 1.0 - smoothstep(0.0, 0.035, abs(r - 0.42));
	float k = max(max(rays, rays2), ring) + smoothstep(0.7, 0.35, r) * 0.35;
	if (k < 0.01) { discard; }
	ALBEDO = paint(0.45 + ring * 0.5 + rays * 0.3, FRAGCOORD.xy);
	ALPHA = clamp(k, 0.0, 1.0);
}""", 
	"ripple": """void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float k = 0.0;
	for (int i = 0; i < 3; i++) {
		float rr = fract(TIME * 0.45 + float(i) / 3.0);
		float w = 0.02 + rr * 0.05;
		k = max(k, (1.0 - smoothstep(w * 0.4, w, abs(r - rr))) * (1.0 - rr));
	}
	k += smoothstep(0.25, 0.0, r) * (0.5 + 0.3 * sin(TIME * 4.0));
	if (k < 0.01) { discard; }
	ALBEDO = paint(0.5 + k * 0.5, FRAGCOORD.xy);
	ALPHA = clamp(k, 0.0, 1.0);
}""", 
	"starcrown": """void vertex() {
	float id = COLOR.r * 255.0;
	float a = TIME * 1.4 + id * 0.8976;
	vec3 c = vec3(cos(a) * 0.24, 1.57 + 0.03 * sin(TIME * 3.0 + id * 2.0), sin(a) * 0.24);
	float s = 0.8 + 0.2 * sin(TIME * 5.0 + id);
	float t = TIME * 2.0 + id;
	vec2 o = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * VERTEX.xy * s;
	VERTEX = bb(c, o, MODEL_MATRIX, INV_VIEW_MATRIX);
}
void fragment() {
	vec2 q = abs(UV * 2.0 - 1.0);
	float star = max(1.0 - smoothstep(0.0, 0.12, q.x * 3.0 + q.y * 0.35 - 0.35), 1.0 - smoothstep(0.0, 0.12, q.y * 3.0 + q.x * 0.35 - 0.35));
	float k = max(star, smoothstep(0.6, 0.0, length(q)) * 0.4);
	if (k < 0.02) { discard; }
	ALBEDO = paint(0.55 + star * 0.45, FRAGCOORD.xy);
	ALPHA = k;
}""", 
	"rift": """void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, UV.y);
	float wob = (noise(vec2(p.y * 6.0, 3.0)) - 0.5) * 0.35 + (noise(vec2(p.y * 18.0, TIME * 2.0)) - 0.5) * 0.06;
	float w = 0.28 * sin(3.1416 * p.y) * (0.85 + 0.15 * sin(TIME * 2.0 + p.y * 5.0));
	float dd = abs(p.x - wob) - w;
	float inside = step(dd, 0.0);
	float edge = 1.0 - smoothstep(0.0, 0.06, abs(dd));
	float outer = smoothstep(0.25, 0.0, dd) * (1.0 - inside) * 0.4;
	float swirl = fbm(vec2(p.x * 3.0 + TIME * 0.3, p.y * 4.0 - TIME * 0.5));
	float k = max(max(edge, outer), inside);
	if (k < 0.02) { discard; }
	vec3 c = inside > 0.5 ? paint(0.05 + swirl * 0.35, FRAGCOORD.xy) * 0.6 : paint(0.6 + edge * 0.4, FRAGCOORD.xy);
	ALBEDO = mix(c, paint(1.0, FRAGCOORD.xy), edge * 0.6);
	ALPHA = clamp(k, 0.0, 1.0);
}""", 
	"magma": """vec2 cellp(vec2 i) { return vec2(h21(i), h21(i + 17.0)); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec2 g = p * 4.0;
	vec2 i = floor(g); vec2 f = fract(g);
	float f1 = 9.0; float f2 = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 o = vec2(float(x), float(y));
		vec2 c = o + 0.5 + 0.4 * sin(TIME * 0.4 + 6.2832 * cellp(i + o));
		float dd = length(c - f);
		if (dd < f1) { f2 = f1; f1 = dd; } else if (dd < f2) { f2 = dd; }
	}
	float crack = 1.0 - smoothstep(0.03, 0.12, f2 - f1);
	float heat = 0.6 + 0.4 * sin(TIME * 2.0 + r * 6.0);
	float k = (crack * heat + smoothstep(0.35, 0.0, r) * 0.3) * smoothstep(1.0, 0.55, r);
	if (k < 0.02) { discard; }
	ALBEDO = paint(0.35 + crack * heat * 0.65, FRAGCOORD.xy);
	ALPHA = clamp(k * 1.2, 0.0, 1.0);
}""", 
	"skulls": """void vertex() {
	float id = COLOR.r * 255.0;
	float a = TIME * 0.8 + id * 1.5708;
	vec3 c = vec3(cos(a) * 0.6, 1.2 + 0.1 * sin(TIME * 1.6 + id * 1.9), sin(a) * 0.6);
	VERTEX = bb(c, VERTEX.xy, MODEL_MATRIX, INV_VIEW_MATRIX);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	q.y = -q.y;
	float cran = length(q - vec2(0.0, 0.18)) - 0.62;
	vec2 jq = abs(q - vec2(0.0, -0.45)) - vec2(0.34, 0.3);
	float jaw = length(max(jq, 0.0)) + min(max(jq.x, jq.y), 0.0) - 0.06;
	float body = min(cran, jaw);
	float eyes = length(vec2(abs(q.x) - 0.24, q.y - 0.05)) - 0.17;
	float nose = length((q - vec2(0.0, -0.22)) * vec2(1.6, 1.0)) - 0.08;
	float teeth = step(abs(q.y + 0.58), 0.1) * step(0.5, fract(q.x * 5.0 + 0.5)) * step(abs(q.x), 0.3);
	if (body > 0.0) { discard; }
	float hole = step(min(eyes, nose), 0.0) + teeth;
	float glow = smoothstep(0.0, -0.18, eyes) * (0.6 + 0.4 * sin(TIME * 4.0 + COLOR.r * 255.0));
	ALBEDO = hole > 0.5 ? paint(0.95, FRAGCOORD.xy) * glow : paint(0.25 + smoothstep(-0.15, 0.0, body) * 0.4, FRAGCOORD.xy);
	ALPHA = hole > 0.5 ? glow : 1.0;
}""", 
	"spikes": """void vertex() {
	VERTEX.y *= 0.55 + 0.45 * (0.5 + 0.5 * sin(TIME * 2.2 + COLOR.r * 255.0 * 0.9));
}
void fragment() {
	float glint = smoothstep(0.92, 1.0, sin(TIME * 2.0 + COLOR.r * 40.0 + COLOR.g * 5.0));
	ALBEDO = paint(0.2 + COLOR.g * 0.55 + glint * 0.5 + UV.y * 0.2, FRAGCOORD.xy);
	ALPHA = 0.9;
}""", 
	"energy": """void vertex() {
	VERTEX.xz *= 1.0 + 0.04 * sin(TIME * 18.0 + UV.y * 9.0 + UV.x * 25.0) + 0.03 * sin(TIME * 7.0 + UV.x * 18.85);
}
void fragment() {
	float y = UV.y;
	float n = fbm(vec2(UV.x * 10.0, y * 2.2 - TIME * 3.0));
	if (y > 0.45 && n < (y - 0.45) * 1.5) { discard; }
	float streak = smoothstep(0.5, 0.85, noise(vec2(UV.x * 28.0, y * 1.6 - TIME * 2.6)));
	float lick = smoothstep(0.08, 0.0, abs(n - (y - 0.45) * 1.5 - 0.04)) * step(0.45, y);
	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6);
	float flick = 0.85 + 0.15 * sin(TIME * 23.0 + UV.x * 40.0);
	float k = (fres * (0.45 + 0.55 * streak) + streak * 0.12 + lick * 0.9) * smoothstep(0.0, 0.07, y) * flick;
	if (k < 0.03) { discard; }
	ALBEDO = paint(0.5 + fres * 0.4 + streak * 0.3 + lick * 0.5, FRAGCOORD.xy);
	ALPHA = clamp(k, 0.0, 1.0);
}""", 
	"tentacles": """void vertex() {
	float id = COLOR.r * 255.0;
	vec2 dir = vec2(COLOR.g, COLOR.b) * 2.0 - 1.0;
	vec2 side = vec2(-dir.y, dir.x);
	float along = UV.y;
	float w = along * along;
	VERTEX.xz += dir * w * (0.12 * sin(TIME * 1.3 - along * 3.0 + id * 2.9)) + side * w * (0.22 * sin(TIME * 2.2 - along * 5.0 + id * 1.7));
	VERTEX.y += w * 0.08 * sin(TIME * 1.7 + id);
}
void fragment() {
	float round = 0.5 + 0.5 * cos(UV.x * 6.2832);
	float under = smoothstep(0.55, 1.0, round);
	vec2 sc = vec2(UV.x * 5.0, UV.y * 16.0);
	float suck = under * smoothstep(0.32, 0.2, length(fract(sc) - 0.5)) * step(UV.y, 0.92);
	float ring = under * smoothstep(0.38, 0.32, length(fract(sc) - 0.5)) - suck;
	ALBEDO = paint(0.18 + (1.0 - round) * 0.35 + UV.y * 0.2 + suck * 0.55 + ring * 0.25, FRAGCOORD.xy);
	ALPHA = 1.0;
}""", 
	"smoke": """void vertex() {
	float id = COLOR.r * 255.0;
	float hid = fract(sin(id * 12.9898) * 43758.5453);
	float life = fract(COLOR.g + TIME * (0.16 + 0.06 * hid));
	float a = COLOR.b * 6.2832 + TIME * 0.35 + life * 2.0;
	float r = 0.32 + 0.12 * hid + life * 0.12;
	VERTEX = bb(vec3(cos(a) * r, 0.05 + life * 2.0, sin(a) * r), VERTEX.xy * mix(0.5, 1.3, life), MODEL_MATRIX, INV_VIEW_MATRIX);
	COLOR.a = smoothstep(0.0, 0.2, life) * smoothstep(1.0, 0.55, life);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float n = fbm(UV * 3.0 + vec2(COLOR.r * 50.0, TIME * 0.4));
	float puff = smoothstep(1.0, 0.2, length(q) + (n - 0.5) * 0.9);
	float k = puff * COLOR.a * 0.75;
	if (k < 0.02) { discard; }
	ALBEDO = paint(0.15 + puff * 0.45 * n, FRAGCOORD.xy);
	ALPHA = k;
}""", 
	"tornado": """void vertex() {
	float id = COLOR.r * 255.0;
	float spin = TIME * (3.2 - UV.y * 1.2) * (1.0 + id * 0.12) + id * 1.3;
	VERTEX.xz = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * VERTEX.xz;
	VERTEX.xz += vec2(sin(TIME * 1.3 + UV.y * 2.0), cos(TIME * 1.1 + UV.y * 2.5)) * 0.05 * UV.y;
}
void fragment() {
	float edge = 1.0 - abs(COLOR.g - 0.5) * 2.0;
	float streak = noise(vec2(UV.x * 6.0 - TIME * 3.0, COLOR.r * 20.0));
	float ends = smoothstep(0.0, 0.15, UV.x) * smoothstep(1.0, 0.7, UV.x);
	float k = pow(edge, 1.5) * ends * (0.35 + 0.65 * streak);
	if (k < 0.02) { discard; }
	ALBEDO = paint(0.3 + streak * 0.6, FRAGCOORD.xy);
	ALPHA = clamp(k * 0.9, 0.0, 1.0);
}""", 
	"thunder": """void vertex() {
	vec3 r = normalize((inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[0].xyz, 0.0)).xyz);
	vec3 u = normalize((inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[1].xyz, 0.0)).xyz);
	if (COLOR.b > 0.5) {
		float id = COLOR.r * 255.0;
		vec3 c = vec3(cos(id * 1.7) * 0.2, 2.25 + sin(id * 2.3) * 0.05 + sin(TIME + id) * 0.02, sin(id * 1.7) * 0.14);
		VERTEX = c + r * VERTEX.x * (1.0 + 0.06 * sin(TIME * 1.5 + id)) + u * VERTEX.y;
	} else {
		vec3 rh = normalize(vec3(r.x, 0.0, r.z));
		VERTEX = vec3(0.0, VERTEX.y, 0.0) + rh * VERTEX.x;
	}
}
void fragment() {
	float period = 1.3;
	float cyc = floor(TIME / period);
	float s = TIME - cyc * period;
	float flash = (s < 0.12 ? 1.0 : exp(-(s - 0.12) * 4.5)) * (0.75 + 0.25 * step(0.5, h21(vec2(floor(s * 25.0), cyc))));
	if (COLOR.b > 0.5) {
		vec2 q = UV * 2.0 - 1.0;
		float puff = smoothstep(1.0, 0.4, length(q) + (fbm(UV * 4.0 + TIME * 0.2) - 0.5) * 0.5);
		if (puff < 0.02) { discard; }
		ALBEDO = mix(paint(0.05 + (1.0 - UV.y) * 0.2, FRAGCOORD.xy) * 0.55, paint(0.95, FRAGCOORD.xy), flash * (0.4 + 0.6 * UV.y));
		ALPHA = puff * 0.97;
	} else {
		float x = UV.x * 2.0 - 1.0;
		float off = (noise(vec2(UV.y * 9.0, cyc * 7.3)) - 0.5) * 0.7 + (noise(vec2(UV.y * 30.0, cyc * 3.1)) - 0.5) * 0.18 + (h21(vec2(cyc, 9.0)) - 0.5) * 0.5;
		float dd = abs(x - off);
		float core = 1.0 - smoothstep(0.03, 0.07, dd);
		float halo = pow(1.0 - smoothstep(0.0, 0.45, dd), 3.0);
		float k = (core + halo * 0.6) * flash;
		if (k < 0.02) { discard; }
		ALBEDO = paint(0.55 + core * 0.45, FRAGCOORD.xy);
		ALPHA = clamp(k, 0.0, 1.0);
	}
}""", 

	"links": """void vertex() {
	VERTEX.x += sin(TIME * 1.7 + VERTEX.y * 2.0) * 0.035 * COLOR.b;
	VERTEX.z += cos(TIME * 1.3 + VERTEX.y * 1.5) * 0.03 * COLOR.b;
}
""" + LINK, 


	"span": """uniform vec3 pa = vec3(0.0);
uniform vec3 pb = vec3(0.0, 1.0, 0.0);
uniform float sag = 0.1;
uniform vec3 bow = vec3(0.0);
vec3 at(float u) {
	vec3 c = mix(pa, pb, u) + vec3(0.0, -sag * sin(3.1416 * u), 0.0) + bow * sin(3.1416 * u);
	c.x += sin(TIME * 1.7 + u * 3.0) * 0.02 * sin(3.1416 * u);
	c.y = max(c.y, 0.03);
	return c;
}
void vertex() {
	float u = COLOR.g;
	vec3 c = at(u);
	vec3 t = at(min(u + 0.02, 1.0)) - at(max(u - 0.02, 0.0));
	t = length(t) > 0.0001 ? normalize(t) : vec3(1.0, 0.0, 0.0);
	vec3 side = cross(t, vec3(0.0, 1.0, 0.0));
	side = length(side) > 0.01 ? normalize(side) : vec3(1.0, 0.0, 0.0);
	vec3 up = UV2.x > 0.5 ? normalize(cross(side, t)) : side;
	VERTEX = c + t * VERTEX.x + up * VERTEX.y;
}
""" + LINK, 
}

static var _shaders: = {}

var character: Node3D
var _pieces: Array = []
var _spans: Array = []

var _ends: = {}



static func make(asset: String, owner_character: Node3D) -> Node3D:
	var p: = asset.split(":")
	if p.size() < 2 or not asset.begins_with("aura:"):
		return null
	var node: Node3D = load("res://aura_styles.gd").new()
	node.name = "Aura"
	node.character = owner_character
	if p[1] == "gfx" and p.size() > 2:
		if not node.call("_cache_gfx", int(p[2]), p.size() > 3 and p[3] == "solid"):
			node.free()
			return null
		return node
	if not STYLES.has(p[1]):
		node.free()
		return null
	node.call("_style", p[1], p[2] if p.size() > 2 else "")
	return node



static func tintable(asset: String) -> bool:
	return asset.begins_with("aura:") and STYLES.has(asset.get_slice(":", 1))



static func own_tint(asset: String) -> String:
	return str((STYLES.get(asset.get_slice(":", 1), {}) as Dictionary).get("tint", "")) if tintable(asset) else ""


static var _cards: = {}


static func card(asset: String) -> Texture2D:
	if not asset.begins_with("aura:"):
		return null
	var key: = asset.get_slice(":", 1)
	if key == "gfx":
		key = "gfx_" + asset.get_slice(":", 2)
	elif not STYLES.has(key):
		return null
	if not _cards.has(key):
		var img: Image = preload("res://asset_bundle.gd").image("res://assets/ui/auras/%s.png" % key)
		_cards[key] = ImageTexture.create_from_image(img) if img != null else null
	return _cards[key]



static func tint_name(hex: String) -> String:
	return str(TINTS[hex][0]) if TINTS.has(hex) else ""


func _style(style: String, hex: String) -> void :
	var spec: Dictionary = STYLES[style]
	if hex == "" or not hex.is_valid_html_color():
		hex = str(spec["tint"])
	if bool(spec.get("chain", false)):
		_build_chain(style, hex)
		return
	add_child(_mesh(style, str(spec["frag"]), float(spec.get("spin", 0.0)), hex))
	if spec.has("with"):
		add_child(_mesh(str(spec["with"]), str(spec["with"]), 0.0, hex))



func _mesh(shape: String, frag: String, spin: float, hex: String) -> MeshInstance3D:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	call("_" + shape, st)
	var mi: = MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = material(frag, spin, hex)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 1.0
	return mi



static func material(frag: String, spin: float, hex: String) -> ShaderMaterial:
	var key: = frag + ("+spin" if spin > 0.0 else "")
	if not _shaders.has(key):
		var sh: = Shader.new()
		sh.code = HEAD + (SPIN if spin > 0.0 else "") + FRAG[frag]
		_shaders[key] = sh
	var mat: = ShaderMaterial.new()
	mat.shader = _shaders[key]
	var t: Array = _tint(hex)
	mat.set_shader_parameter("d", t[0])
	mat.set_shader_parameter("m", t[1])
	mat.set_shader_parameter("l", t[2])
	mat.set_shader_parameter("galaxy", hex == GALAXY)
	if spin > 0.0:
		mat.set_shader_parameter("spin", spin)
	return mat



static func _tint(hex: String) -> Array:
	if TINTS.has(hex):
		return [TINTS[hex][1], TINTS[hex][2], TINTS[hex][3]]
	var c: = Color.html("#" + hex) if hex.is_valid_html_color() else Color.WHITE
	var v: = Vector3(c.r, c.g, c.b)
	return [v * 0.18, v, v.lerp(Vector3.ONE, 0.7)]



func _cache_gfx(id: int, solid: bool) -> bool:
	if not solid:
		var g: Node3D = preload("res://fx.gd").gfx_node(self, id)
		if g == null:
			return false
		_cull_offscreen(g)
		return true
	var path: = preload("res://asset_path.gd").of("res://assets/gfx/%d.json" % id)
	var f: = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var data = JSON.parse_string(preload("res://asset_bundle.gd").inflated(f.get_buffer(f.get_length())).get_string_from_utf8())
	if typeof(data) != TYPE_DICTIONARY or not data.has("alpha"):
		return false
	var keep: = {}
	for k in ["pos", "label", "colors", "bone4", "w4", "alpha"]:
		keep[k] = []
	var per: = {"pos": 9, "label": 3, "colors": 3, "bone4": 12, "w4": 12, "alpha": 1}
	var alpha: Array = data["alpha"]
	for i in alpha.size():
		if float(alpha[i]) < 1.0:
			continue
		for k in per:
			if data.has(k):
				(keep[k] as Array).append_array((data[k] as Array).slice(i * per[k], (i + 1) * per[k]))
	var out: Dictionary = (data as Dictionary).duplicate()
	for k in keep:
		if data.has(k):
			out[k] = keep[k]
	out["faces"] = (keep["alpha"] as Array).size()
	var body: = preload("res://character.gd")
	var c: Node3D = body.new()
	add_child(c)
	if not c.load_from_data("aura_solid:%d" % id, out, body._load_lib(str(data["lib"]))):
		c.queue_free()
		return false
	c.call("play", "loop")
	_cull_offscreen(c)
	return true




func _cull_offscreen(c: Node3D) -> void :
	c.set("cull_unseen", true)
	c.set("cull_radius", 3.0)







func _build_chain(style: String, hex: String) -> void :
	var parts: = {}
	var spans: Array = []
	call("_" + style, parts, spans)
	for label in parts:
		var mi: = MeshInstance3D.new()
		mi.mesh = (parts[label] as SurfaceTool).commit()
		mi.material_override = material("links", 0.0, hex)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 0.5
		add_child(mi)
		if int(label) >= 0:
			_pieces.append([mi, int(label)])
	for s in spans:
		var hang: float = s[5] if s.size() > 5 else 0.0
		var a: Vector3 = _anchor_rest(s[0])
		var b: Vector3 = a + Vector3(0, - hang, 0) if hang > 0.0 else _anchor_rest(s[1])
		var size: float = s[4]
		var st: = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var count: = maxi(4, int((a.distance_to(b) + float(s[2]) * 1.6) / (0.085 * size)))
		var tt: = 0.062 * size
		var uu: = 0.042 * size
		for n in count:
			var col: = Color(0, (float(n) + 0.5) / count, 0)
			var turn: = Vector2(float(n % 2), 0)
			for q in [[ - tt, - uu, 0, 0], [tt, - uu, 1, 0], [tt, uu, 1, 1], [ - tt, - uu, 0, 0], [tt, uu, 1, 1], [ - tt, uu, 0, 1]]:
				st.set_color(col)
				st.set_uv(Vector2(q[2], q[3]))
				st.set_uv2(turn)
				st.set_normal(Vector3.BACK)
				st.add_vertex(Vector3(q[0], q[1], 0))
		var mi: = MeshInstance3D.new()
		mi.mesh = st.commit()
		var mat: = material("span", 0.0, hex)
		mat.set_shader_parameter("sag", float(s[2]))
		mat.set_shader_parameter("bow", s[3])
		mat.set_shader_parameter("pa", a)
		mat.set_shader_parameter("pb", b)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 3.0
		add_child(mi)
		var weight: MeshInstance3D = null
		if s.size() > 6 and s[6] != null:
			weight = MeshInstance3D.new()
			weight.mesh = (s[6] as SurfaceTool).commit()
			weight.material_override = material("links", 0.0, hex)
			weight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			weight.position = b
			add_child(weight)
		_spans.append([mat, s[0], s[1], hang, weight])


static func _anchor_rest(a: Array) -> Vector3:
	if a[0] is Array:
		return (_anchor_rest(a[0]) + _anchor_rest(a[1])) * 0.5
	return a[1]



func _label_pose(label: int) -> Transform3D:
	var l: = SkinFx.label_transform(character, label)
	var f: = Transform3D(Basis.from_scale(Vector3(UNITS, - UNITS, - UNITS)), Vector3.ZERO)
	return f * l * f.affine_inverse()


func _anchor_now(a: Array, poses: Dictionary) -> Vector3:
	if a[0] is Array:
		return (_anchor_now(a[0], poses) + _anchor_now(a[1], poses)) * 0.5
	var label: = int(a[0])
	if label < 0:
		return a[1]
	if not poses.has(label):
		poses[label] = _label_pose(label)
	return (poses[label] as Transform3D) * (a[1] as Vector3)


func _process(_delta: float) -> void :
	if (_pieces.is_empty() and _spans.is_empty()) or character == null or not is_instance_valid(character) or not is_visible_in_tree():
		return
	var poses: = {}
	for p in _pieces:
		if not poses.has(p[1]):
			poses[p[1]] = _label_pose(p[1])
		(p[0] as Node3D).transform = poses[p[1]]
	for i in _spans.size():
		var s: Array = _spans[i]
		var a: = _anchor_now(s[1], poses)
		var b: = _hang(i, a, float(s[3]), _delta) if float(s[3]) > 0.0 else _anchor_now(s[2], poses)
		(s[0] as ShaderMaterial).set_shader_parameter("pa", a)
		(s[0] as ShaderMaterial).set_shader_parameter("pb", b)
		if s[4] != null:
			(s[4] as Node3D).position = b




func _hang(i: int, a: Vector3, length: float, delta: float) -> Vector3:
	var g: = global_transform
	var wa: = g * a
	var rest: = wa + Vector3(0, - length, 0)
	if not _ends.has(i):
		_ends[i] = [rest, Vector3.ZERO]
	var e: Array = _ends[i]
	var dt: = clampf(delta, 0.0, 0.05)
	var vel: Vector3 = e[1] + (rest - (e[0] as Vector3)) * 40.0 * dt
	vel *= exp(-4.0 * dt)
	var pos: Vector3 = e[0] + vel * dt
	if pos.distance_to(wa) > length:
		pos = wa + (pos - wa).normalized() * length
	pos.y = maxf(pos.y, g.origin.y + 0.05)
	e[0] = pos
	e[1] = vel
	return g.affine_inverse() * pos


static func _part(parts: Dictionary, label: int) -> SurfaceTool:
	if not parts.has(label):
		var st: = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		parts[label] = st
	return parts[label]




func _shackles(parts: Dictionary, spans: Array) -> void :
	for sx in [-1.0, 1.0]:
		_chain_along(_part(parts, HAND_L if sx < 0 else HAND_R), _ring(Vector3(sx * 0.26, 0.74, 0.0), 0.055), true, 0.8)
		_chain_along(_part(parts, SHIN_L if sx < 0 else SHIN_R), _ring(Vector3(sx * 0.09, 0.07, 0.0), 0.06), true, 0.8)
	var hands: = [[HAND_L, Vector3(-0.24, 0.74, 0.04)], [HAND_R, Vector3(0.24, 0.74, 0.04)]]
	var feet: = [[SHIN_L, Vector3(-0.07, 0.08, 0.05)], [SHIN_R, Vector3(0.07, 0.08, 0.05)]]
	spans.append([hands[0], hands[1], 0.22, Vector3(0, 0, 0.12), 1.0])
	spans.append([feet[0], feet[1], 0.04, Vector3(0, 0, 0.05), 1.0])
	spans.append([[hands[0], [HAND_R, Vector3(0.24, 0.52, 0.16)]], [feet[0], [SHIN_R, Vector3(0.07, 0.04, 0.1)]], 0.0, Vector3(0, 0, 0.04), 1.0])



func _ballchain(parts: Dictionary, spans: Array) -> void :
	_chain_along(_part(parts, SHIN_R), _ring(Vector3(0.08, 0.08, 0.0), 0.06), true, 0.8)
	_ball(_part(parts, -1), Vector3(0.36, 0.11, -0.5), 0.11)
	spans.append([[SHIN_R, Vector3(0.11, 0.06, -0.04)], [-1, Vector3(0.33, 0.07, -0.42)], 0.08, Vector3.ZERO, 1.1])



func _draped(parts: Dictionary, _spans: Array) -> void :
	_chain_along(_part(parts, TORSO), _curve([Vector3(-0.14, 0.52, 0.17), Vector3(-0.15, 0.85, 0.165), Vector3(-0.13, 1.17, 0.14), Vector3(-0.11, 1.3, 0.04), 
		Vector3(-0.06, 1.31, -0.1), Vector3(0.0, 1.31, -0.15), Vector3(0.06, 1.31, -0.1), Vector3(0.11, 1.3, 0.04), Vector3(0.13, 1.17, 0.14), 
		Vector3(0.15, 0.9, 0.165), Vector3(0.12, 0.62, 0.17)], 8), false, 1.1, 1.1)



func _warlord(parts: Dictionary, spans: Array) -> void :
	_chain_along(_part(parts, TORSO), _torso_loop(1.0, -0.9, 62), true, 0.95)
	_chain_along(_part(parts, TORSO), _curve([Vector3(-0.12, 1.24, 0.08), Vector3(-0.2, 1.05, 0.15), Vector3(-0.22, 0.78, 0.15)], 6), false, 0.9, 1.24)
	_chain_along(_part(parts, HIPS), _torso_loop(0.76, 0.15, 61), true, 0.95)
	_chain_along(_part(parts, KNEE_R), _coil(Vector3(0.09, 0.5, 0.0), Vector3(0.09, 0.2, 0.0), 0.08, 2.5, 63), false, 0.85)
	for sx in [-1.0, 1.0]:
		var hand: = _part(parts, HAND_L if sx < 0 else HAND_R)
		_chain_along(hand, _coil(Vector3(sx * 0.255, 0.9, 0.0), Vector3(sx * 0.265, 0.72, 0.01), 0.058, 2.5, int(sx * 4 + 70)), false, 0.8)
		var w: = SurfaceTool.new()
		w.begin(Mesh.PRIMITIVE_TRIANGLES)
		_spike(w, Vector3.ZERO, Vector3(0, -0.11, 0), 0.04)
		_spike(w, Vector3.ZERO, Vector3(sx * 0.06, -0.04, 0.05), 0.025)
		spans.append([[HAND_L if sx < 0 else HAND_R, Vector3(sx * 0.28, 0.7, 0.03)], null, 0.0, Vector3.ZERO, 1.0, 0.52, w])



func _heavycuffs(parts: Dictionary, spans: Array) -> void :
	for sx in [-1.0, 1.0]:
		_chain_along(_part(parts, HAND_L if sx < 0 else HAND_R), _coil(Vector3(sx * 0.255, 0.86, 0.0), Vector3(sx * 0.265, 0.7, 0.01), 0.058, 3.0, int(sx * 5 + 9)), false, 0.8)
		_chain_along(_part(parts, SHIN_L if sx < 0 else SHIN_R), _coil(Vector3(sx * 0.09, 0.2, 0.0), Vector3(sx * 0.09, 0.05, 0.0), 0.075, 2.2, int(sx * 3 + 20)), false, 0.8)
		spans.append([[HAND_L if sx < 0 else HAND_R, Vector3(sx * 0.28, 0.69, 0.04)], null, 0.0, Vector3.ZERO, 1.05, 0.66])




static func _chain_along(st: SurfaceTool, pts: Array, closed: bool, size: = 1.0, sway: = -9.0) -> void :
	var path: = pts.duplicate()
	if closed:
		path.append(pts[0])
	var total: = 0.0
	for i in path.size() - 1:
		total += (path[i + 1] - path[i]).length()
	var step: = 0.085 * size
	var count: = int(total / step)
	for n in count:
		var d: = n * step
		var acc: = 0.0
		for i in path.size() - 1:
			var seg: float = (path[i + 1] - path[i]).length()
			if acc + seg >= d or i == path.size() - 2:
				var c: Vector3 = path[i].lerp(path[i + 1], clampf((d - acc) / maxf(seg, 0.0001), 0.0, 1.0))
				var t: Vector3 = (path[i + 1] - path[i]).normalized()
				var out: = Vector3(c.x, 0, c.z)
				if out.length() < 0.01:
					out = Vector3(0, 0, 1)
				var side: = t.cross(out).normalized()
				if side.length() < 0.01:
					side = t.cross(Vector3.UP).normalized()
				var up: = side if n % 2 == 0 else t.cross(side).normalized()
				var col: = Color(0, float(n) / count, clampf((sway - c.y) / 0.9, 0.0, 1.0) if sway > -9.0 else 0.0)
				_quad(st, c - t * 0.062 * size - up * 0.042 * size, c + t * 0.062 * size - up * 0.042 * size, c + t * 0.062 * size + up * 0.042 * size, 
					c - t * 0.062 * size + up * 0.042 * size, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), col)
				break
			acc += seg


static func _ring(c: Vector3, r: float) -> Array:
	var out: = []
	for i in 12:
		var a: = float(i) / 12 * TAU
		out.append(c + Vector3(cos(a) * r, 0, sin(a) * r))
	return out



static func _curve(ctrl: Array, per: = 8) -> Array:
	var out: = []
	var n: = ctrl.size()
	for i in n - 1:
		var p0: Vector3 = ctrl[maxi(i - 1, 0)]
		var p1: Vector3 = ctrl[i]
		var p2: Vector3 = ctrl[i + 1]
		var p3: Vector3 = ctrl[mini(i + 2, n - 1)]
		for k in per:
			var t: = float(k) / per
			out.append(0.5 * ((2.0 * p1) + ( - p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + ( - p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t))
	out.append(ctrl[n - 1])
	return out


static func _rnd(i: int, k: int) -> float:
	return fposmod(sin(i * 12.9898 + k * 78.233) * 43758.5453, 1.0) * 2.0 - 1.0



static func _torso_loop(y: float, tilt: float, seed: int, rx: = 0.2, rz: = 0.135) -> Array:
	var out: = []
	for i in 28:
		var a: = float(i) / 28 * TAU
		var x: = cos(a) * (rx + 0.012 * _rnd(seed, i))
		out.append(Vector3(x, y + x * tilt + 0.012 * _rnd(seed + 3, i), sin(a) * (rz + 0.01 * _rnd(seed + 7, i))))
	return out



static func _coil(a: Vector3, b: Vector3, r: float, turns: float, seed: int) -> Array:
	var axis: = (b - a).normalized()
	var s1: = axis.cross(Vector3(0, 0, 1)).normalized()
	if s1.length() < 0.1:
		s1 = axis.cross(Vector3(1, 0, 0)).normalized()
	var s2: = axis.cross(s1)
	var out: = []
	var n: = int(turns * 14)
	for i in n + 1:
		var u: = float(i) / n
		var ang: = u * TAU * turns
		var along: = u + 0.04 * sin(ang * 0.5 + seed) + 0.02 * _rnd(seed, i)
		out.append(a.lerp(b, clampf(along, 0.0, 1.0)) + (s1 * cos(ang) + s2 * sin(ang)) * (r + 0.008 * _rnd(seed + 1, i)))
	return out


static func _solid_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void :
	var n: = (b - a).cross(c - a).normalized()
	for v in [a, b, c]:
		st.set_color(Color(1, 0, 0))
		st.set_normal(n)
		st.set_uv(Vector2.ZERO)
		st.add_vertex(v)


static func _spike(st: SurfaceTool, base: Vector3, tip: Vector3, r: float) -> void :
	var ax: = (tip - base).normalized()
	var s1: = ax.cross(Vector3(0, 0, 1)).normalized()
	if s1.length() < 0.1:
		s1 = ax.cross(Vector3(1, 0, 0)).normalized()
	var s2: = ax.cross(s1)
	for i in 4:
		var a1: = float(i) / 4 * TAU
		var a2: = float(i + 1) / 4 * TAU
		_solid_tri(st, base + (s1 * cos(a1) + s2 * sin(a1)) * r, base + (s1 * cos(a2) + s2 * sin(a2)) * r, tip)


static func _ball(st: SurfaceTool, c: Vector3, r: float) -> void :
	for i in 8:
		for j in 6:
			var p: = []
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var u: float = float(q[0]) / 8 * TAU
				var v: float = float(q[1]) / 6 * PI
				p.append(c + Vector3(sin(v) * cos(u), - cos(v), sin(v) * sin(u)) * r)
			_solid_tri(st, p[0], p[1], p[2])
			_solid_tri(st, p[0], p[2], p[3])




static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, e: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ue: Vector2, col: = Color.BLACK) -> void :
	var nrm: = (b - a).cross(c - a).normalized()
	for p in [[a, ua], [b, ub], [c, uc], [a, ua], [c, uc], [e, ue]]:
		st.set_color(col)
		st.set_normal(nrm)
		st.set_uv(p[1])
		st.add_vertex(p[0])



static func _bbs(st: SurfaceTool, n: int, w: float, h: float) -> void :
	for k in n:
		var col: = Color(k / 255.0, fmod(k * 0.37, 1.0), float(k) / n)
		_quad(st, Vector3( - w, - h, 0), Vector3(w, - h, 0), Vector3(w, h, 0), Vector3( - w, h, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), col)


static func _ground(st: SurfaceTool, s: float, y: float) -> void :
	_quad(st, Vector3( - s, y, - s), Vector3(s, y, - s), Vector3(s, y, s), Vector3( - s, y, s), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))


static func _cylinder(st: SurfaceTool, r: float, y0: float, y1: float, n: int) -> void :
	for i in n:
		var a0: = float(i) / n * TAU
		var a1: = float(i + 1) / n * TAU
		_quad(st, Vector3(cos(a0) * r, y0, sin(a0) * r), Vector3(cos(a1) * r, y0, sin(a1) * r), Vector3(cos(a1) * r, y1, sin(a1) * r), Vector3(cos(a0) * r, y1, sin(a0) * r), 
			Vector2(float(i) / n, 0), Vector2(float(i + 1) / n, 0), Vector2(float(i + 1) / n, 1), Vector2(float(i) / n, 1))



const HEAD_TOP: = 1.5

func _halo(st: SurfaceTool) -> void :
	for i in 24:
		for j in 4:
			var pts: = []
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var u: float = float(q[0]) / 24 * TAU
				var v: float = float(q[1]) / 4 * TAU
				var r: = 0.2 + 0.022 * cos(v)
				pts.append([Vector3(cos(u) * r, HEAD_TOP + 0.08 + 0.022 * sin(v) + sin(u) * 0.03, sin(u) * r), Vector2(float(q[0]) / 24, float(q[1]) / 4)])
			_quad(st, pts[0][0], pts[1][0], pts[2][0], pts[3][0], pts[0][1], pts[1][1], pts[2][1], pts[3][1])



func _orbit(st: SurfaceTool) -> void :
	for w in 3:
		var y: = 0.55 + w * 0.45
		var tilt: float = [0.25, -0.2, 0.12][w]
		for i in 16:
			var pts: = []
			for q in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 1]]:
				var u: float = float(q[0]) / 16
				var ang: = u * 1.9
				var h: float = y + sin(ang) * 0.55 * tilt + (float(q[1]) - 0.5) * (0.05 + 0.13 * u)
				pts.append([Vector3(cos(ang) * 0.55, h, sin(ang) * 0.55), Vector2(u, q[1])])
			_quad(st, pts[0][0], pts[1][0], pts[2][0], pts[3][0], pts[0][1], pts[1][1], pts[2][1], pts[3][1], Color(w, 0, 0))


func _sigil(st: SurfaceTool) -> void :
	_ground(st, 0.78, 0.02)


func _storm(st: SurfaceTool) -> void :
	_cylinder(st, 0.5, 0.0, 2.05, 18)



func _spiral(st: SurfaceTool) -> void :
	for k in 2:
		for i in 48:
			var pts: = []
			for q in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 1]]:
				var u: float = float(q[0]) / 48
				var ang: = u * TAU * 2.2 + k * PI
				pts.append([Vector3(cos(ang) * 0.5, 0.05 + u * 1.9 + (float(q[1]) - 0.5) * 0.09, sin(ang) * 0.5), Vector2(u, q[1])])
			_quad(st, pts[0][0], pts[1][0], pts[2][0], pts[3][0], pts[0][1], pts[1][1], pts[2][1], pts[3][1], Color(k, 0, 0))



func _shards(st: SurfaceTool) -> void :
	for k in 6:
		var ang: = k * TAU / 6.0
		var c: = Vector3(cos(ang) * 0.62, 0.85 + (k % 3) * 0.32, sin(ang) * 0.62)
		var up: = Vector3(0.05 * sin(k), 0.16 + 0.04 * (k % 2), 0.05 * cos(k))
		var side: = [Vector3(0.05, 0, 0), Vector3(0, 0, 0.05), Vector3(-0.05, 0, 0), Vector3(0, 0, -0.05)]
		for i in 4:
			var a: Vector3 = c + side[i]
			var b: Vector3 = c + side[(i + 1) % 4]
			for top in [true, false]:
				var tip: Vector3 = c + up if top else c - up * 0.6
				var shade: = 0.3 + 0.7 * float((i + (1 if top else 0)) % 4) / 3.0
				var n: = (a - tip).cross(b - tip).normalized()
				for p in [tip, a, b]:
					st.set_color(Color(k, shade, 0))
					st.set_normal(n)
					st.set_uv(Vector2.ZERO)
					st.add_vertex(p)


func _motes(st: SurfaceTool) -> void :
	_cylinder(st, 0.48, 0.0, 2.0, 16)


func _vortex(st: SurfaceTool) -> void :
	_ground(st, 0.85, 0.025)


func _petals(st: SurfaceTool) -> void :
	for k in 14:
		var col: = Color(k / 255.0, fmod(k * 0.37, 1.0), k / 14.0)
		_quad(st, Vector3(-0.045, -0.07, 0), Vector3(0.045, -0.07, 0), Vector3(0.045, 0.07, 0), Vector3(-0.045, 0.07, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), col)



func _hearts(st: SurfaceTool) -> void :
	_bbs(st, 12, 0.07, 0.07)


func _runes(st: SurfaceTool) -> void :
	_bbs(st, 5, 0.1, 0.1)


func _wisps(st: SurfaceTool) -> void :
	_bbs(st, 6, 0.17, 0.23)



func _sundisc(st: SurfaceTool) -> void :
	_quad(st, Vector3(-0.75, 0.55, -0.3), Vector3(0.75, 0.55, -0.3), Vector3(0.75, 2.05, -0.3), Vector3(-0.75, 2.05, -0.3), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0))


func _ripple(st: SurfaceTool) -> void :
	_ground(st, 1.1, 0.02)


func _starcrown(st: SurfaceTool) -> void :
	_bbs(st, 7, 0.085, 0.085)



func _rift(st: SurfaceTool) -> void :
	for k in 3:
		var a: = k * TAU / 3.0 + PI * 0.5
		var c: = Vector3(cos(a), 0, sin(a)) * 0.5
		var side: = Vector3( - sin(a), 0, cos(a)) * 0.32
		_quad(st, c - side + Vector3(0, 0.05, 0), c + side + Vector3(0, 0.05, 0), c + side + Vector3(0, 1.95, 0), c - side + Vector3(0, 1.95, 0), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))


func _magma(st: SurfaceTool) -> void :
	_ground(st, 0.85, 0.022)


func _skulls(st: SurfaceTool) -> void :
	_bbs(st, 4, 0.13, 0.13)



func _spikes(st: SurfaceTool) -> void :
	for k in 10:
		var a: = k * TAU / 10.0
		var c: = Vector3(cos(a), 0, sin(a)) * (0.5 + 0.08 * (k % 3))
		var tip: = c + Vector3(cos(a) * 0.12, 0.35 + 0.25 * fmod(k * 0.618, 1.0), sin(a) * 0.12)
		var b: = [c + Vector3(0.07, 0, 0), c + Vector3(0, 0, 0.07), c + Vector3(-0.07, 0, 0), c + Vector3(0, 0, -0.07)]
		for i in 4:
			var shade: = 0.3 + 0.7 * float(i) / 3.0
			var n: Vector3 = (b[i] - tip).cross(b[(i + 1) % 4] - tip).normalized()
			for q in [[tip, Vector2(0.5, 1)], [b[i], Vector2(0, 0)], [b[(i + 1) % 4], Vector2(1, 0)]]:
				st.set_color(Color(k / 255.0, shade, 0))
				st.set_normal(n)
				st.set_uv(q[1])
				st.add_vertex(q[0])



func _energy(st: SurfaceTool) -> void :
	var prof: = []
	for j in 15:
		var y: = float(j) / 14 * 2.85
		var r: = 0.4 + 0.2 * sin(PI * y / 2.4) if y < 2.1 else (0.4 + 0.2 * sin(PI * 2.1 / 2.4)) * pow(1.0 - (y - 2.1) / 0.75, 0.8)
		prof.append([y, maxf(r, 0.01)])
	for i in 18:
		for j in 14:
			var pts: = []
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a: float = float(q[0]) / 18 * TAU
				var pr: Array = prof[q[1]]
				pts.append([Vector3(cos(a) * pr[1], pr[0], sin(a) * pr[1]), Vector2(float(q[0]) / 18, float(q[1]) / 14)])
			_quad(st, pts[0][0], pts[1][0], pts[2][0], pts[3][0], pts[0][1], pts[1][1], pts[2][1], pts[3][1])



func _tentacles(st: SurfaceTool) -> void :
	for t in 5:
		var a: = t * TAU / 5 + 0.3
		var out: = Vector3(cos(a), 0, sin(a))
		var side: = Vector3( - sin(a), 0, cos(a))
		var col: = Color(t / 255.0, out.x * 0.5 + 0.5, out.z * 0.5 + 0.5)
		var rings: = []
		for i in 10:
			var u: = float(i) / 9
			var c: = out * (0.42 + 0.25 * sin(u * 2.2)) + Vector3(0, u * 1.45, 0) - out * 0.18 * pow(u, 3.0)
			var tan: = (out * 0.25 * 2.2 * cos(u * 2.2) + Vector3(0, 1.45, 0) - out * 0.54 * u * u).normalized()
			var n2: = tan.cross(side).normalized()
			var rad: = 0.085 * (1.0 - u) + 0.01
			var ring: = []
			for j in 6:
				var v: = float(j) / 5 * TAU
				ring.append(c + (side * cos(v) + n2 * sin(v)) * rad)
			rings.append(ring)
		for i in 9:
			for j in 5:
				_quad(st, rings[i][j], rings[i][j + 1], rings[i + 1][j + 1], rings[i + 1][j], 
					Vector2(float(j) / 5, float(i) / 9), Vector2(float(j + 1) / 5, float(i) / 9), Vector2(float(j + 1) / 5, float(i + 1) / 9), Vector2(float(j) / 5, float(i + 1) / 9), col)


func _smoke(st: SurfaceTool) -> void :
	for k in 16:
		var col: = Color(k / 255.0, fmod(k * 0.618, 1.0), float(k) / 16.0)
		_quad(st, Vector3(-0.22, -0.22, 0), Vector3(0.22, -0.22, 0), Vector3(0.22, 0.22, 0), Vector3(-0.22, 0.22, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), col)



func _tornado(st: SurfaceTool) -> void :
	for b in 7:
		var start: = b * TAU / 7.0
		var y0: = 0.05 + (b % 4) * 0.2
		for i in 22:
			var pts: = []
			for q in [[i, 0.0], [i + 1, 0.0], [i + 1, 1.0], [i, 1.0]]:
				var u: float = float(q[0]) / 22
				var ang: float = start + u * 3.6
				var y: float = y0 + u * (1.9 - (b % 4) * 0.2) + (float(q[1]) - 0.5) * (0.06 + u * 0.1)
				var r: float = 0.28 + (y / 2.2) * 0.5
				pts.append([Vector3(cos(ang) * r, y, sin(ang) * r), Vector2(u, 0), Color(b / 255.0, q[1], 0)])
			for idx in [0, 1, 2, 0, 2, 3]:
				st.set_color(pts[idx][2])
				st.set_normal(Vector3.UP)
				st.set_uv(pts[idx][1])
				st.add_vertex(pts[idx][0])



func _thunder(st: SurfaceTool) -> void :
	for k in 6:
		_quad(st, Vector3(-0.24, -0.168, 0), Vector3(0.24, -0.168, 0), Vector3(0.24, 0.168, 0), Vector3(-0.24, 0.168, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Color(k / 255.0, 0, 1.0))
	_quad(st, Vector3(-0.45, 0.0, 0), Vector3(0.45, 0.0, 0), Vector3(0.45, 2.15, 0), Vector3(-0.45, 2.15, 0), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Color(0, 0, 0))
