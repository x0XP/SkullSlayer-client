extends RefCounted



const MOD: = "mod_loot_beams"
const LIST_KEY: = "lb_items"
const UNTRADEABLE_KEY: = "lb_untradeable"
const TIER_KEYS: = ["lb_green", "lb_blue", "lb_purple", "lb_orange"]

const TIERS: = [
	[10000, Color(0.3, 1.0, 0.35), 2.1, 1.3, 24], 
	[50000, Color(0.22, 0.58, 1.0), 3.0, 1.6, 33], 
	[250000, Color(0.76, 0.28, 1.0), 4.2, 1.9, 42], 
	[1000000, Color(1.0, 0.6, 0.1), 5.6, 2.4, 51], 
	[-1, Color(0.95, 0.95, 0.55), 3.0, 1.6, 33], 
	[-1, Color(1.0, 0.85, 0.1), 9.0, 2.6, 40], 
]
const SPECIAL: = 4
const MARK: = 5


const JUNK: = {
	7818: true, 7824: true, 7827: true, 7830: true, 7833: true, 7836: true, 7857: true, 7860: true, 
	7863: true, 7878: true, 7884: true, 7887: true, 7899: true, 7911: true, 7914: true, 
	685: true, 686: true, 687: true, 688: true, 697: true, 6721: true, 
	956: true, 966: true, 409: true, 2146: true, 2311: true, 
}
const VALUE_TIERS: = 4
const RADIUS: = 0.22
const GRID: = 6

const SHAFT: = "\r\nshader_type spatial;\r\nrender_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;\r\nuniform vec3 col;\r\nuniform float height = 3.0;\r\nvarying float h;\r\nvoid vertex() { h = VERTEX.y / height + 0.5; }\r\nvoid fragment() {\r\n\tfloat rim = pow(abs(dot(NORMAL, VIEW)), 2.0);\r\n\tfloat fade = pow(1.0 - h, 1.6) * smoothstep(0.0, 0.03, h);\r\n\tfloat s = 0.55 + 0.45 * sin(UV.x * 40.0) * sin(h * height * 3.0 - TIME * 2.5);\r\n\tALBEDO = col;\r\n\tALPHA = clamp(rim * fade * 0.5 * s, 0.0, 1.0);\r\n}\r\n"















static var _shared: = {}



static func tier_of(value: int) -> int:
	for t in range(VALUE_TIERS - 1, -1, -1):
		if value >= int(TIERS[t][0]):
			return t
	return -1



static func is_junk(item: int, first_option: String) -> bool:
	return first_option == "Bury" or JUNK.has(item)



static func parse_list(text: String) -> Dictionary:
	var out: = {}
	for part in text.split(","):
		var n: = part.strip_edges().to_lower()
		if n != "":
			out[n] = true
	return out



static func build(tier: int, east: float, north: float, height_at: Callable) -> Node3D:
	var s: = _parts(tier)
	var def: Array = TIERS[tier]
	var beam: = Node3D.new()
	beam.name = "beam"
	var shaft: = MeshInstance3D.new()
	shaft.mesh = s["shaft"]
	shaft.material_override = s["shaft_mat"]
	shaft.position.y = float(def[2]) * 0.5
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.add_child(shaft)
	var glow: = MeshInstance3D.new()
	glow.mesh = _glow_mesh(float(def[3]), east, north, height_at)
	glow.material_override = s["glow_mat"]
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.add_child(glow)
	var sparks: = CPUParticles3D.new()
	sparks.mesh = s["spark"]
	sparks.amount = int(def[4])
	sparks.lifetime = 2.2

	sparks.preprocess = 0.0
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = RADIUS
	sparks.direction = Vector3.UP
	sparks.spread = 4.0
	sparks.gravity = Vector3.ZERO
	sparks.initial_velocity_min = float(def[2]) / 3.0
	sparks.initial_velocity_max = float(def[2]) / 2.2
	sparks.color = (def[1] as Color).lerp(Color.WHITE, 0.35)
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.add_child(sparks)
	return beam


static func _parts(tier: int) -> Dictionary:
	if _shared.has(tier):
		return _shared[tier]
	var def: Array = TIERS[tier]
	var c: Color = def[1]
	var cyl: = CylinderMesh.new()
	cyl.top_radius = RADIUS
	cyl.bottom_radius = RADIUS
	cyl.height = def[2]
	cyl.radial_segments = 16
	cyl.rings = 1
	cyl.cap_top = false
	cyl.cap_bottom = false
	if not _shared.has("shader"):
		var shader: = Shader.new()
		shader.code = SHAFT
		_shared["shader"] = shader
		_shared["soft"] = _soft_texture()
	var shaft_mat: = ShaderMaterial.new()
	shaft_mat.shader = _shared["shader"]
	shaft_mat.set_shader_parameter("col", Vector3(c.r, c.g, c.b))
	shaft_mat.set_shader_parameter("height", float(def[2]))
	var glow_mat: = _additive(Color(c, 0.4))
	var spark_mat: = _additive(Color.WHITE)
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spark_mat.vertex_color_use_as_albedo = true
	var spark: = QuadMesh.new()
	spark.size = Vector2(0.07, 0.07)
	spark.material = spark_mat
	_shared[tier] = {"shaft": cyl, "shaft_mat": shaft_mat, "glow_mat": glow_mat, "spark": spark}
	return _shared[tier]


static func _additive(c: Color) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = _shared["soft"]
	m.albedo_color = c
	return m


static func _soft_texture() -> GradientTexture2D:
	var g: = Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	var t: = GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t



static func _glow_mesh(size: float, east: float, north: float, height_at: Callable) -> ArrayMesh:
	var y0: float = height_at.call(east, north)
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in GRID + 1:
		for i in GRID + 1:
			var u: = float(i) / GRID
			var v: = float(j) / GRID
			var px: = (u - 0.5) * size
			var pz: = (v - 0.5) * size
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3(px, float(height_at.call(east + px, north - pz)) - y0 + 0.05, pz))
	var row: = GRID + 1
	for j in GRID:
		for i in GRID:
			var a: = j * row + i
			for k in [a, a + 1, a + row, a + row, a + 1, a + row + 1]:
				st.add_index(k)
	return st.commit()
