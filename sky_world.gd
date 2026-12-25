extends Node3D










const WorldMapData: = preload("res://world_map_data.gd")
const Bundle: = preload("res://asset_bundle.gd")

const DETAIL_LAYER: = 1 << 19
const ALTITUDE: = 300.0
const ANCHOR: = Vector2(3213.0, 3428.0)
const RELIEF: = 4.0
const CLOUD_TOP: = -95.0
const CLOUD_BOTTOM: = -135.0
const CLOUD_SCALE: = 0.0011
const CLOUD_DENSITY: = 0.11
const CLOUD_STEPS: = [8, 12, 18, 26]
const FAR_K: = 1e-05
const GL_K: = 0.0005
const GL_MIN: = 6e-07


const GL_FAR: = "sign((PROJECTION_MATRIX * vec4(0.0, 0.0, -1.0e6, 1.0)).z)"
const SEA_RGB: = Color8(76, 98, 145)
const ATMO_RGB: = Color8(118, 158, 214)
const ATMO_MAX: = 0.8
const ATMO_DIST: = 700.0
const ATMO_FADE: = [60.0, 240.0]

const WORLD_SHADER: = "\r\nshader_type spatial;\r\nrender_mode unshaded, fog_disabled, skip_vertex_transform, shadows_disabled, cull_back;\r\nuniform sampler2D map_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;\r\nuniform sampler2D height_tex : filter_linear, repeat_disable;\r\nuniform bool sea = false;\r\nuniform float relief = 64.0;                 // world height of a full-white height texel\r\nuniform vec2 texel = vec2(0.000625, 0.0011574);\r\nuniform float texel_tiles = 2.0;\r\nuniform vec3 sun_dir = vec3(0.3, 0.8, 0.2);  // toward the sun\r\nuniform vec3 sun_col = vec3(1.0);\r\nuniform vec3 ambient = vec3(0.45);\r\nuniform vec3 haze_col : source_color = vec3(0.7, 0.8, 0.95);\r\nuniform float haze_dist = 3500.0;\r\nuniform vec3 atmo_col : source_color = vec3(0.46, 0.62, 0.84);\r\nuniform float atmo = 0.0;                    // how much of the blue air, by distance (0 near the ground)\r\nuniform float atmo_dist = 700.0;\r\nuniform vec3 sea_col : source_color;\r\nuniform float far_k = 0.00001;\r\nuniform bool ogl_depth = false;               // the OpenGL renderer's depth (GL_K, GL_MIN above)\r\nuniform float ogl_k = 0.0005;\r\nuniform float ogl_min = 6.0e-7;\r\nuniform float fog_on = 0.0;                  // falling (skydive.gd): the scene's own depth haze, as the real squares have it, so no seam\r\nuniform float fog_begin = 55.0;\r\nuniform float fog_end = 520.0;\r\nuniform float fog_curve = 1.4;\r\nuniform float fog_density = 1.0;\r\nuniform vec3 fog_col : source_color = vec3(0.7, 0.8, 0.95);\r\n\r\nvoid vertex() {\r\n\tvec3 v = VERTEX;\r\n\tif (!sea) {\r\n\t\t// the hills flatten out toward the map's edge, so it meets the open sea round it level, with no step or straight line\r\n\t\tfloat e = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));\r\n\t\tv.y += textureLod(height_tex, UV, 0.0).r * relief * smoothstep(0.0, 0.08, e);\r\n\t}\r\n\tVERTEX = (MODELVIEW_MATRIX * vec4(v, 1.0)).xyz;\r\n\tPOSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);\r\n\tPOSITION.z = far_k;                      // depth = far_k / distance: just in front of the far plane, in true order\r\n\tif (ogl_depth) {                          // (OpenGL: ogl_k / distance from the far end; the sea half that, as 24 bits cannot part 0.05 tiles)\r\n\t\tPOSITION.z = POSITION.w * GL_FAR * (1.0 - 2.0 * max(ogl_k / POSITION.w, ogl_min) * (sea ? 0.5 : 1.0));\r\n\t}\r\n}\r\n\r\nvoid fragment() {\r\n\tvec3 c = sea_col;\r\n\tvec3 n = vec3(0.0, 1.0, 0.0);\r\n\tif (!sea) {\r\n\t\tvec3 m = texture(map_tex, UV).rgb;\r\n\t\tfloat edge = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));\r\n\t\t// no square, or the map's own black / near-black border: open sea, faded in softly so the world never ends in a dark box\r\n\t\tfloat land = smoothstep(0.05, 0.14, max(m.r, max(m.g, m.b))) * smoothstep(0.0, 0.06, edge);\r\n\t\tc = mix(sea_col, m, land);\r\n\t\tc = mix(sea_col, c, smoothstep(0.0, 0.08, edge));      // (the map's own sea shades too: at the edge it is the open sea's colour)\r\n\t\tfloat hl = texture(height_tex, UV - vec2(texel.x, 0.0)).r, hr = texture(height_tex, UV + vec2(texel.x, 0.0)).r;\r\n\t\tfloat hn = texture(height_tex, UV - vec2(0.0, texel.y)).r, hs = texture(height_tex, UV + vec2(0.0, texel.y)).r;\r\n\t\tn = normalize(vec3((hl - hr) * relief, 2.0 * texel_tiles, (hn - hs) * relief));   // x east, z south\r\n\t\tn = normalize(mix(vec3(0.0, 1.0, 0.0), n, smoothstep(0.0, 0.08, edge)));         // (flat toward the edge, lit as the open sea)\r\n\t}\r\n\tc *= ambient + sun_col * max(dot(n, sun_dir), 0.0);\r\n\tfloat d = length(VERTEX);\r\n\tc = mix(c, haze_col, 1.0 - exp(-d / haze_dist));\r\n\tc = mix(c, atmo_col, atmo * (1.0 - exp(-d * 0.6931 / atmo_dist)));\r\n\tfloat f = pow(clamp((d - fog_begin) / max(fog_end - fog_begin, 1.0), 0.0, 1.0), fog_curve) * fog_density;\r\n\tALBEDO = mix(c, fog_col, f * fog_on);\r\n}\r\n"



































































const CLOUD_SHADER: = "\r\nshader_type spatial;\r\nrender_mode unshaded, fog_disabled, skip_vertex_transform, shadows_disabled, cull_front, depth_draw_never, depth_test_disabled, blend_mix;\r\nuniform sampler2D scene_depth : hint_depth_texture, filter_nearest;   // (the real ground and the hub under / in the slab)\r\nuniform sampler2D noise : filter_linear_mipmap, repeat_enable;\r\nuniform float top = -70.0;\r\nuniform float bottom = -150.0;\r\nuniform int steps = 12;\r\nuniform bool lit = true;\r\nuniform float drift = 0.0;\r\nuniform float cover = 0.55;\r\nuniform float scale = 0.001;                // noise repeats a tile\r\nuniform vec3 origin = vec3(0.0);           // where the hub frame's zero is drawn (skydive.gd moves it over the overworld)\r\nuniform float density = 0.16;\r\nuniform float contrast = 1.8;               // the blurred noise is flat: spread it back over 0 .. 1\r\nuniform vec3 sun_dir = vec3(0.3, 0.8, 0.2);\r\nuniform vec3 light_col : source_color = vec3(1.0);\r\nuniform vec3 shade_col : source_color = vec3(0.7, 0.75, 0.85);\r\nuniform vec3 haze_col : source_color = vec3(0.7, 0.8, 0.95);\r\nuniform float haze_dist = 3500.0;\r\nuniform float far_k = 0.00001;\r\nuniform bool ogl_depth = false;\r\nvarying vec3 wpos;\r\n\r\nvoid vertex() {\r\n\twpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\r\n\tVERTEX = (VIEW_MATRIX * vec4(wpos, 1.0)).xyz;\r\n\tPOSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);\r\n\tPOSITION.z = far_k;\r\n\tif (ogl_depth) {\r\n\t\tPOSITION.z = POSITION.w * GL_FAR * (1.0 - 2.0e-6);\r\n\t}\r\n}\r\n\r\nfloat dens(vec3 p) {\r\n\tfloat h = (p.y - bottom) / (top - bottom);                                    // 0 at the flat base .. 1 at the slab's top\r\n\tvec2 uv = (p.xz - origin.xz) * scale + vec2(drift, drift * 0.6);\r\n\t// where the clouds are: only the noise's big shapes (blurred mips, two scales so the pattern never repeats in sight), so each\r\n\t// cloud is one soft mass, not a spike per noise bump\r\n\tfloat c = textureLod(noise, uv, 2.5).r * 0.65 + textureLod(noise, uv * 0.37 + vec2(0.31, 0.77), 1.5).r * 0.35;\r\n\tc = clamp((c - 0.5) * contrast + 0.5, 0.0, 1.0);\r\n\tfloat e = clamp((c - (1.0 - cover)) / max(cover, 0.05), 0.0, 1.0);\r\n\tif (e <= 0.0) {\r\n\t\treturn 0.0;\r\n\t}\r\n\tfloat r = min(e * 1.15, 1.0);\r\n\tfloat top_h = 0.1 + 0.85 * sqrt(r * (2.0 - r));                                // tall in a cloud's middle, low at its rim: a round dome\r\n\tfloat shape = smoothstep(0.0, 0.1, h) * (1.0 - smoothstep(top_h * 0.25, top_h, h));\r\n\t// billows: finer noise that also shifts with height, so the sides boil instead of rising in straight columns\r\n\tfloat d = texture(noise, uv * 4.1 + vec2(h * 0.43, -h * 0.31) - vec2(drift * 1.7, 0.0)).r;\r\n\tfloat body = shape * smoothstep(0.0, 0.35, e);\r\n\treturn clamp(body - (1.0 - d) * 0.6 * (1.0 - body * 0.7), 0.0, 1.0);\r\n}\r\n\r\nvoid fragment() {\r\n\tvec3 cam = INV_VIEW_MATRIX[3].xyz;\r\n\tvec3 rd = normalize(wpos - cam);\r\n\t// the part of this ray inside the slab, from above, inside it (falling through) or below it\r\n\tfloat t0 = 0.0;\r\n\tfloat t1 = 420.0;\r\n\tif (abs(rd.y) > 0.0005) {\r\n\t\tfloat ta = (top - cam.y) / rd.y;\r\n\t\tfloat tb = (bottom - cam.y) / rd.y;\r\n\t\tt0 = max(min(ta, tb), 0.0);\r\n\t\tt1 = max(ta, tb);\r\n\t} else if (cam.y > top || cam.y < bottom) {\r\n\t\tdiscard;\r\n\t}\r\n\t// the ray stops at what is really drawn there (a streamed square, the hub, a player): the clouds cover what is behind them, not what\r\n\t// is in front (the far world writes its depth at the far plane, so it is always behind)\r\n\tfloat sd = texture(scene_depth, SCREEN_UV).r;\r\n\t// (OpenGL: clip depth -1 .. 1 from the 0 .. 1 read; the sky and the far world sit at the far end, the far world just off it)\r\n\tvec3 ndc = ogl_depth ? vec3(SCREEN_UV, sd) * 2.0 - 1.0 : vec3(SCREEN_UV * 2.0 - 1.0, sd);\r\n\tvec4 sv = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);\r\n\tbool hit = sd > 0.0;\r\n\tif (ogl_depth) {\r\n\t\thit = GL_FAR < 0.0 ? sd > 1.0e-5 : sd < 0.99999;\r\n\t}\r\n\tfloat scene = hit ? length(sv.xyz / sv.w) : 1.0e9;\r\n\tt1 = min(t1, scene);\r\n\tif (t1 <= t0) {\r\n\t\tdiscard;\r\n\t}\r\n\tfloat len = min(t1 - t0, 420.0);                             // grazing rays stop: by then the slab is solid anyway\r\n\tfloat jit = 0.5 + 0.5 * (fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5);   // fine grain, no bands\r\n\tfloat tr = 1.0;\r\n\tvec3 acc = vec3(0.0);\r\n\tfloat fwd = pow(max(dot(rd, sun_dir), 0.0), 6.0);             // a silver lining toward the sun\r\n\tfor (int i = 0; i < steps; i++) {\r\n\t\t// the steps crowd toward the near end (what is in front matters most, and inside a cloud the wisps close by)\r\n\t\tfloat u0 = (float(i) + jit) / float(steps);\r\n\t\tfloat u1 = (float(i) + 1.0 + jit) / float(steps);\r\n\t\tfloat dt = len * (u1 * u1 - u0 * u0);\r\n\t\tvec3 p = cam + rd * (t0 + len * u0 * u0);\r\n\t\tfloat d = dens(p);\r\n\t\tif (d > 0.002) {\r\n\t\t\tfloat h = clamp((p.y - bottom) / (top - bottom), 0.0, 1.0);\r\n\t\t\tfloat sh = lit ? exp(-(dens(p + sun_dir * 8.0) + dens(p + sun_dir * 22.0)) * 2.2) : 0.75;\r\n\t\t\tvec3 c = mix(shade_col, light_col, clamp(sh * (0.3 + 0.7 * h) + fwd * 0.4, 0.0, 1.0)) * (0.62 + 0.38 * h);     // (grey, flat undersides)\r\n\t\t\tfloat a = 1.0 - exp(-d * dt * density);\r\n\t\t\tacc += tr * a * c;\r\n\t\t\ttr *= 1.0 - a;\r\n\t\t\tif (tr < 0.02) {\r\n\t\t\t\tbreak;\r\n\t\t\t}\r\n\t\t}\r\n\t}\r\n\tfloat alpha = 1.0 - tr;\r\n\tif (alpha < 0.004) {\r\n\t\tdiscard;\r\n\t}\r\n\tvec3 col = acc / alpha;\r\n\tALBEDO = mix(col, haze_col, 1.0 - exp(-t0 / haze_dist));\r\n\tALPHA = alpha;\r\n}\r\n"




















































































































var gfx: RefCounted
var player: Node3D
var hub: Node3D
var hub_map: Node3D
var _world: MeshInstance3D
var _lo: = 0.0
var _hi: = 0.0
var _world_y: = 0.0
var _sea: MeshInstance3D
var _clouds: MeshInstance3D
var _wmat: ShaderMaterial
var _smat: ShaderMaterial
var _cmat: ShaderMaterial
var _hidden_parts: = false
var _hide_wait: = 0.0
var _hide_tries: = 0
var _ok: = false
var falling: = false
var world_lod
var _ring


func setup() -> void :
	if not WorldMapData.load_map():
		push_warning("sky_world: no world map export, no world under the hub")
		return
	var info = JSON.parse_string(Bundle.text("res://assets/worldfar/height.json"))
	var himg: = Bundle.image("res://assets/worldfar/height.png")
	if not (info is Dictionary) or himg == null:
		push_warning("sky_world: assets/worldfar is missing (run tools/extract/worldfar.py)")
		return
	var meta: Dictionary = WorldMapData.meta
	var tiles_w: = float((int(meta["x1"]) - int(meta["x0"]) + 1) * 64)
	var tiles_h: = float((int(meta["y1"]) - int(meta["y0"]) + 1) * 64)
	var x0: = float(int(meta["x0"]) * 64)
	var y0: = float(int(meta["y0"]) * 64)
	var centre: = _hub_centre()
	var sea_y: = - ALTITUDE

	var mid: = Vector3(centre.x + (x0 + tiles_w * 0.5 - ANCHOR.x), sea_y, - (centre.y + (y0 + tiles_h * 0.5 - ANCHOR.y)))

	_wmat = _material(WORLD_SHADER)
	_wmat.set_shader_parameter("map_tex", WorldMapData.overview)
	_wmat.set_shader_parameter("height_tex", ImageTexture.create_from_image(himg))
	_lo = float(info["lo"])
	_hi = float(info["hi"])
	_wmat.set_shader_parameter("relief", (_hi - _lo) * RELIEF)
	_wmat.set_shader_parameter("texel", Vector2(1.0 / float(himg.get_width()), 1.0 / float(himg.get_height())))
	_wmat.set_shader_parameter("texel_tiles", float(info["step"]))
	var pm: = PlaneMesh.new()
	pm.size = Vector2(tiles_w, tiles_h)
	pm.subdivide_width = 399
	pm.subdivide_depth = 215
	_world = _instance(pm, _wmat, mid + Vector3(0.0, _lo * RELIEF, 0.0))
	_world_y = mid.y

	_smat = _material(WORLD_SHADER)
	_smat.set_shader_parameter("sea", true)
	var sm: = PlaneMesh.new()
	sm.size = Vector2(200000.0, 200000.0)
	_sea = _instance(sm, _smat, Vector3(centre.x, sea_y - 0.5, - centre.y))

	_cmat = _material(CLOUD_SHADER)
	_cmat.render_priority = -99
	_cmat.set_shader_parameter("top", CLOUD_TOP)
	_cmat.set_shader_parameter("bottom", CLOUD_BOTTOM)
	_cmat.set_shader_parameter("scale", CLOUD_SCALE)
	_cmat.set_shader_parameter("density", CLOUD_DENSITY)
	var cm: = BoxMesh.new()
	cm.size = Vector3(300.0, 300.0, 300.0)
	_clouds = _instance(cm, _cmat, Vector3(centre.x, CLOUD_TOP, - centre.y))
	if world_lod != null:
		_ring = preload("res://hub_ring.gd").new()
		_ring.world_lod = world_lod
		_ring.off = ANCHOR - centre
		_ring.altitude = ALTITUDE
		_ring.map_tex = WorldMapData.overview
		_ring.map_rect = Rect2(x0, y0, tiles_w, tiles_h)
		add_child(_ring)
	_ok = true
	visible = false


func _material(code: String) -> ShaderMaterial:
	var sh: = Shader.new()
	sh.code = code.replace("GL_FAR", GL_FAR)
	var m: = ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("far_k", FAR_K)
	if gl_depth():
		m.set_shader_parameter("ogl_depth", true)
		m.set_shader_parameter("ogl_k", GL_K)
		m.set_shader_parameter("ogl_min", GL_MIN)
	m.set_shader_parameter("sea_col", SEA_RGB)
	return m



static func gl_depth() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


func _instance(mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.extra_cull_margin = 16384.0
	mi.layers = DETAIL_LAYER
	add_child(mi)
	return mi


func _hub_centre() -> Vector2:
	if hub != null and hub.bounds.size.x > 0.0:
		return hub.bounds.get_center()
	return Vector2(1242.0, 701.0)




func _hide_backdrop(delta: float) -> void :
	if _hidden_parts or hub_map == null or _hide_tries > 60:
		return
	_hide_wait -= delta
	if _hide_wait > 0.0:
		return
	_hide_wait = 1.0
	_hide_tries += 1
	var found: = 0
	for part in ["Cloud_Sea", "Mountains_Ring"]:
		var n: = hub_map.find_child(part, true, false)
		if n is Node3D:
			(n as Node3D).visible = false
			found += 1
	_hidden_parts = found == 2


func _process(delta: float) -> void :
	if not _ok or player == null or hub == null:
		return
	var on: bool = (falling or hub.contains(player.pos.x, - player.pos.y)) and not gfx.cave and not gfx.dungeon
	if on != visible:
		visible = on
		if not on and _ring != null:
			_ring.clear()
	if not on:
		return
	var t0: = Time.get_ticks_usec()
	_sky_process(delta)
	preload("res://chunk_audit.gd").add("sky_world", t0)


func _sky_process(delta: float) -> void :
	_hide_backdrop(delta)
	var cam: Camera3D = gfx.camera
	if cam != null:
		var c: = cam.global_position
		_clouds.global_position = c
		_clouds.visible = falling or not OS.has_feature("android")
		_relief(c.y - position.y)
		if _ring != null:
			_ring.update(c, falling, int(gfx.quality), delta)
	_push_weather()




func _relief(cam_y: float) -> void :
	var r: = lerpf(1.0, RELIEF, clampf((cam_y + ALTITUDE) / 150.0, 0.0, 1.0))
	_wmat.set_shader_parameter("relief", (_hi - _lo) * r)
	_world.position.y = _world_y + _lo * r
	_sea.position.y = _world.position.y - 0.05
	var a: = ATMO_MAX * clampf((cam_y + ALTITUDE - ATMO_FADE[0]) / (ATMO_FADE[1] - ATMO_FADE[0]), 0.0, 1.0)
	for m in [_wmat, _smat]:
		m.set_shader_parameter("atmo", a)
		m.set_shader_parameter("atmo_dist", ATMO_DIST)
	if _ring != null:
		_ring.set_global("atmo", a)
		_ring.set_global("atmo_dist", ATMO_DIST)




func set_shift(v: Vector3) -> void :
	position = v
	_cmat.set_shader_parameter("top", CLOUD_TOP + v.y)
	_cmat.set_shader_parameter("bottom", CLOUD_BOTTOM + v.y)
	_cmat.set_shader_parameter("origin", v)


func _push_weather() -> void :
	var p: Dictionary = gfx.p
	var sun: DirectionalLight3D = gfx.sun
	var to_sun: = Vector3.UP
	var sun_c: = Color.WHITE
	if sun != null:
		to_sun = sun.global_transform.basis.z.normalized()
		sun_c = sun.light_color * sun.light_energy
	var haze: Color = p.get("fog_color", Color(0.7, 0.8, 0.95))
	var amb: = Vector3(haze.r, haze.g, haze.b) * 0.35 + Vector3.ONE * 0.12
	var sunv: = Vector3(sun_c.r, sun_c.g, sun_c.b) * 0.75
	var env: Environment = gfx.env
	var fog_on: bool = falling and env != null and env.fog_enabled
	for m in [_wmat, _smat]:
		m.set_shader_parameter("fog_on", 1.0 if fog_on else 0.0)
		if fog_on:
			m.set_shader_parameter("fog_begin", env.fog_depth_begin)
			m.set_shader_parameter("fog_end", env.fog_depth_end)
			m.set_shader_parameter("fog_curve", env.fog_depth_curve)
			m.set_shader_parameter("fog_density", env.fog_density)
			m.set_shader_parameter("fog_col", env.fog_light_color)
		m.set_shader_parameter("sun_dir", to_sun)
		m.set_shader_parameter("sun_col", sunv)
		m.set_shader_parameter("ambient", amb)
		m.set_shader_parameter("haze_col", haze)
		m.set_shader_parameter("atmo_col", haze.lerp(ATMO_RGB, 0.7))
	if _ring != null:
		_ring.set_global("sun_dir", to_sun)
		_ring.set_global("sun_col", sunv)
		_ring.set_global("ambient", amb)
		_ring.set_global("haze", _ring.lin(haze))
		_ring.set_global("atmo_col", _ring.lin(haze.lerp(ATMO_RGB, 0.7)))
		_ring.set_global("fog_on", 1.0 if fog_on else 0.0)
		if fog_on:
			_ring.set_global("fog", Vector4(env.fog_depth_begin, env.fog_depth_end, env.fog_depth_curve, env.fog_density))
			_ring.set_global("fog_col", _ring.lin(env.fog_light_color))
	var q: = clampi(int(gfx.quality), 0, CLOUD_STEPS.size() - 1)
	var clouds_on: bool = bool(p.get("clouds", true))
	_cmat.set_shader_parameter("steps", CLOUD_STEPS[q] if clouds_on else 6)
	_cmat.set_shader_parameter("lit", clouds_on and q > 0)
	_cmat.set_shader_parameter("noise", gfx.cloud_noise)
	_cmat.set_shader_parameter("drift", gfx.cloud_drift * 0.6)
	_cmat.set_shader_parameter("cover", clampf(0.22 + float(p.get("cloud_cover", 0.42)) * 0.26, 0.18, 0.5))
	_cmat.set_shader_parameter("sun_dir", to_sun)
	_cmat.set_shader_parameter("light_col", p.get("cloud_light", Color(1, 1, 1)))
	_cmat.set_shader_parameter("shade_col", p.get("cloud_shade", Color(0.7, 0.78, 0.9)))
	_cmat.set_shader_parameter("haze_col", haze)
