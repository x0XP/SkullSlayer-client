extends RefCounted












const CODE: = "\r\nshader_type canvas_item;\r\n\r\nuniform bool soft = false;\r\nvarying vec4 v_col;\r\n\r\nvoid vertex() {\r\n\tv_col = COLOR;\r\n}\r\n\r\nbool whole_px(vec2 d) {   // drawn at a whole number of screen pixels per texture pixel (x1, x2 ...): hard pixels are even there\r\n\tvec2 m = 1.0 / max(d, vec2(1e-5));\r\n\treturn max(d.x, d.y) < 1.01 && abs(m.x - round(m.x)) < 0.03 && abs(m.y - round(m.y)) < 0.03;\r\n}\r\n\r\nvoid fragment() {\r\n\tivec2 sz = textureSize(TEXTURE, 0);\r\n\tvec2 shrink = fwidth(UV * vec2(sz));\r\n\tif (!soft && whole_px(shrink)) {   // (hard pixels only at a whole scale; in between, and shrunk under x1, the evened strokes below)\r\n\t\tCOLOR = texelFetch(TEXTURE, clamp(ivec2(floor(UV * vec2(sz))), ivec2(0), sz - ivec2(1)), 0) * v_col;\r\n\t} else {\r\n\tvec2 p = UV * vec2(sz);\r\n\tvec2 seam = floor(p + 0.5);\r\n\tvec2 d = max(fwidth(p), vec2(1e-5));\r\n\tp = seam + clamp((p - seam) / d, -0.5, 0.5) - 0.5;\r\n\tivec2 i = ivec2(floor(p));\r\n\tvec2 f = p - floor(p);\r\n\tivec2 hi = sz - ivec2(1);\r\n\tvec4 a = texelFetch(TEXTURE, clamp(i, ivec2(0), hi), 0);\r\n\tvec4 b = texelFetch(TEXTURE, clamp(i + ivec2(1, 0), ivec2(0), hi), 0);\r\n\tvec4 c = texelFetch(TEXTURE, clamp(i + ivec2(0, 1), ivec2(0), hi), 0);\r\n\tvec4 e = texelFetch(TEXTURE, clamp(i + ivec2(1, 1), ivec2(0), hi), 0);\r\n\tCOLOR = mix(mix(a, b, f.x), mix(c, e, f.x), f.y) * v_col;\r\n\t}\r\n}\r\n"









































const CODE_TEXT: = "\r\nshader_type canvas_item;\r\n\r\nvarying vec4 v_col;\r\n\r\nvoid vertex() {\r\n\tv_col = COLOR;\r\n}\r\n\r\nuniform bool soft = false;\r\n\r\nbool whole_px(vec2 d) {   // drawn at a whole number of screen pixels per texture pixel (x1, x2 ...): hard pixels are even there\r\n\tvec2 m = 1.0 / max(d, vec2(1e-5));\r\n\treturn max(d.x, d.y) < 1.01 && abs(m.x - round(m.x)) < 0.03 && abs(m.y - round(m.y)) < 0.03;\r\n}\r\n\r\nbool glyph(vec4 t) {\r\n\treturn t.a < 0.004 || (t.a > 0.996 && min(t.r, min(t.g, t.b)) > 0.996);\r\n}\r\n\r\nvoid fragment() {\r\n\tvec4 plain = texture(TEXTURE, UV);\r\n\tivec2 sz = textureSize(TEXTURE, 0);\r\n\tvec2 p = UV * vec2(sz);\r\n\tvec2 seam = floor(p + 0.5);\r\n\tvec2 d = max(fwidth(p), vec2(1e-5));\r\n\tvec2 q = seam + clamp((p - seam) / d, -0.5, 0.5) - 0.5;\r\n\tivec2 i = ivec2(floor(q));\r\n\tvec2 f = q - floor(q);\r\n\tivec2 hi = sz - ivec2(1);\r\n\tvec4 a = texelFetch(TEXTURE, clamp(i, ivec2(0), hi), 0);\r\n\tvec4 b = texelFetch(TEXTURE, clamp(i + ivec2(1, 0), ivec2(0), hi), 0);\r\n\tvec4 c = texelFetch(TEXTURE, clamp(i + ivec2(0, 1), ivec2(0), hi), 0);\r\n\tvec4 e = texelFetch(TEXTURE, clamp(i + ivec2(1, 1), ivec2(0), hi), 0);\r\n\tvec4 even = (soft || !whole_px(d)) ? mix(mix(a, b, f.x), mix(c, e, f.x), f.y) : texelFetch(TEXTURE, clamp(ivec2(floor(p)), ivec2(0), hi), 0);   // (Smooth text off: the glyph's own pixels, hard edges)\r\n\tbool is_text = glyph(a)   // (shrunk text too: blended rather than losing whole rows)\r\n\t\t&& glyph(a) && glyph(b) && glyph(c) && glyph(e);\r\n\tCOLOR = (is_text ? even : plain) * v_col;\r\n}\r\n"








































static var _mat: ShaderMaterial
static var _mat_text: ShaderMaterial
static var enabled: = false
static var smooth: = false
static var _tree: SceneTree


static func material() -> ShaderMaterial:
	if _mat == null:
		var sh: = Shader.new()
		sh.code = CODE
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		_mat.set_shader_parameter("soft", smooth)
	return _mat


static func text_material() -> ShaderMaterial:
	if _mat_text == null:
		var sh: = Shader.new()
		sh.code = CODE_TEXT
		_mat_text = ShaderMaterial.new()
		_mat_text.shader = sh
		_mat_text.set_shader_parameter("soft", smooth)
	return _mat_text



static func install(tree: SceneTree) -> void :
	_tree = tree
	enabled = not OS.has_feature("android")
	var cf: = ConfigFile.new()
	if cf.load("user://settings.cfg") == OK:
		set_smooth(bool(cf.get_value("options", "smooth_text", false)))
	if not tree.node_added.is_connected(_apply):
		tree.node_added.connect(_apply)
	set_enabled(enabled)



static func set_smooth(on: bool) -> void :
	smooth = on
	material().set_shader_parameter("soft", on)
	text_material().set_shader_parameter("soft", on)
	var rank: ShaderMaterial = preload("res://rank_fx.gd").material()
	if rank != null:
		rank.set_shader_parameter("soft", on)



static func set_enabled(on: bool) -> void :
	enabled = on and not OS.has_feature("android")
	on = enabled
	if _tree == null:
		return
	for n in _tree.root.find_children("*", "Control", true, false):
		if on:
			_apply(n)
		elif n.material != null and (n.material == _mat or n.material == _mat_text):
			n.material = null


static func _apply(n: Node) -> void :
	if enabled and n is Control and n.material == null and not n.use_parent_material:

		n.material = text_material() if n.has_meta("no_pixel_aa") else material()
