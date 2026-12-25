extends RefCounted








const Body: = preload("res://character.gd")
const WebColour: = preload("res://web_colour.gd")
const KEY: = Body.HAIRSTYLE
const DIR: = "res://assets/original/hair/"
const BALD: = [0, 45]

const Bundle: = preload("res://asset_bundle.gd")

static var _shader: Shader
static var _cards: = {}



static func key_of(asset: String) -> String:
	return asset.get_slice(":", 1) if asset.begins_with("hairstyle:") else ""



static func path(key: String, type: int) -> String:
	return DIR + ("b/" if type == 1 else "") + key + ".json"




static func card(key: String) -> Texture2D:
	if key == "":
		return null
	if not _cards.has(key):
		var img: = Bundle.image(DIR + "cards/" + key + ".png")
		_cards[key] = ImageTexture.create_from_image(img) if img != null else null
	return _cards[key]



static func bald(out: Array) -> Array:
	var type: = clampi(int(out[0]), 0, 1)
	out[1] = BALD[type]
	return out





static func apply(visual: Node3D, asset: String, fx: = "") -> void :
	if not visual.has_method("add_attachment"):
		return
	var key: = key_of(asset)
	var look: Array = visual.get("look_now")
	var type: = int(look[0]) if look.size() >= Body.LOOK_SIZE else 0
	var m: MeshInstance3D = visual.attachments.get(KEY)
	if key == "":
		var kit: = kit_hair(look) if int(fx_of(fx)[0]) > 0 else {}
		if kit.is_empty():
			visual.remove_attachment(KEY)
			return
		var name: = "kithair:%d" % int(look[1])
		if m == null or str(m.get_meta("path", "")) != name:
			if not visual.add_attachment_data(KEY, name, kit):
				return
			m = visual.attachments[KEY]
	else:
		var want: = path(key, type)
		if m == null or str(m.get_meta("path", "")) != want:
			if not visual.add_attachment(KEY, want):
				return
			m = visual.attachments[KEY]
	var colour: Color = Body.palette_colour(0, int(look[8])) if look.size() >= Body.LOOK_SIZE else Body.palette_colour(0, 0)
	var f: = fx_of(fx)
	var mode: int = f[0]
	var centre: = _centre(m.mesh)
	for s in m.mesh.get_surface_count():
		var mat: = m.get_surface_override_material(s) as ShaderMaterial
		while mat != null:
			_set_shader(mat, shader(mode == FX["spirit"]))
			mat.set_shader_parameter("hair_col", Vector3(colour.r, colour.g, colour.b))
			mat.set_shader_parameter("fx_mode", mode)
			mat.set_shader_parameter("fx_tint", f[3])
			mat.set_shader_parameter("fx_a", f[1])
			mat.set_shader_parameter("fx_b", f[2])
			mat.set_shader_parameter("fx_centre", centre)
			mat = mat.next_pass as ShaderMaterial
	var node: Node = m.get_node_or_null(FX_NODE)
	var kind: = fx.get_slice(":", 1) if mode >= FX["inferno"] else ""
	if node != null and (kind == "" or str(node.get("kind")) != kind or node.get("tint") != f[3]):
		node.free()
		node = null
	if kind != "" and node == null:
		node = load("res://hair_fx.gd").new()
		node.name = FX_NODE
		m.add_child(node)
		node.call("setup", m, visual, kind, centre, tips(m.mesh), f[3])




static var _kit_hair: = {}







static func kit_hair(look: Array) -> Dictionary:
	if look.size() < Body.LOOK_SIZE:
		return {}
	var hid: = int(look[1])
	if _kit_hair.has(hid):
		return _kit_hair[hid]
	var out: = {}
	var kit = Body.kit_file()["kits"].get(str(hid))
	if kit != null:
		var pal: Dictionary = Body.kit_file()["palette"]
		var hair: = [int(pal["from1"][0]), int(pal["from2"][0])]
		var hsl: Array = kit["hsl"]
		var pos: Array = kit["pos"]
		var lab: Array = kit["label"]
		var faces: = []
		for f in hsl.size():
			if int(hsl[f]) in hair:
				faces.append(f)
		if not faces.is_empty():
			var top: = INF
			var low: = - INF
			for f in faces:
				for v in 3:
					top = minf(top, float(pos[(f * 3 + v) * 3 + 1]))
					low = maxf(low, float(pos[(f * 3 + v) * 3 + 1]))
			var P: = []
			var L: = []
			var huv: = []
			var ccol: = []
			var colors: = []
			for f in faces:
				var shade: = 1.0 if int(hsl[f]) == hair[0] else 0.8
				for v in 3:
					var i: int = f * 3 + v
					P.append_array([float(pos[i * 3]), float(pos[i * 3 + 1]), float(pos[i * 3 + 2])])
					L.append(int(lab[i]))
					huv.append_array([clampf((float(pos[i * 3 + 1]) - top) / maxf(low - top, 1.0), 0.0, 1.0), shade])
					ccol.append_array([0.35, 0.2, 0.09])
				colors.append_array([0.35, 0.2, 0.09])
			out = {"lib": "anims/human", "faces": faces.size(), "rs": [0.0078125, 0.0078125, 0.0078125], "pos": P, "label": L, 
				"colors": colors, "hair": "kit", "ccol": ccol, "huv": huv}
	_kit_hair[hid] = out
	return out




const FX: = {"": 0, "split": 1, "ombre": 2, "inferno": 3, "frost": 4, "storm": 5, "galaxy": 6, "spirit": 7}
const FX_NODE: = "HairFx"
const NO_COLOUR: = Vector3(-1.0, -1.0, -1.0)
const SECOND: = Vector3(0.13, 0.36, 0.82)





static func fx_of(asset: String) -> Array:
	if not asset.begins_with("hairfx:"):
		return [0, NO_COLOUR, SECOND, NO_COLOUR]
	var mode: = int(FX.get(asset.get_slice(":", 1), 0))
	var cols: = asset.get_slice(":", 2).split(",", false) if asset.get_slice_count(":") > 2 else PackedStringArray()
	var a: = NO_COLOUR
	var b: = SECOND
	if mode >= int(FX["inferno"]):
		var tint: = _vec(Color.html("#" + cols[0])) if cols.size() >= 1 and cols[0].is_valid_html_color() else NO_COLOUR
		return [mode, a, b, tint]
	if cols.size() == 1 and cols[0].is_valid_html_color():
		b = _vec(Color.html("#" + cols[0]))
	elif cols.size() >= 2 and cols[0].is_valid_html_color() and cols[1].is_valid_html_color():
		a = _vec(Color.html("#" + cols[0]))
		b = _vec(Color.html("#" + cols[1]))
	return [mode, a, b, NO_COLOUR]


static func _vec(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)



static func _centre(mesh: Mesh) -> Vector3:
	if not mesh.has_meta("hair_centre"):
		var box: = AABB()
		var first: = true
		for s in mesh.get_surface_count():
			for v in (mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				box = AABB(v, Vector3.ZERO) if first else box.expand(v)
				first = false
		mesh.set_meta("hair_centre", box.get_center())
	return mesh.get_meta("hair_centre")




static func tips(mesh: Mesh) -> PackedVector3Array:
	if not mesh.has_meta("hair_tips"):
		var hair: Array = []
		var most: = 0.0
		for s in mesh.get_surface_count():
			var arr: = mesh.surface_get_arrays(s)
			if arr[Mesh.ARRAY_TEX_UV2] == null:
				continue
			var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for i in v.size():
				if uv2[i].y >= 0.0:
					hair.append([uv2[i].x, v[i]])
					most = maxf(most, uv2[i].x)
		var all: = PackedVector3Array()
		var seen: = {}
		for h in hair:
			if float(h[0]) >= minf(0.8, most * 0.8) and not seen.has(h[1]):
				seen[h[1]] = true
				all.append(h[1])
		var out: = PackedVector3Array()
		var step: = maxi(1, all.size() / 24)
		for i in range(0, all.size(), step):
			out.append(all[i])
		mesh.set_meta("hair_tips", out)
	return mesh.get_meta("hair_tips")



const KEEP: = ["anim_tex", "anim_tiles", "anim_pages", "anim_paged", "rs", "pose_a", "pose_b", "pose_buffer", "pose_slot", "legs_a", "upper_shift", "cape_a", "cape_fix", "tint", "hit_flash", "pull", "stow", "stow_slot", "stow_xf", "hair_col"]


static func _set_shader(mat: ShaderMaterial, sh: Shader) -> void :
	if mat.shader == sh:
		return
	var kept: = {}
	for k in KEEP:
		var v = mat.get_shader_parameter(k)
		if v != null:
			kept[k] = v
	mat.shader = sh
	for k in kept:
		mat.set_shader_parameter(k, kept[k])


static var _see_through: Shader





static func shader(see_through: = false) -> Shader:
	if (_see_through if see_through else _shader) == null:
		var code: String = WebColour.code_of(Body._shader())
		code = code.replace("varying vec3 objp;", "varying vec3 objp;\n" + HAIR_UNIFORMS)
		code = code.replace("if (recolor) {", "if (false) {")
		code = code.replace("int slot = int(UV.x + 0.5);", "int slot = int(UV.x + 0.5);\n" + HAIR_SWAY)
		code = code.substr(0, code.find("void fragment()")) + HAIR_FRAGMENT
		if see_through:
			code = code.replace("render_mode cull_disabled;", "render_mode cull_disabled, blend_mix, depth_draw_opaque;").replace("//ALPHA", "ALPHA = a;")
		var sh: = Shader.new()
		WebColour.set_code(sh, code)
		if see_through:
			_see_through = sh
		else:
			_shader = sh
	return _see_through if see_through else _shader


const HAIR_UNIFORMS: = "uniform vec3 hair_col = vec3(0.35, 0.2, 0.09);      // the player's hair colour (as the face colours: the game's, gamma)\r\nuniform int fx_mode = 0;                            // the hair effect: hair_style.gd FX\r\nuniform vec3 fx_a = vec3(-1.0);                     // its first colour (negative: hair_col) and its second\r\nuniform vec3 fx_b = vec3(0.13, 0.36, 0.82);\r\nuniform vec3 fx_centre = vec3(0.0, -186.0, -4.0);   // the middle of the hair (the cache's units)\r\nuniform vec3 fx_tint = vec3(-1.0);                  // a one-colour effect's picked colour (negative: its own look)\r\nvec3 fx_retint(vec3 v, vec3 t) {                    // v in t's hue at v's brightness\r\n\tfloat l = dot(v, vec3(0.299, 0.587, 0.114));\r\n\treturn t * (l / max(dot(t, vec3(0.299, 0.587, 0.114)), 0.08));\r\n}\r\nfloat fx_hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }\r\nfloat fx_noise(vec3 x) {\r\n\tvec3 i = floor(x);\r\n\tvec3 f = fract(x);\r\n\tf = f * f * (3.0 - 2.0 * f);\r\n\treturn mix(mix(mix(fx_hash(i), fx_hash(i + vec3(1, 0, 0)), f.x), mix(fx_hash(i + vec3(0, 1, 0)), fx_hash(i + vec3(1, 1, 0)), f.x), f.y),\r\n\t\tmix(mix(fx_hash(i + vec3(0, 0, 1)), fx_hash(i + vec3(1, 0, 1)), f.x), mix(fx_hash(i + vec3(0, 1, 1)), fx_hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);\r\n}"



















const HAIR_SWAY: = "\tif ((fx_mode == 3 || fx_mode == 7) && UV2.y >= 0.0) {\r\n\t\tfloat tp = UV2.x * UV2.x;\r\n\t\tfloat sd = fx_hash(floor(VERTEX * 0.25) + 0.5);\r\n\t\tif (fx_mode == 3) {\r\n\t\t\tVERTEX.y -= (sin(TIME * 9.0 + sd * 20.0 + VERTEX.x * 0.47) * 0.5 + 0.5) * 1.4 * tp;\r\n\t\t} else {\r\n\t\t\tVERTEX.x += sin(TIME * 2.2 - VERTEX.y * 0.28 + sd * 5.0) * 1.4 * tp;\r\n\t\t\tVERTEX.z += cos(TIME * 1.9 - VERTEX.y * 0.23) * 0.96 * tp;\r\n\t\t}\r\n\t}\r\n"












const HAIR_FRAGMENT: = "void fragment() {\r\n\tvec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));\r\n\tif (dot(n, VIEW) < 0.0) { n = -n; }\r\n\tNORMAL = n;\r\n\tfloat tip = UV2.x;\r\n\tfloat shade = UV2.y;\r\n\tbool hair = shade >= 0.0;\r\n\tvec3 vo = vec3(objp.x, -objp.y, -objp.z) / 64.0;\r\n\tvec3 o = vo - vec3(fx_centre.x, -fx_centre.y, -fx_centre.z) / 64.0;\r\n\tvec3 ca = fx_a.x >= 0.0 ? fx_a : hair_col;\r\n\tvec3 hc = ca;\r\n\tif (fx_mode == 1) {\r\n\t\tfloat e = vo.x + (fx_noise(vec3(vo.y * 40.0, vo.z * 40.0, 1.0)) - 0.5) * 0.014;\r\n\t\thc = e > 0.0 ? ca : fx_b;\r\n\t} else if (fx_mode == 2) {\r\n\t\thc = mix(ca, fx_b, smoothstep(0.32, 0.92, tip));\r\n\t}\r\n\tvec3 c = hair ? hc * shade : COLOR.rgb;\r\n\tvec3 glow = vec3(0.0);\r\n\tfloat fres = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.5);\r\n\tfloat a = 1.0;\r\n\tfloat sd = fx_hash(floor(objp * 0.25) + 0.5);\r\n\tif (hair && fx_mode == 3) {                        // inferno: burning from root to tip\r\n\t\tfloat n1 = fx_noise(vec3(vo.x * 26.0 + sd * 3.0, vo.y * 20.0 - TIME * 4.0, vo.z * 26.0));\r\n\t\tfloat n2 = fx_noise(vec3(vo.x * 60.0, vo.y * 50.0 - TIME * 7.0, vo.z * 60.0));\r\n\t\tfloat h = clamp(tip * 0.75 + n1 * 0.5 + n2 * 0.15 - 0.2 + o.y * 1.6, 0.0, 1.0);\r\n\t\tvec3 f = mix(vec3(0.32, 0.02, 0.01), vec3(1.0, 0.32, 0.04), smoothstep(0.05, 0.55, h));\r\n\t\tf = mix(f, vec3(1.0, 0.86, 0.42), smoothstep(0.62, 0.98, h));\r\n\t\tc = f * 0.35;\r\n\t\tglow = pow(f, vec3(2.2)) * 2.2 + fres * vec3(1.0, 0.4, 0.1) * 0.5;\r\n\t} else if (hair && fx_mode == 4) {                 // frost: ice, glints and white tips\r\n\t\tvec3 ice = mix(vec3(0.2, 0.46, 0.78), vec3(0.72, 0.92, 1.0), clamp((shade - 0.65) * 1.4 + o.y * 1.5, 0.0, 1.0));\r\n\t\tc = mix(ice, vec3(0.95, 0.99, 1.0), smoothstep(0.7, 1.0, tip) * 0.55);\r\n\t\tfloat g = fx_hash(floor(vo * 55.0));\r\n\t\tglow = fres * vec3(0.75, 0.95, 1.0) * 0.45 + step(0.94, g) * (0.6 + 0.6 * sin(TIME * 4.0 + g * 40.0)) * vec3(1.2);\r\n\t} else if (hair && fx_mode == 5) {                 // storm: dark hair, lightning veins\r\n\t\tc = mix(vec3(0.05, 0.06, 0.18), vec3(0.17, 0.21, 0.46), clamp(shade - 0.6, 0.0, 1.0));\r\n\t\tfloat nv = fx_noise(vec3(vo.x * 30.0, vo.y * 20.0 - TIME * 2.5, vo.z * 30.0) + sd);\r\n\t\tfloat vein = 1.0 - smoothstep(0.0, 0.06, abs(nv - 0.5));\r\n\t\tfloat surge = 0.35 + 0.65 * pow(abs(sin(TIME * 1.6 + sd)), 10.0) + step(0.86, fx_hash(vec3(floor(TIME * 9.0), sd, 1.0)));\r\n\t\tglow = vec3(0.45, 0.82, 1.0) * vein * surge * 2.0 + vec3(0.3, 0.6, 1.0) * smoothstep(0.75, 1.0, tip) * surge * 0.6 + fres * vec3(0.2, 0.4, 1.0) * 0.4;\r\n\t} else if (hair && fx_mode == 6) {                 // galaxy: a window into space (screen space: the stars stay as the head turns)\r\n\t\tvec2 sp = FRAGCOORD.xy;\r\n\t\tfloat neb = fx_noise(vec3(sp * 0.007, TIME * 0.06));\r\n\t\tfloat neb2 = fx_noise(vec3(sp * 0.016 + 7.0, TIME * 0.04));\r\n\t\tvec3 sky = mix(vec3(0.03, 0.02, 0.1), vec3(0.34, 0.07, 0.46), smoothstep(0.35, 0.8, neb));\r\n\t\tsky = mix(sky, vec3(0.1, 0.28, 0.6), smoothstep(0.55, 0.9, neb2) * 0.7);\r\n\t\tfloat st = fx_hash(vec3(floor(sp / 3.5), 3.0));\r\n\t\tc = sky * 0.6;\r\n\t\tglow = pow(sky, vec3(2.2)) * 0.8 + step(0.975, st) * (0.55 + 0.45 * sin(TIME * 3.0 + st * 90.0)) * vec3(1.6, 1.5, 1.6) + fres * vec3(0.55, 0.3, 1.0) * 0.7;\r\n\t} else if (hair && fx_mode == 7) {                 // spirit: see-through ghost hair, brighter at the edges and tips\r\n\t\tfloat b = 0.5 + 0.5 * sin(vo.y * 70.0 + TIME * 4.0);\r\n\t\tc = mix(vec3(0.16, 0.75, 0.72), vec3(0.75, 1.0, 0.95), clamp(tip + fres * 0.6, 0.0, 1.0)) + b * 0.08;\r\n\t\tglow = pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(2.2)) * 0.6;\r\n\t\ta = clamp(0.42 + 0.4 * fres + 0.12 * b, 0.0, 1.0) * (1.0 - smoothstep(0.75, 1.0, tip) * 0.55);\r\n\t}\r\n\tif (hair && fx_mode >= 3 && fx_tint.x >= 0.0) {     // (the picked colour: the effect's colours and glow in its hue)\r\n\t\tc = fx_retint(c, fx_tint);\r\n\t\tglow = fx_retint(glow, pow(fx_tint, vec3(2.2)));\r\n\t}\r\n\tALBEDO = pow(clamp(c, vec3(0.0), vec3(1.0)), vec3(2.2));\r\n\tEMISSION = glow + hit_flash;\r\n\tALBEDO = mix(ALBEDO, pow(tint.rgb, vec3(2.2)), tint.a);\r\n\tROUGHNESS = 1.0;\r\n\t//ALPHA\r\n}\r\n"




































































static func material(tex: Texture2D, rs: Vector3) -> ShaderMaterial:
	var m: = ShaderMaterial.new()
	m.shader = shader()
	Body.bind_anim(m, tex)
	m.set_shader_parameter("rs", rs)
	return m
