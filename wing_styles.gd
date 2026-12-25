extends "res://wings.gd"






const LOOKS: = {
	"60053": [["phoenix", {}]], 
	"60054": [["demon", {}]], 
	"60055": [["lich", {}]], 
	"60056": [["frost", {}]], 
	"60057": [["void", {}]], 
	"60058": [["seraph", {}], ["seraph", {"at": Vector3(0, 0.7, -0.11), "scale": Vector3(0.7, 0.7, 0.7)}]], 
	"60059": [["fae", {}]], 
	"60060": [["phoenix", {"scale": Vector3(1.2, 1.2, 1.2), "raise": 14.0}], ["phoenix", {"at": Vector3(0, 0.8, -0.12), "scale": Vector3(0.4, 0.95, 0.7), "raise": -38.0}]], 
	"60061": [["demon", {"scale": Vector3(1.15, 1.25, 1.1), "raise": 10.0}], ["demon", {"at": Vector3(0, 0.8, -0.12), "scale": Vector3(0.42, 0.42, 0.42), "raise": -18.0}]], 
	"60062": [["lich", {"scale": Vector3(0.78, 1.4, 0.9), "raise": 30.0}]], 
	"60063": [["frost", {"scale": Vector3(0.72, 0.85, 0.8), "raise": 48.0, "gap": 0.1}]], 
	"60064": [["void", {"scale": Vector3(1.3, 1.3, 1.1), "raise": -12.0}]], 
	"60065": [["seraph", {"at": Vector3(0, 1.28, -0.11), "scale": Vector3(0.8, 0.8, 0.8), "raise": 46.0}], ["seraph", {"scale": Vector3(0.95, 0.8, 0.9)}], ["seraph", {"at": Vector3(0, 0.98, -0.13), "scale": Vector3(0.68, 0.68, 0.68), "raise": -44.0}]], 
	"60066": [["fae", {"scale": Vector3(0.85, 0.85, 0.85)}]], 
	"60067": [["storm", {"scale": Vector3(1.05, 1.2, 1.0), "raise": 20.0}]], 
	"60068": [["seraph", {"at": Vector3(0, 0.2, -0.04), "scale": Vector3(0.3, 0.3, 0.3), "raise": 40.0, "gap": 0.13, "labels": [38, 32], "quick": true}], ["seraph", {"at": Vector3(0, 1.36, -0.02), "scale": Vector3(0.24, 0.24, 0.24), "raise": 42.0, "gap": 0.08, "labels": [1, 1], "quick": true}]], 
	"60069": [["wildwood", {"scale": Vector3(0.95, 1.05, 0.95), "raise": 18.0}]], 
	"60070": [["fallen", {"scale": Vector3(1.2, 1.3, 1.15), "raise": 20.0, "side1": -16.0}]], 
	"60071": [["demon", {"at": Vector3(0, 1.2, -0.12), "scale": Vector3(0.36, 0.4, 0.4), "raise": 22.0, "quick": true}]], 
	"60072": [["crystal/purple", {}]], 
	"60073": [["flame/purple", {}]], 
	"60074": [["feather/purple", {}]], 
	"60075": [["moth/purple", {}]], 
	"60076": [["storm/purple", {"scale": Vector3(1.05, 1.2, 1.0), "raise": 20.0}]], 
	"60077": [["storm/white", {"scale": Vector3(1.05, 1.2, 1.0), "raise": 20.0}]], 
	"60078": [["bloodfeather", {"scale": Vector3(1.0, 1.15, 1.0)}]], 
}


const SHAPES: = {
	"crystal": ["frost", [24, 0.04, Vector3(0, -0.4, 0), 2.2, true, 0.15], """
void fragment() {
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	float glint = smoothstep(0.93, 1.0, sin(TIME * 1.7 + COLOR.b * 9.0 + UV.y * 3.0));
	vec3 c = mix(mix({d}, {m}, 0.5), {l}, UV.y * 0.8 + COLOR.r * 0.15);
	ALBEDO = c; ROUGHNESS = 0.12; SPECULAR = 0.8;
	EMISSION = c * (0.14 + fres * 0.55) + {l} * glint * 0.8;
	ALPHA = clamp(0.66 + fres * 0.4 + glint * 0.3, 0.0, 1.0);
}""", "blend_mix, depth_draw_always"], 
	"flame": ["phoenix", [36, 0.06, Vector3(0, 1.1, 0), 1.5, true, 0.15], """
void fragment() {
	float along = UV.y * mix(1.0, 0.65, COLOR.g);
	float n = fbm(vec2(UV.x * 2.5 + COLOR.r * 17.0, UV.y * 4.0 - TIME * 2.4));
	float heat = clamp(along * 0.8 + n * 0.75 - 0.48, 0.0, 1.0);
	if (UV.y > 0.5 && n < (UV.y - 0.5) * 1.15) { discard; }
	vec3 c = mix({d}, {m} * 0.75, smoothstep(0.0, 0.35, heat));
	c = mix(c, {m}, smoothstep(0.3, 0.6, heat));
	c = mix(c, {l}, smoothstep(0.6, 0.95, heat));
	ALBEDO = c * 0.25; ROUGHNESS = 1.0;
	EMISSION = c * mix(0.12, 0.85, heat) * (0.75 + 0.25 * COLOR.r);
}""", "blend_mix"], 
	"feather": ["seraph", [14, 0.045, Vector3(0, 0.12, 0), 2.0, true, 0.15], """
void fragment() {
	float sweep = smoothstep(0.16, 0.0, abs(fract(TIME * 0.22) * 1.6 - 0.3 - COLOR.b));
	float lead = smoothstep(0.65, 1.0, COLOR.g);
	float tip = smoothstep(0.82, 1.0, UV.y) * (1.0 - COLOR.g);
	float rib = smoothstep(0.12, 0.0, abs(UV.x - 0.5)) * 0.5;
	vec3 c = mix({m}, mix({d}, {m}, 0.3), (1.0 - UV.y) * 0.9) * (0.7 + 0.3 * COLOR.r);
	c = mix(c, {l}, max(max(lead, tip), rib * 0.35));
	ALBEDO = c; ROUGHNESS = 0.75;
	EMISSION = {m} * (lead * 0.2 + tip * 0.45) + {l} * sweep * 0.35;
}""", "blend_mix"], 
	"storm": ["storm", [28, 0.035, Vector3(0, -0.2, 0), 0.6, true, 1.6], STRIKE, "blend_add, unshaded, depth_draw_never"], 
	"moth": ["fae", [22, 0.045, Vector3(0, -0.3, 0), 1.8, true, 0.15], """
void fragment() {
	float rim = COLOR.r;
	float ang = atan(UV.y, UV.x + 0.05);
	float r = length(UV);
	float vein = smoothstep(0.035, 0.0, abs(fract(ang * 3.2) - 0.5) * r) * smoothstep(0.05, 0.3, r);
	float cells = smoothstep(0.04, 0.0, abs(fract(r * 3.0 + sin(ang * 6.0) * 0.18) - 0.5) * 0.4);
	float eye = smoothstep(0.16, 0.1, length(UV - vec2(0.95, 0.6))) + smoothstep(0.11, 0.06, length(UV - vec2(0.55, -0.5)));
	vec3 c = mix({d} * 1.5, {m}, smoothstep(0.1, 1.1, r));
	float edge = smoothstep(0.8, 1.0, rim);
	ALBEDO = c * 0.3;
	EMISSION = c * (0.3 + 0.7 * vein + 0.2 * cells) + {l} * (edge * 0.8 + eye * 0.9);
	ALPHA = clamp(0.5 + vein * 0.4 + cells * 0.15 + edge * 0.5 + eye, 0.0, 1.0);
}""", "blend_mix"], 
}


const STRIKE: = "\r\nuniform float lit = 0.0;                         // 1: every bolt struck at once (the item icon, tests/wings_icon.gd)\r\nvoid fragment() {\r\n\tfloat id = floor(COLOR.r * 255.0 + 0.5);          // (whole steps: an interpolated colour differs a hair per pixel, and the hashes below would scatter that into grain)\r\n\tfloat arm = COLOR.g;\r\n\t// each bolt its own clock: a cycle of 1.4 .. 3.2 s, struck in half of them\r\n\tfloat per = 1.4 + h21(vec2(id, 1.0)) * 1.8;\r\n\tfloat t = TIME + h21(vec2(id, 2.0)) * 9.0;\r\n\tfloat cyc = floor(t / per);\r\n\tfloat s = (t - cyc * per);\r\n\tfloat fire = step(0.5, h21(vec2(cyc, id)));\r\n\t// the strike: the head runs out in 0.15 s, a soft flash, a flicker, then a slow fade\r\n\tfloat head = clamp(s / 0.15, 0.0, 1.0);\r\n\tfloat flick = mix(1.0, 0.55, step(0.6, h21(vec2(floor(s * 12.0), id + cyc))) * step(0.15, s) * step(s, 0.4));\r\n\tfloat life = (s < 0.15 ? 1.0 : exp(-(s - 0.15) * 2.2)) * flick;\r\n\tfloat flash = smoothstep(0.3, 0.0, s);\r\n\t// one shape a strike, with a little crawl while it lives; kept inside its strip, so no glow is cut off at the strip's edge\r\n\tfloat seed = id + cyc * 3.7;\r\n\tfloat y = UV.y * mix(7.0, 4.0, arm);\r\n\tfloat off = (noise(vec2(y, seed)) - 0.5) * 0.5 + (noise(vec2(y * 3.0, seed + 9.0 + floor(TIME * 6.0) * 0.15)) - 0.5) * 0.18;\r\n\tfloat d = abs(UV.x - 0.5 - off * smoothstep(0.0, 0.12, UV.y));\r\n\t// a fork off the main bolt past its middle, growing in\r\n\tfloat foff = clamp(off + (UV.y - 0.45) * (h21(vec2(seed, 5.0)) > 0.5 ? 1.0 : -1.0) + (noise(vec2(y * 2.0, seed + 30.0)) - 0.5) * 0.25, -0.3, 0.3);\r\n\tfloat df = abs(UV.x - 0.5 - foff);\r\n\tfloat fork = smoothstep(0.45, 0.6, UV.y);\r\n\tfloat taper = 1.0 - UV.y * 0.8;\r\n\t// smooth lines: the core's edge is a pixel or two wide at any distance (fwidth), the halo a soft falloff\r\n\tfloat cw = 0.045 * taper + 0.012;\r\n\tfloat core = max(1.0 - smoothstep(cw * 0.35, cw + fwidth(d) * 1.5, d), (1.0 - smoothstep(0.01, 0.028 + fwidth(df) * 1.5, df)) * 0.8 * fork);\r\n\tfloat halo = max(pow(1.0 - smoothstep(0.0, 0.26, d), 2.0), pow(1.0 - smoothstep(0.0, 0.14, df), 2.0) * 0.6 * fork) * taper;\r\n\t// every edge of the strip fades out: the sides, the root, the tip and the strike's running head\r\n\tfloat edges = smoothstep(0.0, 0.16, min(UV.x, 1.0 - UV.x)) * smoothstep(0.0, 0.03, UV.y) * smoothstep(1.0, 0.86, UV.y);\r\n\tfloat bolt = max(max(fire * life * smoothstep(head + 0.08, head, UV.y), 0.05), lit);     // (a faint outline between strikes keeps the wing's shape)\r\n\t// the arm keeps a faint crackle and flares with every strike\r\n\tfloat crackle = 0.22 + 0.12 * step(0.6, h21(vec2(floor(TIME * 5.0), id)));\r\n\tfloat k = mix(bolt, max(crackle, bolt), arm) * edges;\r\n\tvec3 c = {l} * core * (1.2 + flash * 0.8) + {m} * halo * (0.45 + flash * 0.4);\r\n\tALBEDO = c * k;\r\n\tALPHA = clamp((core + halo) * k, 0.0, 1.0);\r\n}"








































const TINTS: = {
	"purple": ["vec3(0.10, 0.01, 0.22)", "vec3(0.48, 0.16, 0.85)", "vec3(0.90, 0.75, 1.0)", Color(0.75, 0.35, 1.0)], 
	"emerald": ["vec3(0.0, 0.10, 0.05)", "vec3(0.05, 0.62, 0.32)", "vec3(0.7, 1.0, 0.8)", Color(0.3, 1.0, 0.55)], 
	"rose": ["vec3(0.22, 0.02, 0.08)", "vec3(0.92, 0.32, 0.55)", "vec3(1.0, 0.85, 0.9)", Color(1.0, 0.5, 0.7)], 
	"midnight": ["vec3(0.0, 0.0, 0.03)", "vec3(0.06, 0.1, 0.32)", "vec3(0.75, 0.82, 1.0)", Color(0.6, 0.7, 1.0)], 
	"white": ["vec3(0.2, 0.22, 0.28)", "vec3(0.5, 0.55, 0.66)", "vec3(1.0, 1.0, 1.0)", Color(0.95, 0.97, 1.0)], 
}

const BITS: = {
	"phoenix": [Color(1.0, 0.5, 0.1), 40, 0.06, Vector3(0, 1.1, 0), 1.5, true, 0.15], 
	"demon": [Color(1.0, 0.2, 0.03), 20, 0.05, Vector3(0, 0.7, 0), 1.6, true, 0.15], 
	"lich": [Color(0.15, 1.0, 0.5, 0.7), 24, 0.09, Vector3(0, 0.45, 0), 2.0, true, 0.15], 
	"frost": [Color(0.8, 0.95, 1.0, 0.9), 30, 0.04, Vector3(0, -0.45, 0), 2.2, true, 0.15], 
	"void": [Color(0.7, 0.25, 1.0), 30, 0.06, Vector3(0, 0.25, 0), 1.9, true, 0.15], 
	"seraph": [Color(1.0, 0.85, 0.45), 16, 0.05, Vector3(0, 0.12, 0), 2.0, true, 0.15], 
	"fae": [Color(0.6, 1.0, 0.85), 28, 0.045, Vector3(0, -0.3, 0), 1.8, true, 0.15], 
	"storm": [Color(0.45, 0.75, 1.0), 28, 0.035, Vector3(0, -0.2, 0), 0.6, true, 1.6], 
	"wildwood": [Color(0.85, 0.35, 0.05), 16, 0.07, Vector3(0.1, -0.35, 0), 2.4, false, 0.15], 
	"fallen": [Color(0.05, 0.05, 0.07), 12, 0.09, Vector3(0, -0.3, 0), 2.6, false, 0.15], 
	"bloodfeather": [Color(0.55, 0.02, 0.03), 10, 0.05, Vector3(0, -0.4, 0), 2.4, false, 0.15], 
}
const COVERT: = [[0.0, 0.5], [0.45, 0.95], [1.0, 0.0]]
const BITS_FAR: = 18.0
const NOISE: = "\r\nfloat h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }\r\nfloat noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);\r\n\treturn mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y); }\r\nfloat fbm(vec2 p) { return noise(p) * 0.6 + noise(p * 2.1 + 7.0) * 0.3 + noise(p * 4.3 + 3.0) * 0.1; }\r\n"





const HEAD: = "shader_type spatial;\nrender_mode cull_disabled, %s;\n" + NOISE

static var _built: = {}
static var _shaders: = {}

var kind: = ""
var place: = {}
var mates: Array = []
var _t: = 0.0
var _rng: = RandomNumberGenerator.new()
var _low: = false
var _air: CPUParticles3D



static func wear(visual: Node3D, id: String) -> Node3D:
	var first: Node3D = null
	for pair in LOOKS[id]:
		var where: Dictionary = pair[1]
		if first != null:
			where = where.duplicate()
			where["mate"] = true
		var w: Node3D = load("res://wing_styles.gd").new(pair[0], where)
		w.style = id
		w.character = visual
		if first == null:
			first = w
			w.name = NODE
		else:
			first.mates.append(w)
		visual.add_child(w)
	return first


func _init(k: = "phoenix", where: = {}) -> void :
	super ()
	kind = k
	place = where
	for plain in [false, true]:
		var mi: MeshInstance3D = _sk.get_node("Plain" if plain else "Mesh")
		mi.mesh = _look(k, plain or where.has("mate") or (where.get("scale", Vector3.ONE) as Vector3).x < 0.75)
		mi.custom_aabb = AABB(Vector3(-3.5, -2, -3), Vector3(7, 7, 6))
	if BITS.has(k):
		_bits.callv(BITS[k])
	elif SHAPES.has(k.get_slice("/", 0)):
		_bits.callv([TINTS[k.get_slice("/", 1)][3]] + SHAPES[k.get_slice("/", 0)][1])
	pose()
	_seat(Transform3D.IDENTITY)



func _base() -> String:
	return SHAPES[kind.get_slice("/", 0)][0] if "/" in kind else kind


func _look(k: String, plain: bool) -> ArrayMesh:
	var key: = k + str(plain)
	if not _built.has(key):
		_low = plain
		var mi: = MeshInstance3D.new()
		if "/" in k:
			var s: Array = SHAPES[k.get_slice("/", 0)]
			var t: Array = TINTS[k.get_slice("/", 1)]
			call("_" + s[0], mi)
			var m: ArrayMesh = mi.mesh
			m.surface_set_material(m.get_surface_count() - 1, _shader(str(s[2]).format({"d": t[0], "m": t[1], "l": t[2]}), s[3]))
		else:
			call("_" + k, mi)
		_built[key] = mi.mesh
		mi.free()
	return _built[key]


func fly(fpa: float) -> void :
	super (fpa)
	for m in mates:
		m.fly(fpa)


func take_off() -> void :
	super ()
	for m in mates:
		m.character = null
		m.queue_free()
	mates = []



func _seat(torso: Transform3D) -> void :
	var hub: = Vector3(0, SHOULDER.y, SHOULDER.z)
	transform = (Transform3D.IDENTITY if place.has("labels") else torso) * Transform3D(Basis.IDENTITY, place.get("at", hub))\
	* Transform3D(Basis.from_scale(place.get("scale", Vector3.ONE)), Vector3.ZERO) * Transform3D(Basis.IDENTITY, - hub)


func _process(delta: float) -> void :
	_t += delta
	super (delta)
	if place.has("labels") and character != null and is_visible_in_tree():
		pose()
	if _air != null and is_visible_in_tree():
		var cam: = get_viewport().get_camera_3d()
		_air.emitting = cam != null and _quality() > 0 and cam.global_position.distance_to(global_position) < BITS_FAR



func _quality() -> int:
	var scene: = get_tree().current_scene
	var gfx = scene.get("gfx") if scene != null else null
	return int(gfx.quality) if gfx != null else 2


func pose() -> void :
	if place.has("quick"):
		flap = sin(_t * lerpf(5.0, 19.0, _open)) * lerpf(0.12, 0.5, _open)
	super ()
	var lift: = deg_to_rad(float(place.get("raise", 0.0)))
	var gap: float = float(place.get("gap", 0.0)) / maxf((place.get("scale", Vector3.ONE) as Vector3).x, 0.01)
	if lift != 0.0 or gap != 0.0 or place.has("side1") or place.has("labels"):
		for side in 2:
			var sg: = 1.0 if side == 0 else -1.0
			var hub: = Vector3(SHOULDER.x * sg, SHOULDER.y, SHOULDER.z)
			var up: = deg_to_rad(float(place["side1"])) if side == 1 and place.has("side1") else lift
			var turn: = Transform3D(Basis(Vector3(0, 0, 1), up * sg), hub + Vector3(gap * sg, 0, 0)) * Transform3D(Basis.IDENTITY, - hub)
			if place.has("labels") and character != null:
				var cache: = Transform3D(Basis.from_scale(Vector3(UNITS, - UNITS, - UNITS)), Vector3.ZERO)
				var limb: Transform3D = cache * preload("res://weapon_skin_fx.gd").label_transform(character, int(place["labels"][side])) * cache.affine_inverse()
				turn = transform.affine_inverse() * limb * transform * turn
			for i in FEATHERS + 3:
				var b: = side * (FEATHERS + 3) + i
				_sk.set_bone_pose(b, turn * _sk.get_bone_pose(b))
			var tips: Array = get_meta("tips")
			tips[side] = turn * (tips[side] as Vector3)
	if _base() != "fae":
		return

	for side in 2:
		var sg: = 1.0 if side == 0 else -1.0
		var beat: = sin(_t * lerpf(2.2, 17.0, clampf(_open, 0.0, 1.0))) * lerpf(0.1, 0.5, _open)
		for i in 2:
			var turn: = lerpf(0.95, 0.3, clampf(spread, 0.0, 1.0)) - beat * (1.0 if i == 0 else 0.8)
			var b: = Basis(Vector3.UP, turn * sg) * Basis(Vector3(0, 0, 1), (0.12 if i == 0 else -0.1) * sg * _open)
			_sk.set_bone_pose(side * (FEATHERS + 3) + i, Transform3D(b * Basis.from_scale(Vector3(sg, 1, 1)), Vector3(0.04 * sg, 1.12, -0.16)))




func _st() -> SurfaceTool:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	return st


func _v(st: SurfaceTool, bone: int, p: Vector3, c: Color, uv: = Vector2.ZERO) -> void :
	st.set_color(c)
	st.set_uv(uv)
	st.set_bones(PackedInt32Array([bone, 0, 0, 0]))
	st.set_weights(PackedFloat32Array([1, 0, 0, 0]))
	st.add_vertex(p)


func _shader(code: String, mode: = "blend_mix") -> ShaderMaterial:
	var m: = ShaderMaterial.new()
	if not _shaders.has(code):
		var sh: = Shader.new()
		sh.code = (HEAD % mode) + code
		_shaders[code] = sh
	m.shader = _shaders[code]
	return m


func _done(mi: MeshInstance3D, st: SurfaceTool, mat: Material, normals: = true) -> void :
	if normals:
		st.generate_normals()
	var m: ArrayMesh = st.commit(mi.mesh as ArrayMesh)
	m.surface_set_material(m.get_surface_count() - 1, mat)
	mi.mesh = m


func _len(f: float) -> float:
	return lerpf(0.5, 0.82, smoothstep(0.0, 0.5, f)) + 0.26 * smoothstep(0.45, 0.8, f) - 0.3 * smoothstep(0.85, 1.0, f)



func _blade(st: SurfaceTool, bone: int, length: float, width: float, lift: float, col: Color, lean: = 0.0, start: = 0.0, shape: = [[0.0, 0.45], [0.3, 0.95], [0.7, 0.85], [0.9, 0.45], [1.0, 0.0]]) -> void :
	var pts: = []
	for sec in shape:
		var v: float = sec[0]
		var c: = Vector3(lean * length * v + 0.06 * length * v * v, start + length * v, lift * (1.0 - 0.45 * v))
		var w: float = width * float(sec[1])
		pts.append([c - Vector3(w, 0, 0), c + Vector3(0, 0, 0.008 * (signf(lift) if lift != 0.0 else 1.0)), c + Vector3(w, 0, 0)])
	for s in shape.size() - 1:
		for h in 2:
			for q in [[s, h], [s + 1, h], [s + 1, h + 1], [s, h], [s + 1, h + 1], [s, h + 1]]:
				_v(st, bone, pts[q[0]][q[1]], col, Vector2(q[1] * 0.5, shape[q[0]][0]))


func _feathers(st: SurfaceTool, every: = 1, rows: = 3, width: = 1.0, longer: = 1.0) -> void :
	for side in 2:
		_rng.seed = 11
		var base: = side * (FEATHERS + 3)
		for i in range(0, FEATHERS, every):
			var f: = float(i) / (FEATHERS - 1)
			var l: = _len(f) * _rng.randf_range(0.92, 1.08) * longer
			_blade(st, base + i, l, 0.08 * width, 0.0, Color(_rng.randf(), 0, f), _rng.randf_range(-0.05, 0.05))
			for r in (1 if _low else rows):
				for face in [1.0, -1.0]:
					_blade(st, base + i, l * float(ROWS[r][0]) * _rng.randf_range(0.85, 1.12), 0.09 * width, face * (0.014 + 0.011 * r), 
						Color(_rng.randf(), (r + 1) / 4.0, f), _rng.randf_range(-0.14, 0.14), 0.0, COVERT)
		for k in 3:
			for j in (3 if _low else 8):
				for face in [1.0, -1.0]:
					_blade(st, base + FEATHERS + k, _rng.randf_range(0.14, 0.2), 0.05 * width, face * 0.04, Color(_rng.randf(), 1, 0.3 * k), 
						_rng.randf_range(-0.2, 0.2), float(SEG[k]) * (j + _rng.randf()) / 8.0 - 0.06, COVERT)



func _arms(st: SurfaceTool, col: Color, thick: = 1.0, knobs: = false) -> void :
	for side in 2:
		for k in 3:
			var b: = side * (FEATHERS + 3) + FEATHERS + k
			var l: = float(SEG[k])
			var r0: = float(ARM_R[k]) * thick
			var r1: = float(ARM_R[k + 1]) * thick
			var prof: = [[0.0, r0], [l, r1]]
			if knobs:
				prof = [[-0.03, 0.0], [0.0, r0 * 1.25], [0.06, r0 * 0.8], [l * 0.5, r0 * 0.6], [l - 0.06, r1 * 0.9], [l, r1 * 1.3], [l + 0.03, 0.0]]
			_lathe(st, b, prof, col)


func _lathe(st: SurfaceTool, bone: int, prof: Array, col: Color, at: = Vector3.ZERO, bend: = 0.0) -> void :
	for s in prof.size() - 1:
		for a in 6:
			var p: = Vector2.from_angle(TAU * a / 6.0)
			var q: = Vector2.from_angle(TAU * (a + 1) / 6.0)
			var y0: float = prof[s][0]
			var y1: float = prof[s + 1][0]
			var quad: = []
			for e in [[p, y0, prof[s][1]], [p, y1, prof[s + 1][1]], [q, y1, prof[s + 1][1]], [q, y0, prof[s][1]]]:
				quad.append(at + Vector3(e[0].x * e[2] + bend * e[1] * e[1], e[1], e[0].y * e[2]))
			for k in [0, 1, 2, 0, 2, 3]:
				_v(st, bone, quad[k], col, Vector2(0, float(k)))



func _membrane(st: SurfaceTool, fingers: Array, scallop: float) -> void :
	for side in 2:
		var base: = side * (FEATHERS + 3)
		for g in fingers.size() - 1:
			var a: Array = fingers[g]
			var b: Array = fingers[g + 1]
			var mid: = (int(a[0]) + int(b[0])) / 2
			for tx in 8:
				for ry in 8:
					for q in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
						var t: float = (tx + q[0]) / 8.0
						var r: float = (ry + q[1]) / 8.0
						var l: = lerpf(a[1], b[1], t) * (1.0 - scallop * sin(PI * t))
						st.set_color(Color.WHITE)
						st.set_uv(Vector2(g + t, r))
						st.set_normal(Vector3(0, 0, 1))
						st.set_bones(PackedInt32Array([base + int(a[0]), base + mid, base + int(b[0]), 0]))
						var wm: = 1.0 - absf(t * 2.0 - 1.0)
						var wa: = maxf(0.0, 1.0 - t * 2.0)
						st.set_weights(PackedFloat32Array([wa, wm, 1.0 - wa - wm, 0]))
						st.add_vertex(Vector3(0, l * r, 0.0))


func _bits(colour: Color, amount: int, size: float, gravity: Vector3, life: float, add: bool, speed: float) -> void :
	var p: = CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.preprocess = 2.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.95, 0.55, 0.2)
	p.position = Vector3(0, 1.15, -0.35)
	p.gravity = gravity
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.3
	p.initial_velocity_max = speed
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.0
	var curve: = Curve.new()
	curve.add_point(Vector2(0, 0.0))
	curve.add_point(Vector2(0.2, 1.0))
	curve.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = curve
	var q: = QuadMesh.new()
	q.size = Vector2(size, size)
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_color = colour
	var tex: = GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 32
	tex.height = 32
	var g: = Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	tex.gradient = g
	m.albedo_texture = tex
	q.material = m
	p.mesh = q
	p.emitting = false
	add_child(p)
	_air = p




func _phoenix(mi: MeshInstance3D) -> void :
	var st: = _st()
	_feathers(st, 1, 3, 1.0, 1.1)
	_done(mi, st, _shader("""
void fragment() {
	float along = UV.y * mix(1.0, 0.65, COLOR.g);
	float n = fbm(vec2(UV.x * 2.5 + COLOR.r * 17.0, UV.y * 4.0 - TIME * 2.4));
	float heat = clamp(along * 0.8 + n * 0.75 - 0.48, 0.0, 1.0);
	if (UV.y > 0.5 && n < (UV.y - 0.5) * 1.15) { discard; }
	vec3 c = mix(vec3(0.16, 0.01, 0.0), vec3(0.8, 0.1, 0.0), smoothstep(0.0, 0.35, heat));
	c = mix(c, vec3(1.0, 0.42, 0.03), smoothstep(0.3, 0.6, heat));
	c = mix(c, vec3(1.0, 0.85, 0.3), smoothstep(0.6, 0.95, heat));
	ALBEDO = c * 0.25; ROUGHNESS = 1.0;
	EMISSION = c * mix(0.12, 0.85, heat) * (0.75 + 0.25 * COLOR.r);
}"""))


func _demon(mi: MeshInstance3D) -> void :
	var fingers: = [[0, 0.5], [5, 0.8], [11, 1.0], [16, 1.25], [20, 1.35], [23, 1.1]]
	var st: = _st()
	_membrane(st, fingers, 0.26)
	_done(mi, st, _shader("""
void fragment() {
	vec2 p = vec2(UV.x * 2.0, UV.y * 4.0);
	float v = abs(noise(p * 1.6 + 3.0) - 0.5);
	float vein = smoothstep(0.06, 0.0, v) * smoothstep(0.02, 0.3, UV.y);
	float pulse = 0.45 + 0.55 * sin(TIME * 2.6 - UV.y * 5.0);
	float finger = smoothstep(0.5, 0.1, abs(fract(UV.x) - 0.5) );
	ALBEDO = mix(vec3(0.10, 0.015, 0.02), vec3(0.30, 0.03, 0.03), UV.y) * (0.6 + 0.5 * noise(p * 3.0)) * mix(0.7, 1.0, finger);
	EMISSION = vec3(1.0, 0.16, 0.02) * vein * (0.5 + pulse) + vec3(0.35, 0.02, 0.0) * smoothstep(0.9, 1.0, UV.y);
	ROUGHNESS = 0.7; SPECULAR = 0.3;
}"""), false)
	st = _st()
	var horn: = Color(0.09, 0.06, 0.06)
	_arms(st, horn, 1.15)
	for side in 2:
		var base: = side * (FEATHERS + 3)
		for f in fingers:
			var l: float = f[1]
			_lathe(st, base + int(f[0]), [[0.0, 0.03], [l * 0.45, 0.02], [l * 0.5, 0.028], [l * 0.55, 0.018], [l, 0.008], [l + 0.1, 0.0]], horn)

		for c in [[FEATHERS + 2, 0.02, 0.32, 0.045], [FEATHERS + 1, 0.0, 0.2, 0.04], [FEATHERS + 2, 0.2, 0.16, 0.03], [FEATHERS + 1, 0.28, 0.14, 0.03]]:
			_spike(st, base + int(c[0]), Vector3(0, c[1], 0), Vector3(-0.8 if side == 0 else 0.8, 0.55, 0.15).normalized() * float(c[2]), c[3], Color(0.45, 0.4, 0.34))
	_done(mi, st, _plain(0.55))


func _spike(st: SurfaceTool, bone: int, at: Vector3, tip: Vector3, r: float, col: Color) -> void :
	var x: = tip.cross(Vector3(0, 0, 1)).normalized() * r
	var z: = tip.cross(x).normalized() * r
	for a in 5:
		var p: = x * cos(TAU * a / 5.0) + z * sin(TAU * a / 5.0)
		var q: = x * cos(TAU * (a + 1) / 5.0) + z * sin(TAU * (a + 1) / 5.0)
		_v(st, bone, at + p, col)
		_v(st, bone, at + tip, col * 1.4)
		_v(st, bone, at + q, col)


func _plain(rough: float, metal: = 0.0) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = rough
	m.metallic = metal
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _lich(mi: MeshInstance3D) -> void :
	var fingers: = [[0, 0.45], [4, 0.7], [8, 0.85], [12, 1.0], [16, 1.2], [20, 1.3], [23, 1.05]]
	var st: = _st()
	_membrane(st, fingers, 0.2)
	_done(mi, st, _shader("""
void fragment() {
	float n = fbm(vec2(UV.x * 2.6, UV.y * 3.2));
	float w = fbm(vec2(UV.x * 1.5 + TIME * 0.12, UV.y * 2.2 - TIME * 0.5));
	float hole = n - UV.y * 0.36 - 0.12;
	if (hole < 0.0) { discard; }
	float edge = smoothstep(0.09, 0.0, hole);
	ALBEDO = vec3(0.03, 0.07, 0.06);
	EMISSION = vec3(0.12, 1.0, 0.55) * (edge * 0.9 + smoothstep(0.45, 0.8, w) * 0.35 + 0.02);
	ALPHA = clamp(0.55 + edge * 0.45, 0.0, 1.0);
}"""), false)
	st = _st()
	var ivory: = Color(0.78, 0.74, 0.62)
	_arms(st, ivory, 1.0, true)
	for side in 2:
		for f in fingers:
			var l: float = f[1]
			var prof: = [[0.0, 0.028]]
			for j in 3:
				var y0: = l * j / 3.0
				prof.append_array([[y0 + 0.03, 0.03], [y0 + 0.07, 0.016], [y0 + l / 3.0 - 0.05, 0.014], [y0 + l / 3.0 - 0.01, 0.027]])
			prof.append([l + 0.12, 0.0])
			_lathe(st, side * (FEATHERS + 3) + int(f[0]), prof, ivory)
	_done(mi, st, _plain(0.8))


func _frost(mi: MeshInstance3D) -> void :
	var st: = _st()
	for side in 2:
		_rng.seed = 5
		var base: = side * (FEATHERS + 3)
		for i in range(0, FEATHERS, 2):
			var f: = float(i) / (FEATHERS - 1)
			_shard(st, base + i, _len(f) * _rng.randf_range(0.9, 1.25), 0.085, Vector3.ZERO, f)
			for j in 2:
				_shard(st, base + i, _len(f) * _rng.randf_range(0.3, 0.6), 0.06, Vector3(_rng.randf_range(-0.06, 0.06), 0, 0.05 * (1 if j == 0 else -1)), f)
		for k in 3:
			for j in 5:
				_spike(st, base + FEATHERS + k, Vector3(0, float(SEG[k]) * j / 5.0, 0), 
					Vector3(_rng.randf_range(0.1, 0.5) * (-1.0 if side == 0 else 1.0), 0.6, _rng.randf_range(-0.5, 0.5)).normalized() * _rng.randf_range(0.14, 0.26), 0.05, Color(0.8, 0, 0.3 * k))
	_done(mi, st, _shader("""
void fragment() {
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	float glint = smoothstep(0.93, 1.0, sin(TIME * 1.7 + COLOR.b * 9.0 + UV.y * 3.0));
	vec3 c = mix(vec3(0.08, 0.32, 0.62), vec3(0.65, 0.92, 1.0), UV.y * 0.8 + COLOR.r * 0.15);
	ALBEDO = c; ROUGHNESS = 0.12; SPECULAR = 0.8;
	EMISSION = c * (0.12 + fres * 0.55) + vec3(0.6, 0.9, 1.0) * glint * 0.8;
	ALPHA = clamp(0.62 + fres * 0.4 + glint * 0.3, 0.0, 1.0);
}""", "blend_mix, depth_draw_always"))


func _shard(st: SurfaceTool, bone: int, l: float, r: float, at: Vector3, f: float) -> void :
	var col: = Color(_rng.randf(), 0, f)
	var ring: = [Vector3( - r, l * 0.35, 0), Vector3(0, l * 0.3, r * 0.5), Vector3(r, l * 0.35, 0), Vector3(0, l * 0.3, - r * 0.5)]
	for a in 4:
		var p: Vector3 = ring[a]
		var q: Vector3 = ring[(a + 1) % 4]
		for tri in [[Vector3.ZERO, p, q], [p, Vector3(0, l, 0), q]]:
			for v in tri:
				_v(st, bone, at + v, col, Vector2(0, v.y / l))


func _void(mi: MeshInstance3D) -> void :
	var st: = _st()
	_feathers(st, 1, 3, 1.05, 1.12)
	_done(mi, st, _shader("""
void fragment() {
	float n = fbm(vec2(UV.x * 2.0 + COLOR.r * 13.0, UV.y * 3.0 - TIME * 0.7));
	float cut = n - smoothstep(0.45, 1.0, UV.y) * 0.72;
	if (cut < 0.0) { discard; }
	vec2 sp = FRAGCOORD.xy / 7.0;
	vec2 cell = floor(sp);
	float star = step(0.955, h21(cell)) * smoothstep(0.45, 0.1, length(fract(sp) - 0.5)) * (0.5 + 0.5 * sin(TIME * 3.0 + h21(cell + 4.0) * 40.0));
	float neb = fbm(FRAGCOORD.xy / 90.0 + vec2(TIME * 0.12, TIME * 0.05));
	float edge = smoothstep(0.1, 0.0, cut) * smoothstep(0.35, 0.6, UV.y);
	vec3 sky = mix(vec3(0.02, 0.0, 0.06), vec3(0.2, 0.03, 0.38), smoothstep(0.3, 0.9, neb));
	sky = mix(sky, vec3(0.03, 0.12, 0.38), smoothstep(0.45, 1.0, fbm(FRAGCOORD.xy / 45.0 + 9.0)));
	ALBEDO = vec3(0.01, 0.0, 0.02);
	EMISSION = sky * (0.65 + 0.35 * COLOR.r) + vec3(1.0, 0.95, 1.0) * star * 1.2 + vec3(0.75, 0.2, 1.0) * edge * 1.3;
	ROUGHNESS = 1.0;
}"""))


func _seraph(mi: MeshInstance3D) -> void :
	var st: = _st()
	_feathers(st, 1, 3)
	_done(mi, st, _shader("""
void fragment() {
	float sweep = smoothstep(0.16, 0.0, abs(fract(TIME * 0.22) * 1.6 - 0.3 - COLOR.b));
	vec3 gold = vec3(0.95, 0.62, 0.14);
	float lead = smoothstep(0.65, 1.0, COLOR.g);
	float tip = smoothstep(0.82, 1.0, UV.y) * (1.0 - COLOR.g);
	float rib = smoothstep(0.12, 0.0, abs(UV.x - 0.5));
	vec3 c = mix(vec3(0.62, 0.60, 0.56), vec3(0.30, 0.32, 0.40), (1.0 - UV.y) * 0.9) * (0.7 + 0.3 * COLOR.r);
	c = mix(c, gold, max(max(lead, tip), rib * 0.35));
	ALBEDO = c; ROUGHNESS = 0.75;
	EMISSION = gold * (lead * 0.25 + tip * 0.5) + vec3(1.0, 0.85, 0.5) * sweep * 0.4;
}"""))


func _storm(mi: MeshInstance3D) -> void :
	var st: = _st()
	for side in 2:
		_rng.seed = 4
		for i in range(0, FEATHERS, 2):
			var f: = float(i) / (FEATHERS - 1)
			for face in [0.0, 0.03]:
				_blade(st, side * (FEATHERS + 3) + i, _len(f) * _rng.randf_range(0.95, 1.2), 0.2, face, Color(_rng.randf(), 0, f), 0.0, 0.0, [[0.0, 1.0], [0.5, 1.0], [1.0, 1.0]])
		for k in 3:
			_blade(st, side * (FEATHERS + 3) + FEATHERS + k, float(SEG[k]) + 0.04, 0.18, 0.0, Color(0.37 * k, 1, 0.3 * k), 0.0, 0.0, [[0.0, 1.0], [0.5, 1.0], [1.0, 1.0]])
	_done(mi, st, _shader(str(STRIKE).format({"m": "vec3(0.12, 0.38, 1.0)", "l": "vec3(0.8, 0.94, 1.0)"}), "blend_add, unshaded, depth_draw_never"))


func _wildwood(mi: MeshInstance3D) -> void :
	var st: = _st()
	var leaf: = [[0.0, 0.1], [0.25, 0.75], [0.5, 1.0], [0.8, 0.5], [1.0, 0.0]]
	for side in 2:
		_rng.seed = 21
		var base: = side * (FEATHERS + 3)
		for i in range(0, FEATHERS, 2):
			var f: = float(i) / (FEATHERS - 1)
			var l: = _len(f)
			_lathe(st, base + i, [[0.0, 0.022], [l * 0.8, 0.008], [l * 0.85, 0.0]], Color(0.0, 1, f))
			for j in range(0, 7, 2 if _low else 1):
				var y: = l * (0.12 + 0.13 * j)
				var face: = 1.0 if j % 2 == 0 else -1.0
				for way in [-1.0, 1.0]:
					_blade(st, base + i, _rng.randf_range(0.17, 0.26), 0.06, face * 0.02, Color(_rng.randf(), 0, f), way * _rng.randf_range(0.5, 0.95), y, leaf)
			_blade(st, base + i, 0.24, 0.065, 0.0, Color(_rng.randf(), 0, f), 0.0, l * 0.82, leaf)
	_arms(st, Color(0.3, 1, 0), 0.8, true)
	_done(mi, st, _shader("""
void fragment() {
	vec3 a = mix(vec3(0.42, 0.04, 0.02), vec3(0.75, 0.22, 0.02), smoothstep(0.0, 0.5, COLOR.r));
	a = mix(a, vec3(0.8, 0.5, 0.06), smoothstep(0.55, 0.8, COLOR.r));
	a = mix(a, vec3(0.22, 0.34, 0.06), smoothstep(0.86, 0.95, COLOR.r));
	float rib = smoothstep(0.1, 0.0, abs(UV.x - 0.5));
	vec3 bark = vec3(0.17, 0.10, 0.06) * (0.8 + COLOR.r);
	float glow = smoothstep(0.85, 1.0, sin(TIME * 1.4 - COLOR.b * 6.0));
	ALBEDO = mix(a * (0.75 + 0.25 * UV.y + 0.2 * rib), bark, COLOR.g);
	EMISSION = vec3(1.0, 0.55, 0.1) * glow * rib * 0.5 * (1.0 - COLOR.g);
	ROUGHNESS = 0.9;
}"""))




func _fallen(mi: MeshInstance3D) -> void :
	var st: = _st()
	for side in 2:
		_rng.seed = 11
		var base: = side * (FEATHERS + 3)
		for i in FEATHERS:
			var f: = float(i) / (FEATHERS - 1)
			var torn: = side == 1
			var gone: = torn and (i in [2, 5, 6, 9, 12, 13, 16, 18, 19, 20, 21] or i > 21)
			var a: = 0.5 if torn else 1.0
			var l: = _len(f) * _rng.randf_range(0.97, 1.13)
			var cut: = _rng.randf_range(0.45, 0.95) if torn else 1.0
			if not gone:
				_blade(st, base + i, l * cut, 0.08, 0.0, Color(_rng.randf(), 0, f, a), _rng.randf_range(-0.05, 0.05) * (4.0 if torn else 1.0))
			for r in (1 if _low else 3):
				for face in [1.0, -1.0]:
					var keep: bool = not torn or (i < 15 and not (gone and _rng.randf() < 0.6))
					if keep:
						_blade(st, base + i, l * float(ROWS[r][0]) * _rng.randf_range(0.85, 1.12) * (cut if torn else 1.0), 0.09, face * (0.014 + 0.011 * r), 
							Color(_rng.randf(), (r + 1) / 4.0, f, a), _rng.randf_range(-0.14, 0.14) * (2.0 if torn else 1.0))
		for k in 3:
			for j in (3 if _low else 8):
				for face in [1.0, -1.0]:
					if side == 0 or (k < 2 and _rng.randf() < 0.45):
						_blade(st, base + FEATHERS + k, _rng.randf_range(0.14, 0.2), 0.05, face * 0.04, Color(_rng.randf(), 1, 0.3 * k, 0.5 if side == 1 else 1.0), 
							_rng.randf_range(-0.2, 0.2), float(SEG[k]) * (j + _rng.randf()) / 8.0 - 0.06)
	_done(mi, st, _shader("""
void fragment() {
	float torn = step(COLOR.a, 0.9);
	float n = fbm(vec2(UV.x * 3.0 + COLOR.r * 19.0, UV.y * 5.0));
	float hole = n - UV.y * 0.55 * torn + 0.08;
	if (torn > 0.5 && hole < 0.0) { discard; }
	float burn = torn * smoothstep(0.09, 0.0, hole) * (0.6 + 0.4 * sin(TIME * 4.0 + COLOR.r * 30.0));
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	vec3 sheen = 0.5 + 0.5 * cos(6.2831 * (vec3(0.55, 0.75, 0.95) + COLOR.b * 0.5 + UV.y * 0.3 + sin(TIME * 0.5) * 0.15));
	float rib = smoothstep(0.1, 0.0, abs(UV.x - 0.5));
	float vein = smoothstep(0.8, 1.0, sin(TIME * 1.8 - COLOR.b * 5.0 - UV.y * 2.0));
	ALBEDO = mix(vec3(0.008, 0.008, 0.012), vec3(0.04, 0.042, 0.06), UV.y * 0.7 + COLOR.r * 0.3);
	EMISSION = sheen * (0.012 + fres * 0.03) + vec3(0.9, 0.03, 0.06) * rib * vein * 0.9 * (1.0 - COLOR.g) * (1.0 - torn) + vec3(1.0, 0.22, 0.03) * burn * 1.2;
	ROUGHNESS = 0.6; SPECULAR = 0.35;
}"""))
	st = _st()
	var bone: = Color(0.62, 0.56, 0.47)
	for k in 3:
		var l: = float(SEG[k]) * (0.62 if k == 2 else 1.0)
		var w: = float(ARM_R[k]) * 0.8
		_lathe(st, (FEATHERS + 3) + FEATHERS + k, [[-0.03, 0.0], [0.0, w * 1.3], [0.06, w * 0.75], [l * 0.5, w * 0.6], [l - 0.05, w * 0.75], [l, w * 1.1], [l + (0.09 if k == 2 else 0.03), 0.0]], bone)
	for i in [13, 16, 19, 21]:
		_lathe(st, (FEATHERS + 3) + i, [[0.0, 0.014], [0.3, 0.009], [0.42, 0.0]], bone * 0.8)
	_done(mi, st, _plain(0.85))




func _bloodfeather(mi: MeshInstance3D) -> void :
	var st: = _st()
	_feathers(st, 1, 3, 0.8, 1.35)
	var mat: = _shader("""
uniform sampler2D paint : filter_linear_mipmap, repeat_enable;
void fragment() {
	float n = fbm(vec2(UV.x * 3.0 + COLOR.r * 11.0, UV.y * 5.0));
	if (UV.y > 0.72 && n < (UV.y - 0.72) * 1.7) { discard; }
	float p = texture(paint, vec2(UV.x * 0.15 + COLOR.r * 0.8, UV.y * 0.6 + COLOR.b * 0.4)).r;
	float rib = smoothstep(0.1, 0.0, abs(UV.x - 0.5));
	vec3 c = mix(vec3(0.2, 0.0, 0.01), vec3(0.58, 0.02, 0.024), smoothstep(0.0, 0.7, UV.y * 0.7 + COLOR.g * 0.4));
	c = mix(c, vec3(0.8, 0.0, 0.0), p * 0.65);
	c = mix(c, vec3(0.8, 0.42, 0.43) * 0.7, rib * 0.25 * (1.0 - COLOR.g));
	ALBEDO = c * (0.8 + 0.25 * COLOR.r);
	ROUGHNESS = 0.8;
}""")
	var img: = preload("res://asset_bundle.gd").image("res://assets/original/wings/bloodfeather_paint.png")
	if img != null:
		mat.set_shader_parameter("paint", ImageTexture.create_from_image(img))
	_done(mi, st, mat)


func _fae(mi: MeshInstance3D) -> void :
	var st: = _st()
	var upper: = [Vector2(0, 0), Vector2(0.25, 0.38), Vector2(0.62, 0.78), Vector2(1.05, 1.0), Vector2(1.38, 0.95), Vector2(1.45, 0.7), Vector2(1.3, 0.42), Vector2(1.05, 0.18), Vector2(0.6, 0.02)]
	var lower: = [Vector2(0, 0), Vector2(0.55, 0.0), Vector2(0.9, -0.15), Vector2(1.0, -0.42), Vector2(0.85, -0.68), Vector2(0.6, -0.8), Vector2(0.5, -1.02), Vector2(0.38, -0.75), Vector2(0.16, -0.45)]
	for side in 2:
		for w in 2:
			var ring: Array = upper if w == 0 else lower
			var c: = Vector2(0.75, 0.5) if w == 0 else Vector2(0.5, -0.35)
			for a in ring.size():
				var p: Vector2 = ring[a]
				var q: Vector2 = ring[(a + 1) % ring.size()]
				for v in [[c, 0.0], [p, 1.0], [q, 1.0]]:
					st.set_normal(Vector3(0, 0, 1))
					_v(st, side * (FEATHERS + 3) + w, Vector3(v[0].x, v[0].y, 0.02 * w), Color(float(v[1]), w, 0), v[0])
	_done(mi, st, _shader("""
void fragment() {
	float rim = COLOR.r;
	float ang = atan(UV.y, UV.x + 0.05);
	float r = length(UV);
	float vein = smoothstep(0.035, 0.0, abs(fract(ang * 3.2) - 0.5) * r) * smoothstep(0.05, 0.3, r);
	float cells = smoothstep(0.04, 0.0, abs(fract(r * 3.0 + sin(ang * 6.0) * 0.18) - 0.5) * 0.4);
	float hue = r * 0.9 + ang * 0.35 + TIME * 0.16 + dot(NORMAL, VIEW) * 0.5;
	vec3 iri = 0.5 + 0.5 * cos(6.2831 * (vec3(hue) + vec3(0.0, 0.33, 0.62)));
	iri = mix(iri, vec3(0.25, 0.95, 0.8), 0.45);
	float edge = smoothstep(0.8, 1.0, rim);
	float spark = step(0.985, h21(floor(UV * 28.0))) * (0.5 + 0.5 * sin(TIME * 5.0 + h21(floor(UV * 28.0) + 2.0) * 40.0));
	ALBEDO = iri * 0.25;
	EMISSION = iri * (0.28 + 0.8 * vein + 0.25 * cells + edge * 0.7) + vec3(1.0) * spark * 1.2;
	ALPHA = clamp(0.34 + vein * 0.5 + cells * 0.15 + edge * 0.5 + spark, 0.0, 1.0);
}"""), false)
