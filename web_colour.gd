extends RefCounted








static var _on: = -1



static func on() -> bool:
	if _on < 0:
		_on = 1 if RenderingServer.get_current_rendering_method() == "gl_compatibility" and not OS.has_feature("android") else 0
	return _on == 1


const HEAD: = "\r\nvec3 web_lin(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); }\r\nvec4 web_lin4(vec4 c) { return vec4(web_lin(c.rgb), c.a); }\r\nvec3 web_srgb(vec3 c) { return max(1.055 * pow(max(c, vec3(0.0)), vec3(0.416666667)) - 0.055, vec3(0.0)); }\r\n"






static func set_code(s: Shader, code: String) -> void :
	if not on():
		s.code = code
		return
	s.set_meta("web_src", code)
	s.code = convert_code(code)



static func code_of(s: Shader) -> String:
	return str(s.get_meta("web_src")) if on() and s.has_meta("web_src") else s.code


static func convert_code(code: String) -> String:
	if not code.contains("shader_type spatial;") or not code.contains("void fragment() {") or code.contains("web_srgb("):
		return code
	var out: = code
	var re: = RegEx.new()

	var samplers: = {}
	re.compile("uniform\\s+sampler2D\\s+(\\w+)\\s*:[^;]*source_color")
	for m in re.search_all(code):
		samplers[m.get_string(1)] = true
	if not samplers.is_empty():
		re.compile("\\(\\s*sampler2D\\s+(\\w+)\\s*,")
		for m in re.search_all(code):
			samplers[m.get_string(1)] = true
	for s in samplers:
		out = _wrap_samples(out, s)

	re.compile("uniform\\s+vec([34])\\s+(\\w+)\\s*:[^;]*source_color[^;]*;")
	for m in re.search_all(code):
		var line: = m.get_string(0)
		var use: = RegEx.create_from_string("\\b%s\\b" % m.get_string(2))
		var at: = out.find(line)
		var rest: = at + line.length()
		var f: = "web_lin" if m.get_string(1) == "3" else "web_lin4"
		out = use.sub(out.substr(0, at), "%s(%s)" % [f, m.get_string(2)], true) + line + use.sub(out.substr(rest), "%s(%s)" % [f, m.get_string(2)], true)

	var start: = out.find("void fragment() {")
	var depth: = 0
	for i in range(out.find("{", start), out.length()):
		if out[i] == "{":
			depth += 1
		elif out[i] == "}":
			depth -= 1
			if depth == 0:
				var body: = out.substr(start, i - start)
				var end: = "\n\tALBEDO = web_srgb(ALBEDO);\n" + ("\tEMISSION = web_srgb(EMISSION);\n" if body.contains("EMISSION") else "")
				out = out.substr(0, i) + end + out.substr(i)
				break

	var mode: = RegEx.create_from_string("render_mode[^;]*;").search(out)
	var head: = mode.get_end() if mode != null else out.find("shader_type spatial;") + "shader_type spatial;".length()
	return out.substr(0, head) + HEAD + out.substr(head)



static func _wrap_samples(code: String, s: String) -> String:
	var re: = RegEx.create_from_string("\\b(texture|textureLod|textureGrad|texelFetch)\\(\\s*%s\\s*," % s)
	var out: = ""
	var from: = 0
	for m in re.search_all(code):
		if m.get_start() < from:
			continue
		var i: = code.find("(", m.get_start())
		var depth: = 0
		while i < code.length():
			if code[i] == "(":
				depth += 1
			elif code[i] == ")":
				depth -= 1
				if depth == 0:
					break
			i += 1
		out += code.substr(from, m.get_start() - from) + "web_lin4(" + code.substr(m.get_start(), i + 1 - m.get_start()) + ")"
		from = i + 1
	return out + code.substr(from)
