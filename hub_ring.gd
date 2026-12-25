extends Node3D








const RING: = [0.0, 128.0, 192.0, 256.0]
const WebColour: = preload("res://web_colour.gd")
const EDGE: = 56.0
const DEPTH_K: = 4.0
const FADE: = 1.5
const BATCH: = 4
const G: = "skyring_"

const SHADER: = "\r\nshader_type spatial;\r\nrender_mode unshaded, fog_disabled, skip_vertex_transform, shadows_disabled, cull_disabled;\r\nuniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;\r\nuniform sampler2D map_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;   // the flat map's picture (sky_world.gd)\r\nuniform bool photo = true;                   // the ground's picture, or the proxies' vertex colours (sRGB)\r\nuniform float fade = 0.0;\r\nglobal uniform vec3 skyring_sun_dir;\r\nglobal uniform vec3 skyring_sun_col;\r\nglobal uniform vec3 skyring_ambient;\r\nglobal uniform vec3 skyring_haze;\r\nglobal uniform vec3 skyring_atmo_col;\r\nglobal uniform float skyring_atmo;\r\nglobal uniform float skyring_atmo_dist;\r\nglobal uniform float skyring_fog_on;\r\nglobal uniform vec4 skyring_fog;             // begin, end, curve, density (the scene's haze while falling, as the flat map has it)\r\nglobal uniform vec3 skyring_fog_col;\r\nglobal uniform vec3 skyring_ring;            // the ring's centre (world x, z) and its radius\r\nglobal uniform vec4 skyring_map;             // world x, z to the flat map's UV: (xz + map.xy) * map.zw\r\nvarying vec3 wp;\r\nvarying vec3 wn;\r\n\r\nvoid vertex() {\r\n\twp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\r\n\twn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;\r\n\tVERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz;\r\n\tPOSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);\r\n\tPOSITION.z = DEPTH;                      // depth = DEPTH / distance: just in front of the flat map, in true order among themselves\r\n}\r\n\r\nvoid fragment() {\r\n\tfloat keep = (1.0 - smoothstep(skyring_ring.z - EDGE, skyring_ring.z, length(wp.xz - skyring_ring.xy))) * fade;\r\n\tvec3 c = photo ? texture(tex, UV).rgb : pow(COLOR.rgb, vec3(2.2));\r\n\tvec3 n = normalize(wn);\r\n\tif (!FRONT_FACING) {\r\n\t\tn = -n;\r\n\t}\r\n\tc *= skyring_ambient + skyring_sun_col * max(dot(n, skyring_sun_dir), 0.0);\r\n\tvec3 m = texture(map_tex, (wp.xz + skyring_map.xy) * skyring_map.zw).rgb;    // (the flat map here, lit flat)\r\n\tm *= skyring_ambient + skyring_sun_col * max(skyring_sun_dir.y, 0.0);\r\n\tc = mix(m, c, keep);\r\n\tfloat d = length(VERTEX);\r\n\tc = mix(c, skyring_haze, 1.0 - exp(-d / 3500.0));\r\n\tc = mix(c, skyring_atmo_col, skyring_atmo * (1.0 - exp(-d * 0.6931 / skyring_atmo_dist)));\r\n\tfloat f = pow(clamp((d - skyring_fog.x) / max(skyring_fog.y - skyring_fog.x, 1.0), 0.0, 1.0), skyring_fog.z) * skyring_fog.w;\r\n\tALBEDO = mix(c, skyring_fog_col, f * skyring_fog_on);\r\n}\r\n"
















































static var _globals_made: = false
static var shown: = {}

var world_lod
var off: = Vector2.ZERO
var altitude: = 300.0
var map_tex: Texture2D
var map_rect: = Rect2()
var _shader: Shader
var _have: = {}
var _queue: Array = []
var _thread: Thread
var _wait: = 0.0
var _centre: = Vector2.ZERO
var _radius: = 0.0



static func make_globals() -> void :
	if _globals_made:
		return
	_globals_made = true
	var V3: = RenderingServer.GLOBAL_VAR_TYPE_VEC3
	var F: = RenderingServer.GLOBAL_VAR_TYPE_FLOAT
	for g in [["sun_dir", V3, Vector3.UP], ["sun_col", V3, Vector3.ONE], ["ambient", V3, Vector3.ONE * 0.4], ["haze", V3, Vector3.ONE * 0.6], 
			["atmo_col", V3, Vector3(0.2, 0.35, 0.6)], ["atmo", F, 0.0], ["atmo_dist", F, 700.0], ["fog_on", F, 0.0], 
			["fog", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(55.0, 520.0, 1.4, 1.0)], ["fog_col", V3, Vector3.ONE * 0.6], 
			["ring", V3, Vector3(0.0, 0.0, 0.0)], ["map", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(0.0, 0.0, 0.0, 0.0)]]:
		RenderingServer.global_shader_parameter_add(G + g[0], g[1], g[2])



static func lin(c: Color) -> Vector3:
	var l: = c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)


static func set_global(name: String, value) -> void :
	RenderingServer.global_shader_parameter_set(G + name, value)


func _ready() -> void :
	make_globals()
	_shader = Shader.new()
	var sky: = preload("res://sky_world.gd")
	var depth: = "%.9f;" % (sky.FAR_K * DEPTH_K)
	if sky.gl_depth():
		depth = "POSITION.w * %s * (1.0 - 2.0 * max(%.9f / POSITION.w, %.9f));" % [sky.GL_FAR, sky.GL_K * DEPTH_K, sky.GL_MIN * DEPTH_K]
	WebColour.set_code(_shader, SHADER.replace("DEPTH;", depth).replace("z - EDGE", "z - %.1f" % EDGE))




func update(cam: Vector3, falling: bool, quality: int, delta: float) -> void :
	var r: float = RING[clampi(quality, 0, RING.size() - 1)]
	if not falling:
		var c: = to_local(cam)
		_centre = Vector2(c.x + off.x, off.y - c.z)
		_radius = r
	var cw: = to_global(Vector3(_centre.x - off.x, 0.0, off.y - _centre.y))
	set_global("ring", Vector3(cw.x, cw.z, _radius))
	var o: = global_position
	if map_rect.size.x > 0.0:
		set_global("map", Vector4(off.x - map_rect.position.x - o.x, map_rect.position.y + map_rect.size.y - off.y - o.z, 
			1.0 / map_rect.size.x, 1.0 / map_rect.size.y))
	_drain()
	_cull_sides()
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	if falling:
		return
	for key in _have.keys():
		if _dist(key) > _radius + 64.0:
			if _have[key] != null:
				(_have[key] as Node).queue_free()
			_have.erase(key)
			shown.erase(key)
	if _thread != null or _radius <= 0.0 or world_lod == null:
		return
	var todo: Array = []
	var n: = ceili(_radius / 64.0) + 1
	var here: = Vector2i(floori(_centre.x / 64.0), floori(_centre.y / 64.0))
	var queued: = {}
	for b in _queue:
		queued[b[0]] = true
	for dx in range( - n, n + 1):
		for dy in range( - n, n + 1):
			var key: = here + Vector2i(dx, dy)
			if _have.has(key) or queued.has(key):
				continue
			var d: = _dist(key)
			if d < _radius:
				todo.append([d, key])
	if todo.is_empty():
		return
	todo.sort_custom( func(a, b): return a[0] < b[0])
	var keys: Array = []
	for t in todo.slice(0, BATCH):
		keys.append(t[1])
	var lod = world_lod
	if OS.has_feature("nothreads"):
		_queue.append([keys[0], lod.mesh(keys[0])])
		return
	_thread = Thread.new()
	_thread.start( func():
		var built: Array = []
		for k in keys:
			built.append([k, lod.mesh(k)])
		call_deferred("_built", built))



func clear() -> void :
	for key in _have.keys():
		if _have[key] != null:
			(_have[key] as Node).queue_free()
	_have.clear()
	shown.clear()
	for b in _queue:
		if b[1] != null:
			(b[1] as Node).queue_free()
	_queue.clear()


func _built(built: Array) -> void :
	if _thread != null:
		_thread.wait_to_finish()
	_thread = null
	_queue.append_array(built)


func _drain() -> void :
	if _queue.is_empty():
		return
	var b: Array = _queue.pop_front()
	var key: Vector2i = b[0]
	var mi: MeshInstance3D = b[1]
	if _have.has(key) or _dist(key) > _radius + 64.0:
		if mi != null:
			mi.queue_free()
		return
	_have[key] = mi
	if mi == null:
		return
	var mats: Array = []
	if mi.has_meta("lod_img"):
		var gm: = _material(true)
		gm.set_shader_parameter("tex", mi.get_meta("lod_img"))
		mi.remove_meta("lod_img")
		_dress(mi, gm)
		mats.append(gm)
		if mi.has_meta("proxy_child"):
			var pc: MeshInstance3D = mi.get_meta("proxy_child")
			mi.remove_meta("proxy_child")
			var pm: = _material(false)
			_dress(pc, pm)
			mats.append(pm)
	elif mi.has_meta("proxy"):
		var pm: = _material(false)
		_dress(mi, pm)
		mats.append(pm)
	mi.position = Vector3(key.x * 64 - off.x, - altitude, - key.y * 64 + off.y)
	add_child(mi)
	var tw: = mi.create_tween().set_parallel()
	for m in mats:
		tw.tween_property(m, "shader_parameter/fade", 1.0, FADE)
	tw.chain().tween_callback( func(): if _have.get(key) == mi: shown[key] = true)


func _material(photo: bool) -> ShaderMaterial:
	var m: = ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("photo", photo)
	m.set_shader_parameter("fade", 0.0)
	m.set_shader_parameter("map_tex", map_tex)
	return m


func _dress(mi: MeshInstance3D, m: ShaderMaterial) -> void :
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.extra_cull_margin = 16384.0
	mi.ignore_occlusion_culling = true
	mi.layers = 1 << 19




func _cull_sides() -> void :
	var camera: = get_viewport().get_camera_3d()
	if camera == null:
		return
	var planes: = camera.get_frustum()
	for mi in _have.values():
		if mi == null:
			continue
		if not mi.has_meta("ring_bounds"):
			var bounds: AABB = mi.mesh.get_aabb()
			for child in mi.find_children("*", "MeshInstance3D", true, false):
				bounds = bounds.merge(mi.global_transform.affine_inverse() * child.global_transform * child.mesh.get_aabb())
			mi.set_meta("ring_bounds", bounds)
		var box: AABB = mi.global_transform * mi.get_meta("ring_bounds")
		var center: = box.get_center()
		var radius: = box.size.length() * 0.5
		var seen: = true
		for i in range(2, planes.size()):
			if planes[i].distance_to(center) > radius:
				seen = false
				break
		if mi.visible != seen:
			mi.visible = seen



func _dist(key: Vector2i) -> float:
	var x0: = float(key.x * 64)
	var y0: = float(key.y * 64)
	var dx: = maxf(maxf(x0 - _centre.x, _centre.x - (x0 + 64.0)), 0.0)
	var dy: = maxf(maxf(y0 - _centre.y, _centre.y - (y0 + 64.0)), 0.0)
	return sqrt(dx * dx + dy * dy)


func _exit_tree() -> void :
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
