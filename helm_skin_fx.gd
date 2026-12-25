extends Node3D














const W: = preload("res://weapon_skin_fx.gd")
const Bundle: = preload("res://asset_bundle.gd")
const FAR: = 20.0






const SKINS: = {
	"dragon": {
		"eyes": [Vector3(-7.0, -184.8, -15.4), Vector3(5.0, -184.8, -15.4)], 
		"eye_size": Vector2(0.072, 0.044), 
		"eye_out": 0.6, 
		"embers": [Vector3(-1.0, -182.0, 4.0), Vector3(22.0, 16.0, 22.0)], 
		"horns": [Vector3(-11.0, -206.0, -3.0), Vector3(9.0, -206.0, -3.0)], 
		"embers_max": 40, 
	}, 
}


const WHITE_HOT: = Color(1.0, 0.78, 0.35)
const HOT: = Color(1.0, 0.45, 0.08)
const ORANGE_RED: = Color(1.0, 0.22, 0.03)
const RED: = Color(0.92, 0.1, 0.03, 0.85)
const CRIMSON: = Color(0.42, 0.02, 0.02, 0.5)

const EYE_SHADER: = "\r\nshader_type spatial;\r\nrender_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;\r\nuniform vec3 head_fwd = vec3(0.0, 0.0, 1.0);    // the helm's front (world): the glow fades out as the eye turns side-on\r\nuniform float seed = 0.0;                       // each player's eyes flicker out of step\r\nuniform float level = 1.0;                      // brightness\r\nuniform float core = 1.0;                       // 1 the small hot core, 0 the soft red halo around it\r\nuniform vec3 eye_color = vec3(1.0, 0.07, 0.02); // the halo's colour (and the core's rim)\r\nuniform vec3 eye_core = vec3(1.0, 0.38, 0.14);  // the core's hot centre\r\nuniform float flicker = 0.14;                   // 0 steady .. 0.4 sputtering\r\nvarying float facing;\r\nvoid vertex() {\r\n\t// a billboard at the node's position; from further away it grows (so the eyes still read at the game camera's distance) and comes a\r\n\t// little towards the camera (so the bigger glow is not cut by the visor round the slit)\r\n\tvec3 to_cam = CAMERA_POSITION_WORLD - NODE_POSITION_WORLD;\r\n\tfloat dist = length(to_cam);\r\n\tVERTEX *= clamp(dist / 2.2, 1.0, 3.2);\r\n\tMODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);\r\n\tMODELVIEW_MATRIX[3].z += clamp((dist - 2.0) * 0.006, 0.0, 0.05);\r\n\tMODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);\r\n\tfacing = clamp(dot(to_cam / max(dist, 0.001), normalize(head_fwd)) * 1.6 + 0.15, 0.0, 1.0);\r\n}\r\nvoid fragment() {\r\n\tvec2 p = (UV - 0.5) * 2.0;\r\n\tfloat d = mix(length(p), abs(p.x) + abs(p.y), 0.55);          // a soft diamond, like the slits\r\n\tfloat flick = 1.0 - flicker + flicker * (0.57 * sin(TIME * 7.3 + seed) + 0.43 * sin(TIME * 17.1 + seed * 2.3));\r\n\tfloat pulse = 0.9 + 0.1 * sin(TIME * 1.6 + seed);\r\n\tvec3 c;\r\n\tfloat a;\r\n\tif (core > 0.5) {\r\n\t\ta = smoothstep(0.8, 0.3, d) * 0.95;\r\n\t\tc = mix(eye_color * vec3(0.9, 0.43, 0.5), eye_core, smoothstep(0.5, 0.0, d)) * 2.0;\r\n\t} else {\r\n\t\ta = pow(clamp(1.0 - d, 0.0, 1.0), 2.2) * 0.75;\r\n\t\tc = eye_color * 1.6;\r\n\t}\r\n\tALBEDO = c * flick * pulse * level;\r\n\tALPHA = a * facing;\r\n}\r\n"







































static var _eye_shader: Shader
static var _core_shader: Shader
static var _spark_tex: Texture2D



static func _spark() -> Texture2D:
	if _spark_tex == null:
		var g: = Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.22, 0.5, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.0)])
		var t: = GradientTexture2D.new()
		t.gradient = g
		t.width = 32
		t.height = 32
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		_spark_tex = t
	return _spark_tex

var mi: MeshInstance3D
var character: Node3D
var skin: = ""
var _cfg: Dictionary
var _label: = 1
var _eyes: Array[MeshInstance3D] = []
var _eye_mat: Array[ShaderMaterial] = []
var _embers: GPUParticles3D
var _horn_embers: GPUParticles3D
var _level: = -2
var _grow: = 1.0
var _seed: = 0.0
var _rs: = 0.0078125


func helm_skin() -> String:
	return skin


static var _looks: = {}




static func look(skin_name: String) -> ConfigFile:
	if not _looks.has(skin_name):
		var cf: = ConfigFile.new()
		var txt: = Bundle.text("res://assets/original/skins/%s_helm_look.cfg" % skin_name)
		if txt != "" and cf.parse(txt) != OK:
			push_error("helm look: cannot read %s_helm_look.cfg" % skin_name)
			cf = ConfigFile.new()
		_looks[skin_name] = cf
	return _looks[skin_name]


static func _vec3(v) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2])) if v is Array and v.size() >= 3 else Vector3.ONE



func _lava_look(lk: ConfigFile) -> void :
	if not lk.has_section("lava"):
		return
	var names: = {"brightness": "lava_glow", "flow_speed": "lava_speed", "vein_size": "lava_size", "vein_width": "lava_width", 
		"fine_veins": "lava_fine", "pulse_strength": "lava_pulse", "pulse_speed": "lava_pulse_speed", "char": "lava_char", 
		"cool": "lava_cool", "hot": "lava_hot", "white": "lava_white"}
	for s in mi.mesh.get_surface_count():
		var m: = mi.get_active_material(s) as ShaderMaterial
		if m == null or m.shader == null or not m.shader.code.contains("lava_size"):
			continue
		for key in names:
			if lk.has_section_key("lava", key):
				var v = lk.get_value("lava", key)
				m.set_shader_parameter(names[key], _vec3(v) if v is Array else float(v))


func setup(model: MeshInstance3D, owner_character: Node3D, skin_name: String) -> void :
	mi = model
	character = owner_character
	skin = skin_name
	_cfg = (SKINS.get(skin_name, SKINS["dragon"]) as Dictionary).duplicate()
	var own: Dictionary = mi.mesh.get_meta("helm_anchors", {})
	for k in ["eyes", "embers", "horns"]:
		if own.has(k):
			var pts: Array = []
			for v in own[k]:
				pts.append(Vector3(float(v[0]), float(v[1]), float(v[2])))
			_cfg[k] = pts
	var lk: = look(skin_name)
	_seed = randf() * 100.0
	_label = _head_label()
	if _eye_shader == null:
		_eye_shader = Shader.new()
		_eye_shader.code = EYE_SHADER
		_core_shader = Shader.new()
		_core_shader.code = EYE_SHADER.replace("blend_add", "blend_mix")
	var es: Array = lk.get_value("eyes", "size", [_cfg["eye_size"].x, _cfg["eye_size"].y])
	var size: = Vector2(float(es[0]), float(es[1]))
	for k in 2:
		var m: = ShaderMaterial.new()
		m.shader = _core_shader if k == 0 else _eye_shader
		m.set_shader_parameter("seed", _seed)
		m.set_shader_parameter("eye_color", _vec3(lk.get_value("eyes", "color", [1.0, 0.07, 0.02])))
		m.set_shader_parameter("eye_core", _vec3(lk.get_value("eyes", "core", [1.0, 0.38, 0.14])))
		m.set_shader_parameter("level", float(lk.get_value("eyes", "brightness", 1.0)))
		m.set_shader_parameter("flicker", float(lk.get_value("eyes", "flicker", 0.14)))
		m.set_shader_parameter("core", 1.0 if k == 0 else 0.0)
		m.render_priority = 1 if k == 0 else 0
		_eye_mat.append(m)
	for e in 2:
		for k in 2:
			var q: = QuadMesh.new()
			q.size = size * (0.55 if k == 0 else 1.0)
			var eye: = MeshInstance3D.new()
			eye.mesh = q
			eye.material_override = _eye_mat[k]
			eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			eye.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			eye.extra_cull_margin = 0.2
			add_child(eye)
			_eyes.append(eye)
	var mat: = mi.get_active_material(0) as ShaderMaterial
	var rs = mat.get_shader_parameter("rs") if mat != null else null
	_rs = (rs as Vector3).x if rs is Vector3 else 0.0078125
	_lava_look(lk)
	var box: Array = _cfg["embers"]
	var n: = int(lk.get_value("embers", "count", _cfg["embers_max"]))
	var life: = float(lk.get_value("embers", "lifetime", 1.7))
	var size_e: = float(lk.get_value("embers", "size", 0.014))
	_embers = _emitter(n, life, size_e, (box[1] as Vector3) * _rs * float(lk.get_value("embers", "spread", 1.0)), lk)
	var horns: Array = _cfg["horns"] if bool(lk.get_value("embers", "horn_trails", true)) else []
	if not horns.is_empty():
		_horn_embers = _emitter(maxi(n / 4, 4), life * 0.7, size_e * 0.8, Vector3.ZERO, lk)
		var img: = Image.create(horns.size(), 1, false, Image.FORMAT_RGBF)
		for k in horns.size():
			var d: Vector3 = ((horns[k] as Vector3) - (box[0] as Vector3)) * _rs
			img.set_pixel(k, 0, Color(d.x, d.y, d.z))
		var pm: = _horn_embers.process_material as ParticleProcessMaterial
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINTS
		pm.emission_point_texture = ImageTexture.create_from_image(img)
		pm.emission_point_count = horns.size()



func _head_label() -> int:
	var lab = mi.mesh.get_meta("head_label", null)
	return int(lab) if lab != null else 1




func _emitter(amount: int, life: float, size: float, extents: Vector3, lk: ConfigFile) -> GPUParticles3D:
	var p: = GPUParticles3D.new()
	p.amount = maxi(amount, 1)
	p.lifetime = life
	p.randomness = 0.5
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 5, 4))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm: = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 35.0
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = float(lk.get_value("embers", "speed", 0.22))
	pm.initial_velocity_min = minf(0.05, pm.initial_velocity_max)
	pm.gravity = Vector3(0, float(lk.get_value("embers", "rise", 0.22)), 0)
	var swirl: = float(lk.get_value("embers", "swirl", 0.35))
	pm.tangential_accel_min = - swirl
	pm.tangential_accel_max = swirl
	pm.damping_min = 0.2
	pm.damping_max = 0.5
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.4
	pm.turbulence_noise_scale = 1.6
	pm.turbulence_noise_speed = Vector3(0.0, 0.4, 0.0)
	pm.turbulence_influence_min = 0.04
	pm.turbulence_influence_max = 0.12
	pm.scale_min = 0.5
	pm.scale_max = 1.25
	var grad: = Gradient.new()
	grad.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var cols: Array = lk.get_value("embers", "colors", [])
	if cols.size() >= 2:
		var offs: = PackedFloat32Array()
		var pc: = PackedColorArray()
		for k in cols.size():
			offs.append(0.8 * k / float(cols.size() - 1))
			var a: = 1.0 if k < cols.size() - 2 else (0.85 if k == cols.size() - 2 else 0.5)
			pc.append(Color(float(cols[k][0]), float(cols[k][1]), float(cols[k][2]), a))
		grad.offsets = offs
		grad.colors = pc
	else:
		grad.offsets = PackedFloat32Array([0.0, 0.1, 0.32, 0.55, 0.8])
		grad.colors = PackedColorArray([WHITE_HOT, HOT, ORANGE_RED, RED, CRIMSON])
	var ramp: = GradientTexture1D.new()
	ramp.gradient = grad
	pm.color_ramp = ramp
	var fade: = Curve.new()
	fade.add_point(Vector2(0, 0.4))
	fade.add_point(Vector2(0.12, 1.0))
	fade.add_point(Vector2(0.7, 0.7))
	fade.add_point(Vector2(1, 0))
	var fade_tex: = CurveTexture.new()
	fade_tex.curve = fade
	pm.scale_curve = fade_tex
	p.process_material = pm
	var quad: = QuadMesh.new()
	quad.size = Vector2(size, size)
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_texture = _spark()
	mat.albedo_color = Color(1.5, 1.2, 1.0)
	quad.material = mat
	p.draw_pass_1 = quad
	p.set_meta("size", size)
	add_child(p)
	return p



func _quality() -> int:
	var scene: = get_tree().current_scene if is_inside_tree() else null
	var gfx = scene.get("gfx") if scene != null else null
	return int(gfx.quality) if gfx != null else 2


func _process(_delta: float) -> void :
	if mi == null or not is_instance_valid(mi) or character == null or not mi.is_visible_in_tree():
		return
	var cam: = get_viewport().get_camera_3d()
	var dist: = cam.global_position.distance_to(mi.global_position) if cam != null else 3.0
	var level: = 0 if dist > FAR else _quality()
	if level != _level:
		_level = level
		_embers.emitting = level >= 1
		_embers.amount_ratio = 0.4 if level == 1 else (0.7 if level == 2 else 1.0)
		if _horn_embers != null:
			_horn_embers.emitting = level >= 2

	var t: = mi.global_transform * Transform3D(Basis.from_scale(Vector3(_rs, - _rs, - _rs)), Vector3.ZERO) * W.label_transform(character, _label)
	var fwd: = (t.basis * Vector3(0, 0, -1)).normalized()
	var eyes: Array = _cfg["eyes"]
	var out: = float(_cfg["eye_out"])
	for e in 2:
		var at: Vector3 = eyes[e]
		_eyes[e * 2].global_position = t * (at - Vector3(0, 0, out))
		_eyes[e * 2 + 1].global_position = t * (at - Vector3(0, 0, out + 1.4))
	_eye_mat[0].set_shader_parameter("head_fwd", fwd)
	_eye_mat[1].set_shader_parameter("head_fwd", fwd)
	if _level < 1:
		return
	var grow: = clampf(dist / 3.0, 1.0, 2.5)
	if absf(grow - _grow) > 0.2:
		_grow = grow
		for p in [_embers, _horn_embers]:
			if p != null:
				var q: = (p as GPUParticles3D).draw_pass_1 as QuadMesh
				q.size = Vector2.ONE * float(p.get_meta("size")) * grow

	var emit_at: = Transform3D(t.basis.orthonormalized(), t * (_cfg["embers"][0] as Vector3))
	_embers.global_transform = emit_at
	if _horn_embers != null:
		_horn_embers.global_transform = emit_at
