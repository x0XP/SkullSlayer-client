@tool
extends RefCounted






const PORTAL_SHADER: = "\r\nshader_type spatial;\r\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;\r\nuniform vec3 colour : source_color = vec3(0.83, 0.23, 0.26);\r\nuniform float halo = 1.35;\r\nuniform float spin = 0.55;\r\n\r\nfloat hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }\r\nfloat noise(vec2 p) {\r\n\tvec2 i = floor(p);\r\n\tvec2 f = fract(p);\r\n\tvec2 u = f * f * (3.0 - 2.0 * f);\r\n\treturn mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);\r\n}\r\nfloat fbm(vec2 p) {\r\n\tfloat v = 0.0;\r\n\tfloat a = 0.5;\r\n\tfor (int i = 0; i < 4; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; }\r\n\treturn v;\r\n}\r\n\r\nvoid fragment() {\r\n\tvec2 p = (UV * 2.0 - 1.0) * halo;\r\n\tfloat r = length(p);\r\n\t// the swirl: the further in, the more it has turned, and it keeps turning\r\n\tfloat turn = TIME * spin + (1.0 - clamp(r, 0.0, 1.0)) * 4.5;\r\n\tvec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;\r\n\tfloat wisps = fbm(q * 2.4 + vec2(TIME * 0.15, -TIME * 0.1));\r\n\tfloat arms = 0.5 + 0.5 * sin(atan(q.y, q.x) * 3.0 + r * 9.0 - TIME * 2.2);\r\n\tfloat body = smoothstep(0.25, 0.85, wisps * 0.75 + arms * 0.45);\r\n\tvec3 deep = colour * colour * 0.25;\r\n\tvec3 hot = mix(colour, vec3(1.0), 0.45);\r\n\tvec3 c = mix(deep, colour * 1.5, body * body);\r\n\tc += hot * 1.6 * exp(-r * r * 26.0) * (0.85 + 0.15 * sin(TIME * 5.0));                // the core\r\n\tfloat flick = 0.8 + 0.2 * sin(TIME * 7.0 + atan(p.y, p.x) * 5.0);\r\n\tc += hot * 1.8 * smoothstep(0.86, 0.97, r) * (1.0 - smoothstep(0.97, 1.04, r)) * flick;  // the rim\r\n\tfloat inside = 1.0 - smoothstep(0.98, 1.04, r);\r\n\tfloat glow = exp(-max(r - 1.0, 0.0) * 7.0) * (1.0 - inside) * 0.55;                     // the halo\r\n\tALBEDO = c * inside + colour * 1.4 * glow;\r\n\tALPHA = clamp(inside * 0.94 + glow, 0.0, 1.0) * (1.0 - smoothstep(halo * 0.92, halo, r));\r\n}\r\n"











































const POOL_SHADER: = "\r\nshader_type spatial;\r\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;\r\nuniform vec3 colour : source_color = vec3(0.83, 0.23, 0.26);\r\n\r\nvoid fragment() {\r\n\tvec2 p = UV * 2.0 - 1.0;\r\n\tfloat r = length(p);\r\n\tfloat pulse = 0.8 + 0.2 * sin(TIME * 2.3);\r\n\tALBEDO = colour * 0.9 * pulse * pow(max(1.0 - r, 0.0), 1.6);\r\n}\r\n"












const HALO: = 1.35



static func portal(centre: Vector3, r: float, yaw: float, colour: Color) -> Node3D:
	var root: = Node3D.new()
	root.position = centre
	root.rotation.y = yaw
	var sh: = Shader.new()
	sh.code = PORTAL_SHADER
	var m: = ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("colour", colour)
	m.set_shader_parameter("halo", HALO)
	var face: = MeshInstance3D.new()
	var q: = QuadMesh.new()
	q.size = Vector2(2.0 * r * HALO, 2.0 * r * HALO)
	face.mesh = q
	face.material_override = m
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(face)

	var ps: = Shader.new()
	ps.code = POOL_SHADER
	var pm: = ShaderMaterial.new()
	pm.shader = ps
	pm.set_shader_parameter("colour", colour)
	var pool: = MeshInstance3D.new()
	var pq: = PlaneMesh.new()
	pq.size = Vector2(r * 3.2, r * 2.4)
	pool.mesh = pq
	pool.material_override = pm
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.position = Vector3(0, - r + 0.06, 0)
	root.add_child(pool)

	var sparks: = CPUParticles3D.new()
	sparks.amount = int(28 * r)
	sparks.lifetime = 1.4
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	sparks.emission_ring_axis = Vector3(0, 0, 1)
	sparks.emission_ring_radius = r * 1.02
	sparks.emission_ring_inner_radius = r * 0.85
	sparks.emission_ring_height = 0.2
	sparks.gravity = Vector3.ZERO
	sparks.radial_accel_min = - r * 1.6
	sparks.radial_accel_max = - r * 1.1
	sparks.tangential_accel_min = r * 1.2
	sparks.tangential_accel_max = r * 1.8
	sparks.scale_amount_min = 0.6
	sparks.scale_amount_max = 1.2
	sparks.local_coords = true
	var grad: = Gradient.new()
	grad.set_color(0, Color(colour.r, colour.g, colour.b, 0.0))
	grad.add_point(0.25, Color(1.0, 1.0, 1.0, 1.0).lerp(colour, 0.3))
	grad.set_color(grad.get_point_count() - 1, Color(colour.r, colour.g, colour.b, 0.0))
	sparks.color_ramp = grad
	sparks.mesh = _mote(0.09 * r / 2.7, colour)
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sparks)

	var embers: = CPUParticles3D.new()
	embers.amount = int(10 * r)
	embers.lifetime = 2.6
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(r * 0.8, 0.1, 0.3)
	embers.position = Vector3(0, - r * 0.85, 0)
	embers.direction = Vector3(0, 1, 0)
	embers.spread = 18.0
	embers.initial_velocity_min = 0.5
	embers.initial_velocity_max = 1.1
	embers.gravity = Vector3(0, 0.15, 0)
	embers.color_ramp = grad
	embers.mesh = _mote(0.06 * r / 2.7, colour)
	embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(embers)
	return root




static func _mote(size: float, colour: Color, add: = true) -> QuadMesh:
	var q: = QuadMesh.new()
	q.size = Vector2(size, size)
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _dot_texture()
	m.albedo_color = Color(2.2, 2.2, 2.2)
	q.material = m
	return q


static var _dot: ImageTexture
static var _leaf: ImageTexture


static func _dot_texture() -> ImageTexture:
	if _dot != null:
		return _dot
	var img: = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var d: = Vector2(x - 7.5, y - 7.5).length() / 7.5
			var a: = clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	_dot = ImageTexture.create_from_image(img)
	return _dot





static func falling_leaves(top: Vector3, half: Vector2, ground: float, amount: int, wind: = Vector3.ZERO) -> CPUParticles3D:
	var p: = CPUParticles3D.new()
	p.position = top
	p.amount = amount
	var drop: = maxf(top.y - ground, 1.0)
	var speed: = 1.0 if wind == Vector3.ZERO else 0.55
	p.lifetime = drop / speed
	p.preprocess = p.lifetime
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(half.x, 0.6, half.y)
	var v: = Vector3(0.25, -1.0, 0.1) * speed if wind == Vector3.ZERO else wind + Vector3(0.0, - speed, 0.0)
	p.direction = v.normalized()
	p.spread = 22.0 if wind == Vector3.ZERO else 38.0
	p.initial_velocity_min = v.length() * 0.6
	p.initial_velocity_max = v.length() * 1.25
	p.gravity = Vector3(0.05, 0.0, 0.03)
	p.angular_velocity_min = -220.0
	p.angular_velocity_max = 220.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	var cols: = Gradient.new()
	cols.set_color(0, Color.html("7A1824"))
	cols.add_point(0.25, Color.html("B43424"))
	cols.add_point(0.45, Color.html("DC5A26"))
	cols.add_point(0.65, Color.html("F08A30"))
	cols.add_point(0.85, Color.html("F8B040"))
	cols.set_color(cols.get_point_count() - 1, Color.html("FFC860"))
	p.color_initial_ramp = cols
	var fade: = Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.0))
	fade.add_point(0.04, Color(1, 1, 1, 1.0))
	fade.add_point(0.9, Color(1, 1, 1, 1.0))
	fade.set_color(fade.get_point_count() - 1, Color(1, 1, 1, 0.0))
	p.color_ramp = fade
	var q: = QuadMesh.new()
	q.size = Vector2(0.32, 0.22)
	var m: = StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _leaf_texture()
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p



static func _leaf_texture() -> ImageTexture:
	if _leaf != null:
		return _leaf
	var w: = 24
	var h: = 16
	var img: = Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var u: = (x + 0.5) / w * 2.0 - 1.0
			var v: = (y + 0.5) / h * 2.0 - 1.0
			var width: = (1.0 - u * u) * (1.0 - 0.35 * u)
			var inside: = absf(v) < width
			var shade: = 1.0 if absf(v) > 0.12 else 0.72
			img.set_pixel(x, y, Color(shade, shade, shade, 1.0 if inside else 0.0))
	_leaf = ImageTexture.create_from_image(img)
	return _leaf





static func campfire(base: Vector3, r: float, h: float, small: = false, tint: = Color.WHITE, lite: = false) -> Node3D:
	var root: = Node3D.new()
	root.name = "Campfire"
	root.position = base

	var flames: = CPUParticles3D.new()
	flames.amount = int(clampf(48.0 * r, 36.0, 120.0))
	if lite:
		flames.amount = int(flames.amount * 0.6)
	if small:
		flames.amount = 18
	flames.preprocess = 1.0
	flames.lifetime = 0.9
	flames.randomness = 0.4
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flames.emission_sphere_radius = r * 0.55
	flames.position = Vector3(0, h * 0.06, 0)
	flames.direction = Vector3(0, 1, 0)
	flames.spread = 12.0
	flames.initial_velocity_min = h * 1.1
	flames.initial_velocity_max = h * 1.8
	flames.gravity = Vector3(0, h * 0.6, 0)
	flames.damping_min = h * 0.6
	flames.damping_max = h * 1.2
	flames.radial_accel_min = - r * 0.9
	flames.radial_accel_max = - r * 0.4
	flames.angle_min = -12.0
	flames.angle_max = 12.0
	flames.scale_amount_min = 0.7
	flames.scale_amount_max = 1.25
	var fs: = Curve.new()
	fs.add_point(Vector2(0.0, 0.55))
	fs.add_point(Vector2(0.25, 1.0))
	fs.add_point(Vector2(1.0, 0.15))
	flames.scale_amount_curve = fs
	var fg: = Gradient.new()
	fg.set_color(0, Color(1.0, 0.95, 0.75, 0.0))
	fg.add_point(0.08, Color(1.0, 0.85, 0.45, 0.6))
	fg.add_point(0.3, Color(1.0, 0.5, 0.1, 0.6))
	fg.add_point(0.65, Color(0.9, 0.22, 0.03, 0.4))
	fg.set_color(fg.get_point_count() - 1, Color(0.35, 0.05, 0.0, 0.0))
	flames.color_ramp = fg
	if tint.b > tint.r or tint.g > tint.r:
		for i in fg.get_point_count():
			var c: = fg.get_color(i)
			fg.set_color(i, Color(tint.r, tint.g, tint.b, c.a))
	flames.mesh = _flame_quad(Vector2(r * 0.9, h * 0.5))
	flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(flames)
	if small:
		return root

	var bed: = CPUParticles3D.new()
	bed.amount = 14
	bed.lifetime = 1.6
	bed.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bed.emission_sphere_radius = r * 0.6
	bed.direction = Vector3(0, 1, 0)
	bed.spread = 30.0
	bed.initial_velocity_min = 0.05
	bed.initial_velocity_max = 0.2
	bed.gravity = Vector3.ZERO
	var bg: = Gradient.new()
	bg.set_color(0, Color(1.0, 0.45, 0.08, 0.0))
	bg.add_point(0.3, Color(1.0, 0.42, 0.06, 0.55))
	bg.set_color(bg.get_point_count() - 1, Color(0.6, 0.1, 0.0, 0.0))
	bed.color_ramp = bg
	bed.mesh = _mote(r * 0.9, Color(1.0, 0.45, 0.1))
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if lite:
		bed.amount = 7
	root.add_child(bed)
	root.add_child(_sparks(r, h, int(clampf(14.0 * r, 10.0, 40.0)) / (2 if lite else 1), _mote(0.06, Color(1.0, 0.7, 0.3))))
	root.add_child(_smoke(r, h, 6 if lite else 12))
	return root



static func _sparks(r: float, h: float, amount: int, mote: QuadMesh) -> CPUParticles3D:
	var sparks: = CPUParticles3D.new()
	sparks.amount = amount
	sparks.lifetime = 2.2
	sparks.randomness = 0.6
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = r * 0.4
	sparks.position = Vector3(0, h * 0.3, 0)
	sparks.direction = Vector3(0, 1, 0)
	sparks.spread = 28.0
	sparks.initial_velocity_min = h * 0.8
	sparks.initial_velocity_max = h * 1.8
	sparks.damping_min = h * 0.5
	sparks.damping_max = h * 0.9
	sparks.gravity = Vector3(0.25, 0.3, 0.1)
	var sg: = Gradient.new()
	sg.set_color(0, Color(1.0, 0.9, 0.5, 1.0))
	sg.add_point(0.5, Color(1.0, 0.55, 0.15, 0.9))
	sg.set_color(sg.get_point_count() - 1, Color(0.8, 0.2, 0.0, 0.0))
	sparks.color_ramp = sg
	sparks.mesh = mote
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return sparks



static func _smoke(r: float, h: float, amount: int, thick: = 1.0) -> CPUParticles3D:
	var smoke: = CPUParticles3D.new()
	smoke.amount = amount
	smoke.lifetime = 4.0
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = r * 0.3
	smoke.position = Vector3(0, h * 0.85, 0)
	smoke.direction = Vector3(0, 1, 0)
	smoke.spread = 10.0
	smoke.initial_velocity_min = 0.5
	smoke.initial_velocity_max = 0.8
	smoke.gravity = Vector3(0.3, 0.1, 0.12)
	smoke.angle_min = -180.0
	smoke.angle_max = 180.0
	var ss: = Curve.new()
	ss.add_point(Vector2(0.0, 0.4))
	ss.add_point(Vector2(1.0, 1.6))
	smoke.scale_amount_curve = ss
	var smg: = Gradient.new()
	smg.set_color(0, Color(0.2, 0.18, 0.17, 0.0))
	smg.add_point(0.2, Color(0.22, 0.2, 0.19, 0.22 * thick))
	smg.set_color(smg.get_point_count() - 1, Color(0.3, 0.29, 0.28, 0.0))
	smoke.color_ramp = smg
	var sq: = QuadMesh.new()
	sq.size = Vector2(r * 1.1, r * 1.1) * sqrt(thick)
	var sm: = StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.vertex_color_use_as_albedo = true
	sm.albedo_texture = _dot_texture()
	sq.material = sm
	smoke.mesh = sq
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return smoke







static func great_fire(base: Vector3, r: float, h: float) -> Node3D:
	var root: = Node3D.new()
	root.name = "GreatFire"
	root.position = base
	if _flame_shader == null:
		_flame_shader = Shader.new()
		_flame_shader.code = FLAME_SHADER
	for i in GREAT_FIRE.size():
		var t: Array = GREAT_FIRE[i]
		var m: = ShaderMaterial.new()
		m.shader = _flame_shader
		m.set_shader_parameter("seed", 0.5 + i * 1.37)
		m.set_shader_parameter("lean", float(t[4]))
		m.set_shader_parameter("room", FLAME_ROOM)
		var q: = QuadMesh.new()
		q.size = Vector2(r * float(t[2]) * FLAME_ROOM.x, h * float(t[3]) * FLAME_ROOM.y)
		q.center_offset = Vector3(0, q.size.y * 0.5, 0)
		var card: = MeshInstance3D.new()
		card.mesh = q
		card.material_override = m
		card.position = Vector3(r * float(t[0]), 0, r * float(t[1]))
		card.extra_cull_margin = maxf(q.size.x, q.size.y)
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(card)

	var glow: = CPUParticles3D.new()
	glow.amount = 5
	glow.lifetime = 1.8
	glow.preprocess = 1.8
	glow.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	glow.emission_sphere_radius = r * 0.25
	glow.position = Vector3(0, h * 0.4, 0)
	glow.gravity = Vector3.ZERO
	var gg: = Gradient.new()
	gg.set_color(0, Color(1.0, 0.5, 0.12, 0.0))
	gg.add_point(0.5, Color(1.0, 0.48, 0.1, 0.16))
	gg.set_color(gg.get_point_count() - 1, Color(1.0, 0.4, 0.08, 0.0))
	glow.color_ramp = gg
	glow.mesh = _mote(r * 5.0, Color(1.0, 0.5, 0.12))
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(glow)
	root.add_child(_sparks(r, h, 64, _mote(0.095, Color(1.0, 0.55, 0.15), false)))
	var crackle: = _sparks(r, h * 1.25, 26, _mote(0.07, Color(1.0, 0.7, 0.25), false))
	crackle.lifetime = 1.4
	crackle.explosiveness = 0.75
	crackle.spread = 60.0
	crackle.gravity = Vector3(0.25, -1.6, 0.1)
	root.add_child(crackle)
	var smoke: = _smoke(r, h * 1.05, 30, 2.0)
	smoke.lifetime = 5.5
	smoke.initial_velocity_max = 1.1
	root.add_child(smoke)
	return root


static var _flame_shader: Shader

const GREAT_FIRE: = [[0.0, 0.0, 1.15, 1.0, 0.03], [0.5, 0.05, 0.7, 0.66, 0.16], [0.14, 0.5, 0.62, 0.44, 0.05], 
	[-0.42, 0.3, 0.68, 0.6, -0.12], [-0.4, -0.3, 0.66, 0.74, -0.14], [0.16, -0.5, 0.6, 0.56, 0.1]]
const FLAME_ROOM: = Vector2(1.7, 1.5)



const FLAME_SHADER: = "\r\nshader_type spatial;\r\nrender_mode unshaded, cull_disabled, shadows_disabled;\r\nuniform float seed = 0.0;\r\nuniform float lean = 0.0;\r\nuniform vec2 room = vec2(1.7, 1.5);\r\nuniform vec3 c_edge : source_color = vec3(0.80, 0.20, 0.04);\r\nuniform vec3 c_body : source_color = vec3(0.95, 0.42, 0.05);\r\nuniform vec3 c_glow : source_color = vec3(1.0, 0.67, 0.12);\r\nuniform vec3 c_heart : source_color = vec3(1.0, 0.89, 0.48);\r\n\r\nfloat hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }\r\nfloat noise(vec2 p) {\r\n\tvec2 i = floor(p);\r\n\tvec2 f = fract(p);\r\n\tvec2 u = f * f * (3.0 - 2.0 * f);\r\n\treturn mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);\r\n}\r\n\r\n// 1 inside a tongue `w` wide and `h` tall standing on (0, 0): round at the foot, its sides waving more the higher, a point that curls\r\nfloat tongue(vec2 p, float w, float h, float ph) {\r\n\tfloat t = p.y / h;\r\n\tfloat prof = pow(max(sin(3.14159 * min(1.0, 0.12 + t * 0.88)), 0.0), 0.9) * (1.0 - 0.32 * t);\r\n\tfloat mid = lean * t * t + (sin(t * 7.0 - ph) * 0.16 + sin(t * 13.0 - 2.0 * ph + 1.3) * 0.07) * w * t;\r\n\treturn step(0.0, t) * step(t, 1.0) * step(abs(p.x - mid), prof * w * 0.5);\r\n}\r\n\r\nvoid vertex() {\r\n\tMODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0), MODEL_MATRIX[3]);\r\n\tMODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);\r\n}\r\n\r\nvoid fragment() {\r\n\tvec2 p = vec2((UV.x - 0.5) * room.x, (1.0 - UV.y) * room.y);\r\n\tfloat ph = TIME * 5.8 + seed * 1.7;\r\n\tfloat beat = 1.0 + 0.10 * sin(ph * 0.9 + seed * 2.1) + 0.05 * sin(ph * 1.7 + seed);\r\n\t// the air's own unrest, rising: the sway is not a clean wave\r\n\tp.x += (noise(vec2(p.x * 3.0 + seed * 7.0, p.y * 4.0 - TIME * 2.4)) - 0.5) * 0.24 * p.y;\r\n\tfloat k0 = tongue(p, 1.0, beat, ph);\r\n\tfloat k1 = tongue(p, 0.72, 0.76 * beat, ph + 0.8);\r\n\tfloat k2 = tongue(p, 0.48, 0.53 * beat, ph + 1.6);\r\n\tfloat k3 = tongue(p, 0.27, 0.31 * beat, ph + 2.4);\r\n\t// two licks torn off the point, shrinking as they rise\r\n\tfloat a1 = fract(TIME * 1.25 + seed * 0.37);\r\n\tfloat a2 = fract(TIME * 1.25 + seed * 0.37 + 0.5);\r\n\tfloat s1 = 1.0 - 0.85 * a1;\r\n\tfloat s2 = 1.0 - 0.85 * a2;\r\n\tfloat l1 = tongue(p - vec2(lean + 0.22 * sin(seed * 5.0), beat * (0.66 + 0.5 * a1)), 0.2 * s1, 0.24 * s1, ph * 2.0);\r\n\tfloat l2 = tongue(p - vec2(lean - 0.2 * sin(seed * 3.0), beat * (0.66 + 0.5 * a2)), 0.17 * s2, 0.2 * s2, ph * 2.0 + 2.0);\r\n\tif (max(max(max(k0, k1), max(k2, k3)), max(l1, l2)) < 0.5) {\r\n\t\tdiscard;\r\n\t}\r\n\tvec3 c = mix(c_body, c_edge, k0);\r\n\tc = mix(c, c_body, k1);\r\n\tc = mix(c, c_glow, k2);\r\n\tc = mix(c, c_heart, k3);\r\n\tALBEDO = c * (1.15 + 0.35 * k2 + 0.3 * k3);          // (the heart a little over white: it blooms)\r\n}\r\n"





























































static func _flame_quad(size: Vector2) -> QuadMesh:
	var q: = QuadMesh.new()
	q.size = size
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _flame_texture()
	m.albedo_color = Color(1.1, 1.1, 1.1)
	q.material = m
	return q


static var _flame: ImageTexture



static func _flame_texture() -> ImageTexture:
	if _flame != null:
		return _flame
	var w: = 32
	var hh: = 64
	var img: = Image.create(w, hh, false, Image.FORMAT_RGBA8)
	for y in hh:
		var v: = float(y) / (hh - 1)
		var half: = 0.5 * pow(clampf(v * 1.15, 0.0, 1.0), 0.75) * (1.0 - pow(maxf(v - 0.82, 0.0) / 0.18, 2.0) * 0.6)
		for x in w:
			var u: = absf(float(x) / (w - 1) - 0.5)
			var a: = 0.0
			if half > 0.001:
				a = clampf(1.0 - u / half, 0.0, 1.0)
			a = a * a * clampf(v * 1.6, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_flame = ImageTexture.create_from_image(img)
	return _flame
