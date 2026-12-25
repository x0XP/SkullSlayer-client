extends RefCounted







const A: = preload("res://world/wb_assets.gd")
const TREE: = "res://assets/original/hub/xmas_tree.glb"
const DECK: = "res://assets/original/hub/xmas_deck.glb"
const HANG: = "res://assets/original/hub/xmas_hang_ancient_tree.glb"


const WRAPS: = {"twisted_tree_2": "res://assets/original/hub/xmas_wrap_twisted_tree_2.glb"}
const WARM: = Color(1.0, 0.74, 0.45)
const SINK: = 0.07
const HALO: = 0.11

static var force: = -1
static var _mats: = {}

const BULB_SHADER: = "\r\nshader_type spatial;\r\nrender_mode unshaded;      // lit from inside: as bright by night as by day, and no snow lies on it\r\nuniform vec3 colour : source_color = vec3(1.0, 0.2, 0.2);\r\nvoid fragment() {\r\n\tfloat tw = 0.85 + 0.15 * sin(TIME * (0.9 + UV.x * 1.3) + UV.x * 40.0);\r\n\tfloat face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);\r\n\t// coloured glass with a filament's glow inside: its own deep colour at the edge, brighter and a little paler only in the middle\r\n\tvec3 deep = colour * colour * 0.9 + colour * 0.1;\r\n\tvec3 hot = mix(colour, vec3(1.0, 0.95, 0.8), 0.3);\r\n\tALBEDO = mix(deep * 0.75, hot * 1.15, pow(face, 2.5)) * tw;\r\n}\r\n"













const HALO_SHADER: = "\r\nshader_type spatial;\r\nrender_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;\r\nuniform vec3 colour : source_color = vec3(1.0, 0.2, 0.2);\r\nuniform float size = 1.0;          // metres across\r\nuniform float strength = 0.5;\r\nuniform sampler2D screen : hint_screen_texture, filter_linear;\r\nvarying float tw;\r\nvoid vertex() {\r\n\ttw = 0.85 + 0.15 * sin(TIME * (0.9 + UV2.x * 1.3) + UV2.x * 40.0);\r\n\tvec4 c = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);\r\n\tc.xy += (UV - 0.5) * size;         // the tiny quad opened up, facing the eye\r\n\tc.z += 0.25;                       // and a little toward it: the glow lies over the needles round the bulb\r\n\tPOSITION = PROJECTION_MATRIX * c;\r\n}\r\nvoid fragment() {\r\n\tfloat d = length(UV - 0.5) * 2.0;\r\n\tfloat a = pow(max(1.0 - d, 0.0), 2.6) + 0.35 * pow(max(1.0 - d * 2.2, 0.0), 2.0);     // a wide soft skirt, a tighter bright heart\r\n\t// a glow shows against the dark: over a bright sky or snow it would only wash the picture out\r\n\tvec3 behind = texture(screen, SCREEN_UV).rgb;\r\n\tfloat bright = dot(behind, vec3(0.3, 0.6, 0.1));\r\n\tfloat dark = 1.0 - smoothstep(0.2, 0.75, bright) * 0.85;\r\n\tvec3 deep = colour * colour * 0.8 + colour * 0.2;      // (the bulb's colour, kept saturated)\r\n\tALBEDO = deep * a * strength * tw * dark;\r\n}\r\n"




























static func on() -> bool:
	if force >= 0:
		return force > 0
	var env: = OS.get_environment("SKULL_XMAS")
	if env == "0" or env == "1":
		return env == "1"
	var d: = Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_system()))
	var m: = int(d["month"])
	var day: = int(d["day"])
	return m == 12 or (m == 11 and day >= 30) or (m == 1 and day <= 6)





static func tiles() -> Dictionary:
	var out: = {}
	if not on() or not FileAccess.file_exists("res://xmas_tiles.txt"):
		return out
	for line in FileAccess.get_file_as_string("res://xmas_tiles.txt").split("""
"""):
		var p: = line.strip_edges().split(" ", false)
		if p.size() >= 4 and p[0] == "tile":
			out[Vector2i(int(p[1]), int(p[2]))] = float(p[4]) if p[3] == "low" and p.size() >= 5 else -1.0
	return out


static func _material(kind: String, colour: Color, size: float, vertex_tint: = false) -> ShaderMaterial:
	var key: = "%s %s %.2f" % [kind, "vertex" if vertex_tint else colour.to_html(false), size]
	if not _mats.has(key):
		var sh: = Shader.new()
		sh.code = BULB_SHADER if kind == "bulb" else HALO_SHADER
		if kind == "halo" and OS.has_feature("web"):

			sh.code = sh.code.replace("shadows_disabled;", "shadows_disabled, fog_disabled;")
		if vertex_tint:
			sh.code = sh.code.replace("uniform vec3 colour : source_color = vec3(1.0, 0.2, 0.2);", "#define colour COLOR.rgb")
		var m: = ShaderMaterial.new()
		m.shader = sh
		if not vertex_tint:
			m.set_shader_parameter("colour", colour)
		if kind == "halo":
			m.set_shader_parameter("size", size)
		_mats[key] = m
	return _mats[key]



static func _scale_under(n: Node3D, root: Node) -> float:
	var s: = 1.0
	var at: Node = n
	while at != null and at is Node3D:
		s *= (at as Node3D).scale.x
		if at == root:
			break
		at = at.get_parent()
	return absf(s)




static func _batch_strand(mi: MeshInstance3D, root: Node) -> void :
	var source: = mi.mesh as ArrayMesh
	if source == null or source.get_surface_count() < 2:
		return
	var kind: = ""
	var colours: = PackedColorArray()
	var builder: = SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in source.get_surface_count():
		var mat: = source.surface_get_material(i) as BaseMaterial3D
		if mat == null or source.surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES:
			return
		var prefix: = mat.resource_name.get_slice("_", 0)
		if prefix not in ["XmasHalo", "XmasBulb"] or (kind != "" and kind != prefix):
			return
		kind = prefix
		var tint: = PackedColorArray()
		tint.resize(source.surface_get_array_len(i))
		tint.fill(mat.albedo_color)
		colours.append_array(tint)
		builder.append_from(source, i, Transform3D.IDENTITY)
	var arrays: = builder.commit_to_arrays()
	if arrays[Mesh.ARRAY_VERTEX].size() != colours.size():
		return
	arrays[Mesh.ARRAY_COLOR] = colours
	var combined: = ArrayMesh.new()
	combined.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var halo: = kind == "XmasHalo"
	var size: = HALO * _scale_under(mi, root) if halo else 0.0
	combined.surface_set_material(0, _material("halo" if halo else "bulb", Color.WHITE, size, true))
	mi.mesh = combined
	mi.set_surface_override_material(0, null)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF




static func dress(root: Node, lamp: = true) -> int:
	var found: = 0
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi: = n as MeshInstance3D
		if mi.mesh == null:
			continue
		var halos: = false
		var before: = found
		for s in mi.mesh.get_surface_count():
			var sm: = mi.mesh.surface_get_material(s)
			if sm == null:
				continue
			var nm: = String(sm.resource_name)
			var colour: Color = (sm as BaseMaterial3D).albedo_color if sm is BaseMaterial3D else Color.WHITE
			if nm.begins_with("XmasBulb_"):
				mi.set_surface_override_material(s, _material("bulb", colour, 0.0))
				found += 1
			elif nm.begins_with("XmasHalo_"):
				mi.set_surface_override_material(s, _material("halo", colour, HALO * _scale_under(mi, root)))
				halos = true
				found += 1
		if halos:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.extra_cull_margin = 2.0
			if lamp:
				var box: = mi.get_aabb()
				var l: = OmniLight3D.new()
				l.light_color = WARM
				l.light_energy = 0.6
				l.omni_range = maxf(box.size.length() * _scale_under(mi, root) * 0.5 + 2.5, 3.5)
				l.omni_attenuation = 1.3
				l.shadow_enabled = false
				l.position = box.get_center() + Vector3(0.0, -0.3, 0.0)
				l.set_meta("web_minor", true)
				mi.get_parent().add_child(l)
				l.scale = Vector3.ONE / maxf(_scale_under(mi.get_parent() as Node3D, root), 0.001)
		if OS.has_feature("web") and found - before > 1:
			_batch_strand(mi, root)
	return found



static func tree() -> Node3D:
	var t: = A.glb_scene(TREE)
	if t == null:
		push_warning("the Christmas tree is missing (%s)" % TREE)
		return null
	t.name = "XmasTree"
	dress(t, false)
	for n in t.find_children("*", "MeshInstance3D", true, false):
		var mi: = n as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var sm: = mi.mesh.surface_get_material(s) as BaseMaterial3D
			if sm != null and String(sm.resource_name) == "star":
				var gold: = sm.duplicate() as BaseMaterial3D
				gold.emission_enabled = true
				gold.emission = Color(1.0, 0.78, 0.25)
				gold.emission_energy_multiplier = 1.1
				mi.set_surface_override_material(s, gold)
	var all: Array = bulbs(t) if _many_lights() else []
	var trunk: = t.find_child("XmasTree", true, false) as Node3D
	var holder: Node3D = t
	if trunk != null and trunk.get_parent() == t:
		var sway: = Node3D.new()
		sway.name = "Sway"
		sway.set_script(preload("res://xmas_sway.gd"))
		sway.position = trunk.position
		t.add_child(sway)
		t.remove_child(trunk)
		trunk.position = Vector3.ZERO
		sway.add_child(trunk)
		holder = sway
	for b in all:
		_lamp(holder, (b[0] as Vector3) - holder.position if holder != t else b[0], _vivid(b[1]), 1.25, 2.8, 1.4)
	return t





const TIERS: = [[3.9, 5.0, 4], [5.8, 4.2, 3], [8.1, 3.3, 3], [10.3, 2.4, 2], [12.5, 1.6, 2]]
const POOLS: = 6
const TINTS: = [Color(1.0, 0.16, 0.12), Color(0.15, 0.4, 1.0), Color(1.0, 0.72, 0.12), Color(0.12, 0.9, 0.3), Color(1.0, 0.45, 0.08)]

static func tree_lights(holder: Node3D, spot: Vector3) -> Array:
	var out: = []
	var k: = 0
	if not _many_lights():
		for ti in TIERS.size():
			var tier: Array = TIERS[ti]
			for i in int(tier[2]):
				var a: = TAU * (float(i) + 0.37 * ti) / float(tier[2])
				out.append(_lamp(holder, spot + Vector3(cos(a) * float(tier[1]), float(tier[0]), sin(a) * float(tier[1])), TINTS[k % TINTS.size()], 1.5, 4.5, 1.6))
				k += 1
	for i in POOLS:
		var a: = TAU * (float(i) + 0.25) / float(POOLS)
		out.append(_lamp(holder, spot + Vector3(cos(a) * 5.8, 1.3, sin(a) * 5.8), TINTS[i % TINTS.size()], 1.2, 6.5, 1.5))
	out.append(_lamp(holder, spot + Vector3(0.0, 3.0, 0.0), WARM, 1.0, 11.0, 1.2, false))
	out.append(_lamp(holder, spot + Vector3(0.0, 15.2, 0.8), Color(1.0, 0.8, 0.3), 1.4, 4.0, 1.4, false))
	return out





static func hang() -> Node3D:
	return _strings(HANG, "XmasHang", 1.7, 10.0)




static func deck() -> Node3D:
	return _strings(DECK, "XmasDeck", 1.0, 4.5)


static func _strings(path: String, node_name: String, energy: float, reach: float) -> Node3D:
	var h: = A.glb_scene(path)
	if h == null:
		push_warning("Christmas lights are missing (%s)" % path)
		return null
	h.name = node_name
	dress(h, not _many_lights())
	if _many_lights():
		for b in bulbs(h):
			_lamp(h, b[0], _vivid(b[1]), energy, reach, 1.0)
	return h



static func _many_lights() -> bool:
	return RenderingServer.get_current_rendering_method() != "gl_compatibility"



static func _vivid(c: Color) -> Color:
	var v: = Color(c.r * c.r, c.g * c.g, c.b * c.b)
	var top: = maxf(maxf(v.r, v.g), maxf(v.b, 0.001))
	return Color(v.r / top, v.g / top, v.b / top)



static func bulbs(root: Node3D) -> Array:
	var out: = []
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi: = n as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf: = mi.transform
		var up: = mi.get_parent()
		while up != null and up != root and up is Node3D:
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		for s in mi.mesh.get_surface_count():
			var sm: = mi.mesh.surface_get_material(s)
			if sm == null or not String(sm.resource_name).begins_with("XmasHalo_"):
				continue
			var colour: Color = (sm as BaseMaterial3D).albedo_color if sm is BaseMaterial3D else Color.WHITE
			var first: = out.size()
			for v in (mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				var at: Vector3 = xf * v
				var new: = true
				for i in range(first, out.size()):
					if (out[i][0] as Vector3).distance_squared_to(at) < 0.01:
						new = false
						break
				if new:
					out.append([at, colour])
	return out



static func _lamp(holder: Node3D, at: Vector3, colour: Color, energy: float, reach: float, falloff: float, minor: = true) -> OmniLight3D:
	var l: = OmniLight3D.new()
	if minor:
		l.set_meta("web_minor", true)
	l.light_color = colour
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = falloff
	l.shadow_enabled = false
	l.position = at
	holder.add_child(l)
	return l
