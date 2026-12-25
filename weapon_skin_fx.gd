extends Node3D











const HAND_LABEL: = 50
const FAR: = 20.0
const GRIP: = Vector3(-29.0, -96.0, 0.0)

const HOT: = Color(1.0, 0.45, 0.08)
const RED: = Color(0.92, 0.1, 0.03)
const CRIMSON: = Color(0.42, 0.02, 0.02)

var mi: MeshInstance3D
var character: Node3D
var _blade_from: = Vector3.ZERO
var _blade_to: = Vector3.ZERO
var _flames: GPUParticles3D
var _embers: GPUParticles3D
var _smoke: GPUParticles3D
var _light: OmniLight3D
var _level: = -1

const RETRY_MS: = 2000
static var _images: = {}
static var _retry: = {}





static func _image_of(tex: Texture2D) -> Image:
	if _images.has(tex):
		return _images[tex]
	if Time.get_ticks_msec() < int(_retry.get(tex, 0)):
		return null
	var img: = tex.get_image()
	if img == null or img.is_empty():
		_retry[tex] = Time.get_ticks_msec() + RETRY_MS
		return null
	_images[tex] = img
	_retry.erase(tex)
	return img


static var _soft_tex: Texture2D



static func _soft() -> Texture2D:
	if _soft_tex == null:
		var g: = Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0.0)])
		var t: = GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		_soft_tex = t
	return _soft_tex


func setup(model: MeshInstance3D, owner_character: Node3D) -> void :
	mi = model
	character = owner_character
	_find_blade()
	_embers = _emitter(20, 0.9, 0.025, 0.25, 0.7, 0.6, [[0.0, HOT], [0.35, RED], [0.75, CRIMSON]], 1.0)
	_flames = _emitter(12, 0.32, 0.09, 0.05, 0.25, 1.4, [[0.0, Color(1.0, 0.9, 0.6)], [0.2, HOT], [0.5, RED], [0.8, CRIMSON]], 0.0)
	_smoke = _emitter(3, 1.1, 0.22, 0.05, 0.15, 0.5, [[0.0, Color(0.12, 0.05, 0.05, 0.5)], [0.6, Color(0.08, 0.06, 0.06, 0.3)]], 0.0, false)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.18, 0.06)
	_light.light_energy = 0.7
	_light.omni_range = 1.6
	_light.shadow_enabled = false
	add_child(_light)



func _find_blade() -> void :
	var v: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var z1: = -1000000000.0
	for p in v:
		z1 = maxf(z1, p.z)
	var z0: = GRIP.z + (z1 - GRIP.z) * 0.22
	var a: = Vector3.ZERO
	var na: = 0
	var b: = Vector3.ZERO
	var nb: = 0
	for p in v:
		if p.z >= z0 and p.z < z0 + 8.0:
			a += p
			na += 1
		elif p.z > z1 - 8.0:
			b += p
			nb += 1
	_blade_from = a / maxf(na, 1) if na > 0 else GRIP + Vector3(0, 0, 15)
	_blade_to = b / maxf(nb, 1) if nb > 0 else GRIP + Vector3(0, 0, 65)


func _emitter(amount: int, life: float, size: float, v_min: float, v_max: float, rise: float, stops: Array, spread_box: float, additive: = true) -> GPUParticles3D:
	var p: = GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-4, -3, -4), Vector3(8, 7, 8))
	var pm: = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.02, 0.02, 0.3)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 30.0 + spread_box * 40.0
	pm.initial_velocity_min = v_min
	pm.initial_velocity_max = v_max
	pm.gravity = Vector3(0, rise, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	var grad: = Gradient.new()
	grad.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offs: = PackedFloat32Array()
	var cols: = PackedColorArray()
	for s in stops:
		offs.append(float(s[0]))
		cols.append(s[1])
	grad.offsets = offs
	grad.colors = cols
	var ramp: = GradientTexture1D.new()
	ramp.gradient = grad
	pm.color_ramp = ramp
	var fade: = Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(0.7, 0.8))
	fade.add_point(Vector2(1, 0))
	var fade_tex: = CurveTexture.new()
	fade_tex.curve = fade
	pm.scale_curve = fade_tex
	p.process_material = pm
	var quad: = QuadMesh.new()
	quad.size = Vector2(size, size * (1.6 if additive and size > 0.05 else 1.0))
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_texture = _soft()
	mat.albedo_color = Color(1.6, 1.3, 1.1) if additive else Color(1, 1, 1)
	quad.material = mat
	p.draw_pass_1 = quad
	add_child(p)
	return p



func _quality() -> int:
	var scene: = get_tree().current_scene if is_inside_tree() else null
	var gfx = scene.get("gfx") if scene != null else null
	return int(gfx.quality) if gfx != null else 2


func _process(_delta: float) -> void :
	if mi == null or not is_instance_valid(mi) or character == null:
		return
	var shown: = mi.is_visible_in_tree()
	var cam: = get_viewport().get_camera_3d()
	var far: = cam != null and cam.global_position.distance_to(mi.global_position) > FAR
	var level: = -1 if ( not shown or far) else _quality()
	if level != _level:
		_level = level
		_embers.emitting = level >= 0
		_embers.amount_ratio = 0.35 if level == 0 else 1.0
		_flames.emitting = level >= 1
		_smoke.emitting = level >= 2
		_light.visible = level >= 2
	if level < 0:
		return
	var m: = _hand_matrix()
	var a: = _world(m, _blade_from)
	var b: = _world(m, _blade_to)
	var along: = b - a
	if along.length() < 0.01:
		return
	var basis: = Basis.looking_at(along.normalized(), Vector3.UP if absf(along.normalized().y) < 0.95 else Vector3.RIGHT)
	var mid: = Transform3D(basis, (a + b) * 0.5)
	for p in [_flames, _embers, _smoke]:
		(p as GPUParticles3D).global_transform = mid
		((p as GPUParticles3D).process_material as ParticleProcessMaterial).emission_box_extents = Vector3(0.02, 0.02, along.length() * 0.5)
	_light.global_position = _world(m, GRIP + Vector3(0, 0, 10))



func _world(m: Array, p: Vector3) -> Vector3:
	var q: = p
	if not m.is_empty():
		q = Vector3(m[0].dot(Vector4(p.x, p.y, p.z, 1)), m[1].dot(Vector4(p.x, p.y, p.z, 1)), m[2].dot(Vector4(p.x, p.y, p.z, 1)))
	var mat: = mi.get_active_material(0) as ShaderMaterial
	var rs: Vector3 = mat.get_shader_parameter("rs") if mat != null else Vector3(0.0078125, 0.0078125, 0.0078125)
	return mi.global_transform * (Vector3(q.x, - q.y, - q.z) * rs)



func _hand_matrix() -> Array:
	var pa: Vector4 = character.get("_pose_a") if character.get("_pose_a") != null else Vector4.ZERO
	var pb: Vector4 = character.get("_pose_b") if character.get("_pose_b") != null else Vector4.ZERO
	if pa.w + pb.w <= 0.001:
		return []
	var lib: Dictionary = character.get("lib")
	if lib == null or lib.is_empty() or not lib.has("tex"):
		return []
	if lib.has("pager"):
		var r: = _paged_rows(lib, int(lib["slots"].get(HAND_LABEL, 0)), pa, pb)
		return [r[0], r[1], r[2]]
	var tex: Texture2D = lib["tex"]
	var img: Image = _image_of(tex)
	if img == null:
		return []
	var slot: = int(lib["slots"].get(HAND_LABEL, 0))
	var tiles: = int(tex.get_meta("tiles", 1))
	var out: = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	for pose in [pa, pb]:
		if pose.w <= 0.0:
			continue
		var r0: = _rows(img, slot, int(pose.x), tiles)
		var r1: = _rows(img, slot, int(pose.y), tiles)
		for k in 3:
			out[k] += r0[k].lerp(r1[k], pose.z) * pose.w
	return out




static func label_transform(ch: Object, label: int) -> Transform3D:
	var pa: Vector4 = ch.get("_pose_a") if ch.get("_pose_a") != null else Vector4.ZERO
	var pb: Vector4 = ch.get("_pose_b") if ch.get("_pose_b") != null else Vector4.ZERO
	if pa.w + pb.w <= 0.001:
		return Transform3D.IDENTITY
	var lib: Dictionary = ch.get("lib")
	if lib == null or not lib.has("tex"):
		return Transform3D.IDENTITY
	if lib.has("pager"):
		var q: = _paged_rows(lib, int(lib["slots"].get(label, 0)), pa, pb)
		return Transform3D(Basis(Vector3(q[0].x, q[1].x, q[2].x), Vector3(q[0].y, q[1].y, q[2].y), Vector3(q[0].z, q[1].z, q[2].z)), Vector3(q[0].w, q[1].w, q[2].w))
	var tex: Texture2D = lib["tex"]
	var img: Image = _image_of(tex)
	if img == null:
		return Transform3D.IDENTITY
	var slot: = int(lib["slots"].get(label, 0))
	var tiles: = int(tex.get_meta("tiles", 1))
	var r0: = Vector4.ZERO
	var r1: = Vector4.ZERO
	var r2: = Vector4.ZERO
	for k in 2:
		var pose: = pa if k == 0 else pb
		if pose.w <= 0.0:
			continue
		var h: = img.get_height()
		var tw: = img.get_width() / tiles
		var f0: = int(pose.x)
		var f1: = int(pose.y)
		var x0: = slot * 3 + (f0 / h) * tw
		var x1: = slot * 3 + (f1 / h) * tw
		var y0: = f0 - (f0 / h) * h
		var y1: = f1 - (f1 / h) * h
		r0 += _px(img, x0, y0).lerp(_px(img, x1, y1), pose.z) * pose.w
		r1 += _px(img, x0 + 1, y0).lerp(_px(img, x1 + 1, y1), pose.z) * pose.w
		r2 += _px(img, x0 + 2, y0).lerp(_px(img, x1 + 2, y1), pose.z) * pose.w
	return Transform3D(Basis(Vector3(r0.x, r1.x, r2.x), Vector3(r0.y, r1.y, r2.y), Vector3(r0.z, r1.z, r2.z)), Vector3(r0.w, r1.w, r2.w))



static func _paged_rows(lib: Dictionary, slot: int, pa: Vector4, pb: Vector4) -> Array:
	var out: = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	for pose in [pa, pb]:
		if pose.w <= 0.0:
			continue
		var r0: Array = lib["pager"].frame_rows(slot, int(pose.x))
		var r1: Array = lib["pager"].frame_rows(slot, int(pose.y))
		for k in 3:
			out[k] += (r0[k] as Vector4).lerp(r1[k], pose.z) * pose.w
	return out


static func _px(img: Image, x: int, y: int) -> Vector4:
	var c: = img.get_pixel(x, y)
	return Vector4(c.r, c.g, c.b, c.a)


static func _rows(img: Image, slot: int, frame: int, tiles: int) -> Array:
	var h: = img.get_height()
	var tile: = frame / h
	var x: = slot * 3 + tile * (img.get_width() / tiles)
	var y: = frame - tile * h
	var out: = []
	for k in 3:
		var c: = img.get_pixel(x + k, y)
		out.append(Vector4(c.r, c.g, c.b, c.a))
	return out




const ARC_SHADER: = "\r\nshader_type spatial;\r\nrender_mode unshaded, cull_disabled, blend_add, depth_draw_never;\r\nuniform float sweep = 0.0;          // how far the white-hot leading edge has gone (0..1 along the arc)\r\nuniform float burn = 0.0;           // the burn-away (0 whole .. 1 gone), cut by the noise\r\nuniform float flare = 1.0;          // the combo finisher burns brighter\r\nfloat h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }\r\nfloat noise(vec2 p) {\r\n\tvec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);\r\n\treturn mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);\r\n}\r\nvoid fragment() {\r\n\tfloat t = UV.x;                  // along the arc\r\n\tfloat r = UV.y;                  // 0 the outer edge .. 1 the inner\r\n\tfloat n = noise(vec2(t * 9.0 - TIME * 4.0, r * 3.0 + TIME * 1.7)) * 0.6 + noise(vec2(t * 21.0 + TIME * 2.0, r * 7.0)) * 0.4;\r\n\tif (t > sweep || n < burn) { discard; }\r\n\tfloat edge = smoothstep(0.14, 0.0, sweep - t);\r\n\tfloat heat = (1.0 - r) * 0.55 + n * 0.45 + edge * 0.8;\r\n\tvec3 c = heat > 1.05 ? vec3(1.0, 0.95, 0.8) : (heat > 0.75 ? vec3(1.0, 0.45, 0.08) : (heat > 0.45 ? vec3(0.92, 0.1, 0.03) : vec3(0.42, 0.02, 0.02)));\r\n\tALBEDO = c * 1.8 * flare;\r\n}\r\n"





















static var _arc_shader: Shader





static func infernal_arc(parent: Node3D, yaw: float, reach: = 1.6, arc: = 1.92, step: = 0, delay: = 0.0, seconds: = 0.16, offset: = 0.0) -> void :
	if _arc_shader == null:
		_arc_shader = Shader.new()
		_arc_shader.code = ARC_SHADER
	var thrust: = arc < 1.3
	var big: = step == 2
	var mat: = ShaderMaterial.new()
	mat.shader = _arc_shader
	mat.set_shader_parameter("flare", 1.5 if big else 1.0)
	var mi: = MeshInstance3D.new()
	mi.mesh = _streak_mesh(reach * (1.1 if big else 1.0), offset) if thrust else _crescent_mesh(reach * (1.1 if big else 1.0), arc)
	mi.material_override = mat
	mi.position = Vector3(0, 0.12, 0) if thrust else Vector3(sin(yaw) * offset, 0.12, cos(yaw) * offset)
	mi.rotation.y = yaw
	mi.visible = false
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	parent.set_meta("skin_arc_yaw", yaw)
	seconds = maxf(seconds, 0.05)
	var tw: = mi.create_tween()
	tw.tween_interval(maxf(delay, 0.001))
	tw.tween_callback( func():
		mi.visible = true
		_embers_along(parent, yaw, reach, arc, offset, thrust, big)
		if big:
			_scorch_ring(parent, reach))
	tw.tween_method( func(v): mat.set_shader_parameter("sweep", v), 0.0, 1.0, seconds * 0.6)
	tw.tween_method( func(v): mat.set_shader_parameter("burn", v), 0.0, 1.0, seconds * 0.9)
	tw.tween_callback(mi.queue_free)



static func _crescent_mesh(reach: float, arc: float) -> ArrayMesh:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps: = 24
	var pts: = []
	for i in steps + 1:
		var t: = float(i) / steps
		var a: = (t - 0.5) * arc
		var thick: = sin(t * PI)
		var dir: = Vector3(sin(a), 0, cos(a))
		pts.append([dir * reach, dir * lerpf(reach, reach * 0.62, thick), t])
	for i in steps:
		var p0: Array = pts[i]
		var p1: Array = pts[i + 1]
		for v in [[p0[0], p0[2], 0.0], [p0[1], p0[2], 1.0], [p1[0], p1[2], 0.0], [p0[1], p0[2], 1.0], [p1[1], p1[2], 1.0], [p1[0], p1[2], 0.0]]:
			st.set_uv(Vector2(v[1], v[2]))
			st.add_vertex(v[0])
	return st.commit()



static func _streak_mesh(reach: float, offset: float) -> ArrayMesh:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps: = 12
	for i in steps:
		var t0: = float(i) / steps
		var t1: = float(i + 1) / steps
		var w0: = 0.16 * sin(t0 * PI * 0.9 + 0.15)
		var w1: = 0.16 * sin(t1 * PI * 0.9 + 0.15)
		var z0: = lerpf(offset * 0.5, reach, t0)
		var z1: = lerpf(offset * 0.5, reach, t1)
		for v in [[Vector3( - w0, 0, z0), t0, 0.0], [Vector3(w0, 0, z0), t0, 1.0], [Vector3( - w1, 0, z1), t1, 0.0], 
				[Vector3(w0, 0, z0), t0, 1.0], [Vector3(w1, 0, z1), t1, 1.0], [Vector3( - w1, 0, z1), t1, 0.0]]:
			st.set_uv(Vector2(v[1], v[2]))
			st.add_vertex(v[0])
	return st.commit()



static func _burst(parent: Node, points: PackedVector3Array, dirs: PackedVector3Array, amount: int, life: float, size: float, speed: float, 
		stops: Array, additive: = true) -> void :
	var p: = CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_DIRECTED_POINTS if dirs.size() == points.size() and dirs.size() > 0 else CPUParticles3D.EMISSION_SHAPE_POINTS
	p.emission_points = points
	if dirs.size() == points.size():
		p.emission_normals = dirs
	p.direction = Vector3(0, 1, 0)
	p.spread = 35.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, 0.6 if additive else 0.3, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	var grad: = Gradient.new()
	grad.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offs: = PackedFloat32Array()
	var cols: = PackedColorArray()
	for s in stops:
		offs.append(float(s[0]))
		cols.append(s[1])
	grad.offsets = offs
	grad.colors = cols
	p.color_ramp = grad
	var quad: = QuadMesh.new()
	quad.size = Vector2(size, size)
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_texture = _soft()
	quad.material = mat
	p.mesh = quad
	parent.add_child(p)
	p.global_position = Vector3.ZERO
	p.global_rotation = Vector3.ZERO
	p.emitting = true
	p.finished.connect(p.queue_free)


static func _embers_along(parent: Node3D, yaw: float, reach: float, arc: float, offset: float, thrust: bool, big: bool) -> void :
	yaw += parent.global_rotation.y
	var pts: = PackedVector3Array()
	var dirs: = PackedVector3Array()
	var base: = parent.global_position + Vector3(sin(yaw) * offset, 0.5, cos(yaw) * offset)
	var n: = 10 if big else 6
	for i in n:
		var t: = float(i) / maxf(n - 1, 1)
		if thrust:
			var d: = Vector3(sin(yaw), 0, cos(yaw))
			pts.append(parent.global_position + Vector3(0, 0.5, 0) + d * lerpf(offset * 0.5, reach, t))
			dirs.append((d + Vector3(0, 0.6, 0)).normalized())
		else:
			var a: = yaw + (t - 0.5) * arc
			var d: = Vector3(sin(a), 0, cos(a))
			pts.append(base + d * reach * 0.85)
			dirs.append((d.cross(Vector3.UP) + Vector3(0, 0.5, 0) + d * 0.5).normalized())
	_burst(parent, pts, dirs, 18 if big else 10, 0.55, 0.035, 2.2, [[0.0, HOT], [0.4, RED], [0.75, CRIMSON]])



static func _scorch_ring(parent: Node3D, reach: float) -> void :
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(RED.r, RED.g, RED.b, 0.55)
	var ring: = MeshInstance3D.new()
	ring.mesh = _crescent_mesh(reach * 0.7, TAU)
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ring)
	ring.global_position = parent.global_position + Vector3(0, 0.08, 0)
	var tw: = ring.create_tween()
	tw.tween_property(ring, "scale", Vector3(1.25, 1, 1.25), 0.5)
	tw.parallel().tween_property(mat, "albedo_color", Color(CRIMSON.r, CRIMSON.g, CRIMSON.b, 0.0), 0.5)
	tw.tween_callback(ring.queue_free)



static func hit(parent: Node3D, at: Vector3, dmg: int) -> void :
	var p: = PackedVector3Array([at])
	if dmg <= 0:
		_burst(parent, p, PackedVector3Array(), 6, 0.7, 0.22, 0.6, [[0.0, Color(0.15, 0.08, 0.07, 0.6)], [0.5, Color(0.1, 0.08, 0.08, 0.35)]], false)
		return
	_burst(parent, p, PackedVector3Array(), 12, 0.35, 0.16, 1.4, [[0.0, Color(1.0, 0.9, 0.6)], [0.2, HOT], [0.5, RED], [0.8, CRIMSON]])
	_burst(parent, p, PackedVector3Array(), 10, 0.6, 0.03, 3.0, [[0.0, HOT], [0.5, RED]])
	var light: = OmniLight3D.new()
	light.light_color = Color(1.0, 0.12, 0.04)
	light.light_energy = 2.5
	light.omni_range = 2.2
	light.shadow_enabled = false
	parent.add_child(light)
	light.global_position = at
	var tw: = light.create_tween()
	tw.tween_property(light, "light_energy", 0.0, 0.2)
	tw.tween_callback(light.queue_free)



static func skin_of(node: Object) -> String:
	if node == null:
		return ""
	var ch: Object = node if node.has_method("weapon_skin") else node.get("character")
	return str(ch.weapon_skin()) if ch != null and ch.has_method("weapon_skin") else ""
