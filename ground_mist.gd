extends MeshInstance3D









const SHADER: = "\r\nshader_type spatial;\r\nrender_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never, depth_test_disabled, blend_mix, skip_vertex_transform;\r\nuniform sampler2D scene_depth : hint_depth_texture, filter_nearest;\r\nuniform sampler2D noise : filter_linear_mipmap, repeat_enable;\r\nuniform vec3 mist_col : source_color = vec3(0.8, 0.84, 0.88);\r\nuniform float density = 0.0;          // per tile at the ground\r\nuniform float base = 0.0;             // the ground's height under the player (world y)\r\nuniform float height = 0.9;           // how fast it thins upward (tiles)\r\nuniform float sky_dist = 160.0;       // a ray that hits nothing (the sky, the void under the Bastion) counts this far\r\nuniform float max_alpha = 0.72;\r\nuniform float bands = 5.0;            // the steps its edges come in (0: smooth)\r\nuniform vec2 drift = vec2(0.0);\r\nuniform bool ogl_depth = false;\r\nuniform sampler2D ground : filter_linear_mipmap, repeat_disable;   // the ground floor's heights round the player, a texel per tile corner\r\nuniform vec2 ground_org = vec2(0.0);   // the (east, north) tile of its first texel\r\nuniform float ground_size = 321.0;\r\nuniform bool has_ground = false;\r\n\r\nvoid vertex() {\r\n\tPOSITION = vec4(VERTEX.xy * 2.0, 0.5, 1.0);   // (the 1 x 1 quad over the whole screen)\r\n}\r\n\r\n// exp(-(y - b) / height), held a little below the ground (a hollow is thicker, not a white sheet)\r\nfloat lay(float y, float b) {\r\n\treturn exp(clamp(-(y - b) / height, -30.0, 0.7));\r\n}\r\n\r\n// the ground under a world spot: the terrain there, half of it the ground about 8 tiles round (so the mist still gathers in hollows)\r\nfloat ground_y(vec3 p) {\r\n\tif (!has_ground) {\r\n\t\treturn base;\r\n\t}\r\n\tvec2 uv = (vec2(-p.z, p.x) - ground_org.yx + 0.5) / ground_size;   // (texel x: north, y: east, as player.regions stores its heights)\r\n\treturn mix(textureLod(ground, uv, 0.0).r, textureLod(ground, uv, 3.0).r, 0.5) - 0.15;\r\n}\r\n\r\nvoid fragment() {\r\n\tfloat sd = texture(scene_depth, SCREEN_UV).r;\r\n\tvec3 ndc = ogl_depth ? vec3(SCREEN_UV, sd) * 2.0 - 1.0 : vec3(SCREEN_UV * 2.0 - 1.0, sd);\r\n\tvec4 v = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);\r\n\tvec3 view = v.xyz / v.w;\r\n\tbool hit = ogl_depth ? sd < 0.99999 : sd > 0.0;\r\n\tfloat dist = hit ? length(view) : sky_dist;\r\n\tvec3 rd = (INV_VIEW_MATRIX * vec4(normalize(view), 0.0)).xyz;\r\n\tdist = min(dist, sky_dist);\r\n\tvec3 cam = INV_VIEW_MATRIX[3].xyz;\r\n\tvec3 end = cam + rd * dist;\r\n\t// how much mist the ray passes through: the layer's density integrated from the eye to what it hits\r\n\t// (the layer along the ray lies at the ground under where it ends: on a roof or a hill, under the player or far off, it stays on its own ground)\r\n\tfloat b = ground_y(end);\r\n\tfloat dy = end.y - cam.y;\r\n\tfloat od = abs(dy) > 0.01 ? (lay(cam.y, b) - lay(end.y, b)) * height * dist / dy : lay(cam.y, b) * dist;\r\n\t// soft patches that drift with the wind: big shapes only, two scales so the pattern never repeats in sight\r\n\tvec2 uv = end.xz * 0.018 + drift;\r\n\tfloat n = textureLod(noise, uv, 1.5).r * 0.6 + textureLod(noise, uv * 0.41 + vec2(0.37, 0.71) - drift * 0.6, 1.0).r * 0.4;\r\n\tfloat a = 1.0 - exp(-od * density * mix(0.25, 1.75, smoothstep(0.25, 0.75, n)));\r\n\tif (bands > 0.5) {\r\n\t\tfloat s = a * bands;\r\n\t\ta = (floor(s) + smoothstep(0.35, 0.65, fract(s))) / bands;   // soft steps, like layers of mist\r\n\t}\r\n\ta *= max_alpha * mix(0.4, 1.0, smoothstep(8.0, 30.0, dist));     // (thinner round the player, so the mist never hides them)\r\n\tif (a < 0.003) {\r\n\t\tdiscard;\r\n\t}\r\n\tALBEDO = mist_col;\r\n\tALPHA = a;\r\n}\r\n"





































































var gfx
var _mat: ShaderMaterial
var _drift: = Vector2.ZERO
var _level: = 0.0


func setup(g) -> void :
	gfx = g
	var quad: = QuadMesh.new()
	quad.size = Vector2.ONE
	mesh = quad
	var sh: = Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.render_priority = 90
	var nt: = NoiseTexture2D.new()
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	nt.generate_mipmaps = true
	var fn: = FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.012
	fn.fractal_octaves = 3
	nt.noise = fn
	_mat.set_shader_parameter("noise", nt)
	_mat.set_shader_parameter("ogl_depth", RenderingServer.get_current_rendering_method() == "gl_compatibility")
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	extra_cull_margin = 16384.0
	visible = false


func _process(delta: float) -> void :
	if gfx == null:
		return
	var want: = 0.0 if (int(gfx.overrides.get("mist", 0)) != 0 or gfx.cave or gfx.dungeon or gfx.sheltered or gfx.fog_lift > 4.0) else float(gfx.p.get("ground_mist", 0.0))
	_level = move_toward(_level, want, delta * 0.08)
	visible = _level > 0.002
	if not visible:
		return
	_drift += Vector2(0.0021, 0.0013) * delta * float(gfx.p.get("wind_strength", 1.0))
	_mat.set_shader_parameter("density", _level)
	_mat.set_shader_parameter("drift", _drift)
	_mat.set_shader_parameter("mist_col", (gfx.p["fog_color"] as Color).lerp(Color.WHITE, 0.18))

	var g: = _ground()
	_base = g if is_nan(_base) or absf(g - _base) > 6.0 else move_toward(_base, g, delta * 1.5)
	_mat.set_shader_parameter("base", _base)
	_update_ground()


var _base: = NAN




func _ground() -> float:
	var cam: = get_parent() as Node3D
	var main: = cam.get_parent() if cam != null else null
	var pl = main.get("player") if main != null else null
	if pl is Node3D and (pl as Node3D).is_inside_tree():
		if bool(pl.get("airborne")) and not is_nan(_base):
			return _base
		var lift: = 0.0
		for k in ["jump_h", "hop_h", "fly_alt", "perch"]:
			var v = pl.get(k)
			lift += float(v) if v != null else 0.0
		return (pl as Node3D).global_position.y - lift - 0.15
	return cam.global_position.y - 10.0 if cam != null else 0.0


const GROUND_REGIONS: = 5
var _ground_tex: ImageTexture
var _ground_img: Image
var _ground_key: = Vector3i(1 << 30, 0, 0)




func _update_ground() -> void :
	var cam: = get_parent() as Node3D
	var main: = cam.get_parent() if cam != null else null
	var pl = main.get("player") if main != null else null
	if not (pl is Node3D) or not (pl.get("regions") is Dictionary):
		return
	var regions: Dictionary = pl.regions
	var e: float = (pl as Node3D).global_position.x
	var n: float = - (pl as Node3D).global_position.z
	var key: = Vector3i(floori(e / 64.0), floori(n / 64.0), regions.size())
	if key == _ground_key:
		return
	_ground_key = key
	var half: = GROUND_REGIONS / 2
	var size: = GROUND_REGIONS * 64 + 1
	var img: = Image.create_empty(size, size, false, Image.FORMAT_RF)
	img.fill(Color(_base + 0.15, 0, 0))
	var any: = false
	for dx in range( - half, half + 1):
		for dy in range( - half, half + 1):
			var r: Dictionary = regions.get(Vector3i(key.x + dx, key.y + dy, 0), {})
			var hs = r.get("heights")
			if not (hs is PackedFloat32Array) or (hs as PackedFloat32Array).size() != 65 * 65:
				continue
			var src: = Image.create_from_data(65, 65, false, Image.FORMAT_RF, (hs as PackedFloat32Array).to_byte_array())
			img.blit_rect(src, Rect2i(0, 0, 65, 65), Vector2i((dy + half) * 64, (dx + half) * 64))
			any = true
	img.convert(Image.FORMAT_RH)
	img.generate_mipmaps()
	_ground_img = img
	if _ground_tex != null and _ground_tex.get_size() == Vector2(size, size):
		_ground_tex.update(img)
	else:
		_ground_tex = ImageTexture.create_from_image(img)
	_mat.set_shader_parameter("ground", _ground_tex)
	_mat.set_shader_parameter("ground_org", Vector2((key.x - half) * 64, (key.y - half) * 64))
	_mat.set_shader_parameter("ground_size", float(size))
	_mat.set_shader_parameter("has_ground", any)
