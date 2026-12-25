extends RefCounted





const SPRAY_NEAR: = 90.0

const WATER_SHADER: = "\r\nshader_type spatial;\r\nrender_mode cull_disabled, depth_draw_never, shadows_disabled;\r\nuniform vec3 deep : source_color = vec3(0.32, 0.52, 0.76);\r\nuniform vec3 foam : source_color = vec3(0.92, 0.96, 1.0);\r\nuniform float top_y = 0.0;               // the lip and the foot of this fall (world height)\r\nuniform float bottom_y = -40.0;\r\n// A fall built for it (art/Skullslayer_Floating_Bastion/build_waterfalls.py): UV.y is the water's travel time in seconds since it left\r\n// the rock, UV.x runs across (0..1 the body, 2..3 a strand in front of it). The streaks then ride the water: over the lip, along\r\n// the arc, stretching as it speeds up. A plain sheet without such UVs keeps the world-space look below.\r\nuniform bool flow_uv = false;\r\nuniform float t_lip = 0.5;               // seconds: where it pours over\r\nuniform float t_end = 4.5;               // seconds: its foot\r\nvarying vec3 wp;\r\nvarying vec2 uv;\r\nfloat h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }\r\nfloat n(vec2 p) {\r\n\tvec2 i = floor(p);\r\n\tvec2 f = fract(p);\r\n\tf = f * f * (3.0 - 2.0 * f);\r\n\treturn mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);\r\n}\r\nvoid vertex() {\r\n\twp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\r\n\tuv = UV;\r\n}\r\nvoid fragment() {\r\n\tfloat across = (wp.x + wp.z) * 5.0;\r\n\tfloat fall = clamp((top_y - wp.y) / max(top_y - bottom_y, 1.0), 0.0, 1.0);    // 0 at the lip, 1 at the foot\r\n\tfloat speed = 2.2 + fall * 4.0;                                                   // (it speeds up as it falls)\r\n\tfloat s1 = n(vec2(across, wp.y * 0.12 + TIME * speed * 0.35));                    // long streaks running down\r\n\tfloat s2 = n(vec2(across * 2.6 + 13.0, wp.y * 0.3 + TIME * speed * 0.6));\r\n\tfloat lip = smoothstep(0.03, 0.0, fall);                                         // white water where it pours over\r\n\tfloat edge = 1.0;                                                                // soft sides (a built fall)\r\n\tfloat strand = 0.0;                                                              // 1 on a strand in front of the body\r\n\tif (flow_uv) {\r\n\t\tstrand = step(1.5, uv.x);\r\n\t\tfloat u = uv.x - strand * 2.0;\r\n\t\tacross = u * 13.0 + strand * 7.3;\r\n\t\tfall = clamp((uv.y - t_lip) / max(t_end - t_lip, 0.1), 0.0, 1.0);\r\n\t\tfloat ride = uv.y - TIME;                                                     // (a pattern fixed to the water as it travels)\r\n\t\ts1 = n(vec2(across, ride * 1.4));\r\n\t\ts2 = n(vec2(across * 2.6 + 13.0, ride * 3.3));\r\n\t\tlip = smoothstep(0.22, 0.0, abs(uv.y - t_lip - 0.08));\r\n\t\tedge = smoothstep(0.0, 0.16, u) * smoothstep(1.0, 0.84, u);\r\n\t}\r\n\tfloat streak = smoothstep(0.35, 0.95, s1 * 0.6 + s2 * 0.4);\r\n\tvec3 c = mix(deep, foam, clamp(streak * 0.5 + lip * 0.7 + fall * 0.1 + strand * 0.35, 0.0, 1.0));\r\n\tALBEDO = c;\r\n\tROUGHNESS = 0.25;\r\n\tSPECULAR = 0.6;\r\n\t// thick at the lip, breaking up into mist lower down (into the void: there is no pool to land in)\r\n\tfloat body = 1.0 - smoothstep(0.55, 1.0, fall);\r\n\tfloat a = clamp((0.42 + streak * 0.38) * body + (1.0 - body) * streak * 0.3, 0.0, 0.85);\r\n\ta = mix(a, streak * 0.75 * (0.35 + 0.65 * body), strand);                        // a strand is broken water: only its streaks\r\n\tALPHA = a * edge;\r\n}\r\n"


























































const MIST_SHADER: = "\r\nshader_type spatial;\r\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;\r\nuniform vec3 col : source_color = vec3(0.93, 0.96, 1.0);\r\nvarying vec3 wp;\r\nfloat h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }\r\nfloat n(vec2 p) {\r\n\tvec2 i = floor(p);\r\n\tvec2 f = fract(p);\r\n\tf = f * f * (3.0 - 2.0 * f);\r\n\treturn mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);\r\n}\r\nvoid vertex() {\r\n\twp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\r\n}\r\nvoid fragment() {\r\n\tfloat m = n(vec2((wp.x + wp.z) * 0.6 + TIME * 0.4, wp.y * 0.5 + TIME * 1.1)) * 0.6 + n(vec2((wp.x - wp.z) * 1.3, wp.y * 1.2 + TIME * 2.0)) * 0.4;\r\n\tALBEDO = col;\r\n\tALPHA = smoothstep(0.45, 0.95, m) * 0.28;\r\n}\r\n"























static func dress(root: Node) -> Array:
	var out: Array = []
	var water: = ShaderMaterial.new()
	var ws: = Shader.new()
	ws.code = WATER_SHADER
	water.shader = ws
	var mist: = ShaderMaterial.new()
	var ms: = Shader.new()
	ms.code = MIST_SHADER
	mist.shader = ms
	for n in root.find_children("Waterfall*", "MeshInstance3D", true, false):
		var mi: = n as MeshInstance3D
		if mi.mesh == null:
			continue
		var box: AABB = mi.global_transform * mi.get_aabb()
		var own: ShaderMaterial = water.duplicate()
		own.set_shader_parameter("top_y", box.end.y)
		own.set_shader_parameter("bottom_y", box.position.y)
		var t_end: = _flow_end(mi.mesh)
		if t_end > 0.0:
			own.set_shader_parameter("flow_uv", true)
			own.set_shader_parameter("t_end", t_end)
		for s in mi.mesh.get_surface_count():
			var sm: = mi.mesh.surface_get_material(s)
			var nm: = String(sm.resource_name) if sm != null else ""
			mi.set_surface_override_material(s, mist if nm.contains("Cloud") else own)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lip: = _spray(mi, box, true)
		var foot: = _spray(mi, box, false)
		out.append([lip, box.get_center() + Vector3(0, box.size.y * 0.5, 0)])
		out.append([foot, box.get_center() - Vector3(0, box.size.y * 0.3, 0)])
	return out



static func _flow_end(mesh: Mesh) -> float:
	var t_end: = 0.0
	for s in mesh.get_surface_count():
		var sm: = mesh.surface_get_material(s)
		if sm != null and String(sm.resource_name).contains("Cloud"):
			continue
		var uvs = mesh.surface_get_arrays(s)[Mesh.ARRAY_TEX_UV]
		if uvs == null:
			continue
		for v in (uvs as PackedVector2Array):
			if v.x < 1.5:
				t_end = maxf(t_end, v.y)
	return t_end if t_end > 1.0 else 0.0




static func _spray(mi: MeshInstance3D, box: AABB, lip: bool) -> CPUParticles3D:
	var c: = CPUParticles3D.new()
	c.local_coords = false
	c.amount = 48 if lip else 36
	c.lifetime = 1.4 if lip else 4.0
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = Vector3(box.size.x * 0.45, 0.4 if lip else box.size.y * 0.15, box.size.z * 0.45)
	c.direction = Vector3(0, -1, 0)
	c.spread = 35.0 if lip else 60.0
	c.initial_velocity_min = 1.0 if lip else 0.3
	c.initial_velocity_max = 3.0 if lip else 1.2
	c.gravity = Vector3(0, -6.0, 0) if lip else Vector3(0, -0.8, 0)
	c.scale_amount_min = 0.4 if lip else 2.0
	c.scale_amount_max = 0.9 if lip else 4.0
	var curve: = Curve.new()
	curve.add_point(Vector2(0.0, 0.5))
	curve.add_point(Vector2(1.0, 1.0))
	c.scale_amount_curve = curve
	var q: = QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var tex: = GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	var tg: = Gradient.new()
	tg.set_color(0, Color(1, 1, 1, 1))
	tg.set_color(1, Color(1, 1, 1, 0))
	tex.gradient = tg
	m.albedo_texture = tex
	q.material = m
	c.mesh = q
	var g: = Gradient.new()
	g.set_color(0, Color(0.95, 0.97, 1.0, 0.55 if lip else 0.35))
	g.set_color(1, Color(0.95, 0.97, 1.0, 0.0))
	c.color_ramp = g
	mi.add_child(c)
	c.global_position = Vector3(box.get_center().x, box.end.y - 0.3, box.get_center().z) if lip else\
	Vector3(box.get_center().x, box.position.y + box.size.y * 0.3, box.get_center().z)
	c.emitting = false
	return c



static func update(sprays: Array, cam: Vector3, quiet: bool) -> void :
	for s in sprays:
		var on: bool = not quiet and (s[1] as Vector3).distance_to(cam) < SPRAY_NEAR
		var p: CPUParticles3D = s[0]
		if p.emitting != on:
			p.emitting = on
