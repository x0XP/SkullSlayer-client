extends Node3D










const WorldFx: = preload("res://world_fx.gd")
const COVER_SIZE: = 128
const COVER_STEP: = 16
const STOREY: = 1.875
const FALL_DIR: = Vector3(0.12, -1.0, 0.05)
const HEIGHT: = 22.0
const DEPTH: = 8.0
const SOAK_SECS: = 14.0
const DRY_SECS: = 60.0

const STREAK_SHADER: = "\r\nshader_type spatial;\r\n// A rain streak: a thin quad along the direction of the fall that turns to face the camera. Unshaded (its colour is set from the\r\n// haze colour, so it sits in the weather), still faded by the distance fog.\r\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;\r\nuniform vec4 tint : source_color = vec4(0.8, 0.86, 0.95, 0.5);\r\nuniform vec2 size = vec2(0.03, 0.9);               // width, length (tiles)\r\nuniform vec3 fall_dir = vec3(0.12, -1.0, 0.05);\r\n// cover: r = the height under which a drop over this tile, or next to it, is hidden (a roof); far below everything where the sky is open\r\nuniform sampler2D cover_mask : filter_nearest, repeat_disable;\r\nuniform vec4 cover_rect = vec4(0.0, 0.0, 0.0, 0.0);  // xy: the mask's corner in the world (x, z), z: its size in tiles\r\nuniform sampler2D roof_cut_mask : filter_nearest, repeat_disable;\r\nglobal uniform float roof_cut_y;\r\nglobal uniform vec4 roof_cut_rect;\r\nvarying float fade;\r\nvarying vec3 weather_world;\r\n\r\nbool sheltered(vec3 p) {\r\n\tivec2 t = ivec2(floor(vec2(p.x - cover_rect.x, p.z - cover_rect.y)));\r\n\tint n = int(cover_rect.z);\r\n\tif (t.x >= 0 && t.y >= 0 && t.x < n && t.y < n) {        // (the tile and its eight neighbours: a roof's eaves keep the drops off too)\r\n\t\tfor (int dx = -1; dx <= 1; dx++) {\r\n\t\t\tfor (int dy = -1; dy <= 1; dy++) {\r\n\t\t\t\tivec2 q = t + ivec2(dx, dy);\r\n\t\t\t\tif (q.x >= 0 && q.y >= 0 && q.x < n && q.y < n && p.y < texelFetch(cover_mask, q, 0).r) {\r\n\t\t\t\t\treturn true;\r\n\t\t\t\t}\r\n\t\t\t}\r\n\t\t}\r\n\t}\r\n\tif (roof_cut_y < 1.0e8) {                          // the building the player is in: its roof is cut away, so nothing falls inside\r\n\t\tivec2 c = ivec2(floor(vec2(p.x - roof_cut_rect.x, p.z - roof_cut_rect.y)));\r\n\t\tint m = int(roof_cut_rect.z);\r\n\t\tif (c.x >= 0 && c.y >= 0 && c.x < m && c.y < m && texelFetch(roof_cut_mask, c, 0).r > 0.5) {\r\n\t\t\treturn true;\r\n\t\t}\r\n\t}\r\n\treturn false;\r\n}\r\n\r\nvoid vertex() {\r\n\tvec3 origin = MODEL_MATRIX[3].xyz;\r\n\tfloat s = sheltered(origin) ? 0.0 : length(MODEL_MATRIX[0].xyz);   // (a hidden drop collapses to a point: no pixels drawn)\r\n\tvec3 axis = normalize(fall_dir);\r\n\tvec3 to_cam = INV_VIEW_MATRIX[3].xyz - origin;\r\n\tvec3 right = normalize(cross(axis, to_cam));\r\n\tvec3 w = origin + right * VERTEX.x * size.x * s + axis * VERTEX.y * size.y * s;\r\n\tweather_world = w;\r\n\tVERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;\r\n\t// thin out close to the lens so a drop never shows as a big smear\r\n\tfade = smoothstep(0.6, 3.5, length(to_cam)) * s;\r\n}\r\n\r\nvoid fragment() {\r\n\tif (sheltered(weather_world)) { discard; } // Clip a streak crossing the roof, not only its centre.\r\n\tfloat along = UV.y;\r\n\tfloat a = smoothstep(0.0, 0.35, along) * (1.0 - smoothstep(0.55, 1.0, along));\r\n\tfloat across = 1.0 - abs(UV.x - 0.5) * 2.0;\r\n\tALBEDO = tint.rgb;\r\n\tALPHA = tint.a * a * across * clamp(fade, 0.0, 1.0);\r\n}\r\n"































































const FLAKE_SHADER: = "\r\nshader_type spatial;\r\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;\r\nuniform vec4 tint : source_color = vec4(0.95, 0.97, 1.0, 0.85);\r\nuniform float size = 0.08;                          // flake diameter (tiles)\r\nuniform float sway = 0.35;                          // how far a flake drifts from side to side (tiles)\r\nuniform sampler2D cover_mask : filter_nearest, repeat_disable;\r\nuniform vec4 cover_rect = vec4(0.0, 0.0, 0.0, 0.0);\r\nuniform sampler2D roof_cut_mask : filter_nearest, repeat_disable;\r\nglobal uniform float roof_cut_y;\r\nglobal uniform vec4 roof_cut_rect;\r\nvarying float fade;\r\nvarying vec3 weather_world;\r\n\r\nbool sheltered(vec3 p) {\r\n\tivec2 t = ivec2(floor(vec2(p.x - cover_rect.x, p.z - cover_rect.y)));\r\n\tint n = int(cover_rect.z);\r\n\tif (t.x >= 0 && t.y >= 0 && t.x < n && t.y < n) {        // (the tile and its eight neighbours: a roof's eaves keep the drops off too)\r\n\t\tfor (int dx = -1; dx <= 1; dx++) {\r\n\t\t\tfor (int dy = -1; dy <= 1; dy++) {\r\n\t\t\t\tivec2 q = t + ivec2(dx, dy);\r\n\t\t\t\tif (q.x >= 0 && q.y >= 0 && q.x < n && q.y < n && p.y < texelFetch(cover_mask, q, 0).r) {\r\n\t\t\t\t\treturn true;\r\n\t\t\t\t}\r\n\t\t\t}\r\n\t\t}\r\n\t}\r\n\tif (roof_cut_y < 1.0e8) {\r\n\t\tivec2 c = ivec2(floor(vec2(p.x - roof_cut_rect.x, p.z - roof_cut_rect.y)));\r\n\t\tint m = int(roof_cut_rect.z);\r\n\t\tif (c.x >= 0 && c.y >= 0 && c.x < m && c.y < m && texelFetch(roof_cut_mask, c, 0).r > 0.5) {\r\n\t\t\treturn true;\r\n\t\t}\r\n\t}\r\n\treturn false;\r\n}\r\n\r\nvoid vertex() {\r\n\tfloat ph = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453) * 6.2832;\r\n\tvec3 origin = MODEL_MATRIX[3].xyz + vec3(sin(TIME * 0.9 + ph), 0.0, cos(TIME * 0.7 + ph * 1.3)) * sway;\r\n\tfloat s = sheltered(origin) ? 0.0 : length(MODEL_MATRIX[0].xyz);\r\n\tvec3 right = INV_VIEW_MATRIX[0].xyz;\r\n\tvec3 up = INV_VIEW_MATRIX[1].xyz;\r\n\tvec3 w = origin + (right * VERTEX.x + up * VERTEX.y) * size * s;\r\n\tweather_world = w;\r\n\tVERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;\r\n\tfade = smoothstep(1.5, 5.0, length(INV_VIEW_MATRIX[3].xyz - origin)) * s;    // (gone near the lens: a flake there was a big bright blob)\r\n}\r\n\r\nvoid fragment() {\r\n\tif (sheltered(weather_world)) { discard; }\r\n\tfloat r = length(UV - 0.5) * 2.0;\r\n\tALBEDO = tint.rgb;\r\n\tALPHA = tint.a * (1.0 - smoothstep(0.35, 1.0, r)) * clamp(fade, 0.0, 1.0);\r\n}\r\n"























































const SNOW_SPEED: = Vector2(1.1, 1.9)

var gfx
var cam: Camera3D
var sfx
const PHONE_SHARE: = 0.25
var near: GPUParticles3D
var far: GPUParticles3D
var snow_near: GPUParticles3D
var snow_far: GPUParticles3D
var snow_level: = 0.0
var _snow_env: = float(OS.get_environment("SKULL_SNOWFALL")) if OS.get_environment("SKULL_SNOWFALL") != "" else -1.0
var wet: = 0.0
var time: = 0.0
var level: = 0.0
var _rain_audio: AudioStreamPlayer
var _thunder_audio: AudioStreamPlayer
var _thunder_stream: AudioStreamWAV
var _next_bolt: = 30.0
var _bolt_t: = -1.0
var _thunder_in: = -1.0
var _flashing: = false
var _styled_fog: = Color()
var _cover_tex: ImageTexture
var _cover_roofs: RefCounted
var _shelter_tex: ImageTexture
var _cover_key: = []
var _roof_cache: = {}
var _cover_wait: = 0.0
var _shelter_img: Image
var _muffle: = 0.0
var _lowpass: AudioEffectLowPassFilter


func setup(g, c: Camera3D, s) -> void :
	gfx = g
	cam = c
	sfx = s
	near = _layer(26.0, 6500, Vector2(0.014, 0.75), Vector2(15.0, 19.0))
	far = _layer(80.0, 9000, Vector2(0.035, 1.6), Vector2(15.0, 19.0))
	add_child(near)
	add_child(far)
	snow_near = _snow_layer(30.0, 14000, 0.065, 1.0)
	snow_far = _snow_layer(80.0, 18000, 0.15, 0.7)
	add_child(snow_near)
	add_child(snow_far)
	var prints: = preload("res://snow_prints.gd").new()
	add_child(prints)
	prints.setup(get_parent(), gfx, self)
	_rain_audio = AudioStreamPlayer.new()
	if OS.has_feature("web"):
		_rain_audio.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	_rain_audio.stream = _load_rain_loop()
	_rain_audio.volume_db = -80.0
	add_child(_rain_audio)
	_thunder_audio = AudioStreamPlayer.new()
	_thunder_stream = _make_thunder()
	_thunder_audio.stream = _thunder_stream
	add_child(_thunder_audio)
	_make_bus()
	gfx.changed.connect(_restyle)
	_restyle()
	level = _target()
	snow_level = _snow_target()
	wet = level
	_push_wet()


func _layer(width: float, amount: int, size: Vector2, speed: Vector2) -> GPUParticles3D:
	var g: = GPUParticles3D.new()
	var pm: = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(width * 0.5, 0.2, width * 0.5)
	pm.direction = FALL_DIR.normalized()
	pm.spread = 1.5
	pm.initial_velocity_min = speed.x
	pm.initial_velocity_max = speed.y
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.7
	pm.scale_max = 1.25
	g.process_material = pm
	g.amount = amount
	g.lifetime = (HEIGHT + DEPTH) / speed.x
	g.preprocess = g.lifetime
	g.local_coords = false
	g.explosiveness = 0.0
	g.randomness = 1.0
	g.fixed_fps = 0
	g.draw_order = GPUParticles3D.DRAW_ORDER_INDEX
	g.visibility_aabb = AABB(Vector3( - width, - HEIGHT - DEPTH - 4.0, - width), Vector3(width * 2.0, HEIGHT + DEPTH + 8.0, width * 2.0))
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.layers = gfx.DETAIL_LAYER
	var quad: = QuadMesh.new()
	quad.size = Vector2(1, 1)
	var m: = ShaderMaterial.new()
	var sh: = Shader.new()
	sh.code = STREAK_SHADER
	m.shader = sh
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("fall_dir", FALL_DIR)
	m.set_shader_parameter("roof_cut_mask", WorldFx._roof_texture())
	m.render_priority = 10
	quad.material = m
	g.draw_pass_1 = quad
	g.set_meta("mat", m)
	g.set_meta("alpha", 0.55 if width < 40.0 else 0.3)
	g.set_meta("full", amount)
	g.emitting = false
	g.visible = false
	return g



func _snow_layer(width: float, amount: int, size: float, alpha: float) -> GPUParticles3D:
	var g: = GPUParticles3D.new()
	var pm: = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(width * 0.5, HEIGHT * 0.5, width * 0.5)
	pm.direction = Vector3(0.15, -1.0, 0.08).normalized()
	pm.spread = 12.0
	pm.initial_velocity_min = SNOW_SPEED.x
	pm.initial_velocity_max = SNOW_SPEED.y
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	g.process_material = pm
	g.amount = amount
	g.lifetime = (HEIGHT + DEPTH) / SNOW_SPEED.x
	g.preprocess = g.lifetime
	g.local_coords = false
	g.randomness = 1.0
	g.draw_order = GPUParticles3D.DRAW_ORDER_INDEX
	g.visibility_aabb = AABB(Vector3( - width, - HEIGHT - DEPTH - 4.0, - width), Vector3(width * 2.0, HEIGHT + DEPTH + 8.0, width * 2.0))
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.layers = gfx.DETAIL_LAYER
	var quad: = QuadMesh.new()
	quad.size = Vector2(1, 1)
	var m: = ShaderMaterial.new()
	var sh: = Shader.new()
	sh.code = FLAKE_SHADER
	m.shader = sh
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("roof_cut_mask", WorldFx._roof_texture())
	m.render_priority = 10
	quad.material = m
	g.draw_pass_1 = quad
	g.set_meta("mat", m)
	g.set_meta("alpha", alpha)
	g.set_meta("full", amount)
	g.emitting = false
	g.visible = false
	return g




func _restyle() -> void :
	_styled_fog = gfx.p["fog_color"]
	var col: Color = (gfx.p["fog_color"] as Color).lightened(0.4)
	var share: = clampf(float(gfx.p.get("rain_drops", 1.0)), 0.05, 1.0)
	if OS.has_feature("android"):
		share *= PHONE_SHARE
	for layer in [near, far]:
		var a: float = layer.get_meta("alpha")
		(layer.get_meta("mat") as ShaderMaterial).set_shader_parameter("tint", Color(col.r, col.g, col.b, a))
		var n: = maxi(1, int(float(layer.get_meta("full")) * share))
		if layer.amount != n:
			layer.amount = n

	var lit: Color = (gfx.p.get("ambient_tint", Color.WHITE) as Color) * clampf(float(gfx.p.get("ambient_energy", 1.0)) * 1.3, 0.0, 1.0)
	var flake: Color = (Color(0.96, 0.98, 1.0) * lit).lerp(gfx.p["fog_color"], 0.2)
	for layer in [snow_near, snow_far]:
		(layer.get_meta("mat") as ShaderMaterial).set_shader_parameter("tint", Color(flake.r, flake.g, flake.b, float(layer.get_meta("alpha"))))
		var n: = maxi(1, int(float(layer.get_meta("full")) * share))
		if layer.amount != n:
			layer.amount = n


func _snow_target() -> float:
	if gfx.cave or gfx.dungeon or gfx.sheltered:
		return 0.0
	if _snow_env >= 0.0:
		return clampf(_snow_env, 0.0, 1.0)
	var fall: = float(gfx.p.get("snow", 0.0))
	if gfx.winter:
		fall = maxf(fall, float(gfx.p.get("rain", 0.0)))
	return clampf(fall, 0.0, 1.0)


func _target() -> float:
	if gfx.cave or gfx.dungeon or gfx.sheltered or gfx.winter:
		return 0.0
	return clampf(float(gfx.p.get("rain", 0.0)), 0.0, 1.0)



func _drive(layer: GPUParticles3D, on: bool, lvl: float) -> void :
	if layer.visible != on:
		layer.visible = on
	if layer.emitting != on:
		layer.emitting = on
	var r: = clampf(lvl, 0.05, 1.0)
	if layer.amount_ratio != r:
		layer.amount_ratio = r


func _process(delta: float) -> void :
	time += delta
	level = move_toward(level, _target(), delta * 0.5)
	var raining: = level > 0.01
	if (raining or snow_level > 0.01) and gfx.p["fog_color"] != _styled_fog:
		_restyle()
	for layer in [near, far]:
		_drive(layer, raining and gfx.weather_fx, level)
	if raining:
		var fwd: = - cam.global_transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
		var base: = cam.global_position + Vector3(0, HEIGHT, 0)
		near.global_position = base + fwd * 10.0
		far.global_position = base + fwd * 28.0
	snow_level = move_toward(snow_level, _snow_target(), delta * 0.25)
	var snowing: = snow_level > 0.01
	for layer in [snow_near, snow_far]:
		_drive(layer, snowing and gfx.weather_fx, snow_level)
	if snowing:
		var sfwd: = - cam.global_transform.basis.z
		sfwd.y = 0.0
		sfwd = sfwd.normalized() if sfwd.length() > 0.01 else Vector3.FORWARD
		var sbase: = cam.global_position + Vector3(0, HEIGHT * 0.5, 0)
		snow_near.global_position = sbase + sfwd * 10.0
		snow_far.global_position = sbase + sfwd * 32.0
	if raining or snowing or gfx.winter:
		_cover_wait -= delta
		if _cover_wait <= 0.0:
			_cover_wait = 0.25
			_update_cover()

	var want: = _target()
	wet = move_toward(wet, want, delta / (SOAK_SECS if want > wet else DRY_SECS))
	_push_wet()
	_audio(delta)
	_storm(delta)








func _update_cover() -> void :
	var main: = get_parent()
	var pl = main.get("player") if main != null else null
	if pl == null or not ("regions" in pl):
		return
	var cx: = floori(cam.global_position.x)
	var cy: = floori( - cam.global_position.z)
	var lvl: int = pl.level
	var regions: Dictionary = pl.regions
	var mode: int = int(main.get("roof_mode")) if main.get("roof_mode") != null else 0
	var n: = COVER_SIZE
	var ox: = cx - n / 2
	var oy: = cy - n / 2
	var rx0: = floori(ox / 64.0)
	var rx1: = floori((ox + n - 1) / 64.0)
	var ry0: = floori(oy / 64.0)
	var ry1: = floori((oy + n - 1) / 64.0)
	var loaded: = 0
	for rx in range(rx0, rx1 + 1):
		for ry in range(ry0, ry1 + 1):
			for lv in 4:
				if regions.has(Vector3i(rx, ry, lv)):
					loaded += 1
	if not _cover_key.is_empty() and absi(cx - int(_cover_key[0])) < COVER_STEP and absi(cy - int(_cover_key[1])) < COVER_STEP\
	and lvl == int(_cover_key[2]) and loaded == int(_cover_key[3]) and mode == int(_cover_key[4]) and is_same(_cover_roofs, pl.roof_tops):
		return
	_cover_roofs = pl.roof_tops
	_cover_key = [cx, cy, lvl, loaded, mode]
	var cover: = Image.create(n, n, false, Image.FORMAT_RF)
	cover.fill(Color(-1000000000.0, 0, 0))
	var shelter: = Image.create(n, n, false, Image.FORMAT_RF)
	shelter.fill(Color(-1000000000.0, 0, 0))
	var scans: = 1
	var waiting: = false
	if OS.has_feature("web"):


		var center = _roofed_tiles(pl, floori(cx / 64.0), floori(cy / 64.0), lvl, true)
		if center == null or center["fresh"]:
			scans = 0
	for rx in range(rx0, rx1 + 1):
		for ry in range(ry0, ry1 + 1):
			var c = _roofed_tiles(pl, rx, ry, lvl, scans > 0)
			if c == null:
				scans = 0
				waiting = true
				c = _other_floor(rx, ry)
				if c == null:
					continue
			elif c["fresh"]:
				scans -= 1
				c["fresh"] = false
			_region_masks(c, mode)
			var at: = Vector2i(rx * 64 - ox, oy + n - 64 - ry * 64)
			cover.blit_rect(c["cover"], Rect2i(0, 0, 64, 64), at)
			shelter.blit_rect(c["shelter"], Rect2i(0, 0, 64, 64), at)
	if waiting:
		if OS.has_feature("web"):
			_cover_wait = 0.0
		_cover_key = []
	for key in _roof_cache.keys():
		if key.x < rx0 or key.x > rx1 or key.y < ry0 or key.y > ry1:
			_roof_cache.erase(key)
	var new_tex: = _cover_tex == null or _cover_tex.get_size() != Vector2(n, n)
	if new_tex:
		_cover_tex = ImageTexture.create_from_image(cover)
	else:
		_cover_tex.update(cover)
	for layer in [near, far, snow_near, snow_far]:
		var m: = layer.get_meta("mat") as ShaderMaterial
		if new_tex:
			m.set_shader_parameter("cover_mask", _cover_tex)
		m.set_shader_parameter("cover_rect", Vector4(ox, - (oy + n), n, 0))
	_shelter_img = shelter
	if _shelter_tex == null or _shelter_tex.get_size() != Vector2(n, n):
		_shelter_tex = ImageTexture.create_from_image(shelter)
		RenderingServer.global_shader_parameter_set("snow_shelter", _shelter_tex)
	else:
		_shelter_tex.update(shelter)
	RenderingServer.global_shader_parameter_set("snow_shelter_rect", Vector4(ox, - (oy + n), n, 0))


var _web_scan: = {}


func _same_sources(previous: Array, current: Array) -> bool:
	for i in current.size():
		if not is_same(previous[i], current[i]):
			return false
	return true






func _roofed_tiles(pl, rx: int, ry: int, lvl: int, may_scan: bool):
	var regions: Dictionary = pl.regions
	var key: = Vector3i(rx, ry, lvl)
	var src: = []
	for lv in range(lvl, 4):
		src.append(regions.get(Vector3i(rx, ry, lv)))
	for lv in lvl:
		src.append(regions.get(Vector3i(rx, ry, lv)))
	src.append(pl.roof_tops)
	var c = _roof_cache.get(key)
	if c != null and _same_sources(c["src"], src):
		return c
	if not may_scan:
		return null


	var web: = OS.has_feature("web")
	var scan: = _web_scan if web else {}
	if scan.is_empty() or scan["key"] != key or not _same_sources(scan["src"], src):
		scan.clear()
		scan.merge({"key": key, "src": src, "next": 0, "idx": PackedInt32Array(), 
			"storeys": PackedByteArray(), "heights": PackedFloat32Array(), 
			"in_idx": PackedInt32Array(), "in_top": PackedFloat32Array()})
	var first: = int(scan["next"])
	var last: = mini(first + 512, 4096) if web and (src[0] != null or src[1] != null or src[2] != null or src[3] != null) else 4096
	var roof: PackedByteArray = src[0]["roof"] if src[0] != null else PackedByteArray()
	var above: = []
	for k in range(1, 4 - lvl):
		if src[k] != null and (_ceiling(src[k]) as PackedByteArray).size() >= 4096:
			above.append([_ceiling(src[k]), k])
	var idx: PackedInt32Array = scan["idx"]
	var storeys_up: PackedByteArray = scan["storeys"]
	var heights: PackedFloat32Array = scan["heights"]
	if roof.size() >= 4096 or not above.is_empty():
		var has_roof: = roof.size() >= 4096
		for i in range(first, last):
			var st: = 9
			var flag: = has_roof and roof[i] != 0
			if flag:
				st = 1
			else:
				for a in above:
					if (a[0] as PackedByteArray)[i] != 0:
						st = mini(st, int(a[1]))
			if st == 9:
				continue
			idx.append(i)
			storeys_up.append(st)
			heights.append(pl.height_at(rx * 64 + (i >> 6) + 0.5, ry * 64 + (i & 63) + 0.5, lvl))


	var in_idx: = PackedInt32Array()
	var in_top: = PackedFloat32Array()
	var roofs: = []
	for lv in range(3, -1, -1):
		var reg = regions.get(Vector3i(rx, ry, lv))
		if reg != null and (reg["roof"] as PackedByteArray).size() >= 4096:
			roofs.append([reg["roof"], lv])
	if not roofs.is_empty():
		for i in range(first, last):
			for r in roofs:
				if (r[0] as PackedByteArray)[i] != 0:
					in_idx.append(i)
					in_top.append(pl.height_at(rx * 64 + (i >> 6) + 0.5, ry * 64 + (i & 63) + 0.5, int(r[1])) + STOREY)
					break



	var shelter_tops: = {}
	for k in in_idx.size():
		shelter_tops[in_idx[k]] = in_top[k]
	for lv in range(1, 4):
		var reg = regions.get(Vector3i(rx, ry, lv))
		if reg == null:
			continue
		var floors: PackedByteArray = _ceiling(reg)
		for i in range(first, mini(last, floors.size())):
			if floors[i] == 0:
				continue
			var h: float = pl.height_at(rx * 64 + (i >> 6) + 0.5, ry * 64 + (i & 63) + 0.5, lv)
			shelter_tops[i] = maxf(float(shelter_tops.get(i, -1000000000.0)), h)
	in_idx = scan["in_idx"]
	in_top = scan["in_top"]
	for i in shelter_tops:
		in_idx.append(i)
		var x: float = rx * 64 + (int(i) >> 6) + 0.5
		var z: float = ry * 64 + (int(i) & 63) + 0.5
		var roof_height: float = pl.roof_at(x, z, 0)
		var top: float = shelter_tops[i]
		if not is_nan(roof_height):
			top = maxf(top, pl.height_at(x, z, 0) + roof_height)
		in_top.append(top)
	if last < 4096:
		scan["next"] = last
		return null
	scan.clear()
	c = {"src": src, "fresh": true, "idx": idx, "storeys": storeys_up, "heights": heights, "in_idx": in_idx, "in_top": in_top, "mode": -1}
	_roof_cache[key] = c
	return c





static func _ceiling(reg: Dictionary) -> PackedByteArray:
	return reg["ceiling"] if reg.has("ceiling") else reg["floor"]




func _other_floor(rx: int, ry: int):
	for lv in 4:
		var c = _roof_cache.get(Vector3i(rx, ry, lv))
		if c != null:
			return c
	return null




func _region_masks(c: Dictionary, mode: int) -> void :
	if int(c["mode"]) == mode:
		return
	var cv: = PackedFloat32Array()
	cv.resize(4096)
	cv.fill(-1000000000.0)
	var sh: = cv.duplicate()
	var idx: PackedInt32Array = c["idx"]
	var storeys: PackedByteArray = c["storeys"]
	var heights: PackedFloat32Array = c["heights"]
	var in_idx: PackedInt32Array = c["in_idx"]
	var in_top: PackedFloat32Array = c["in_top"]
	for k in idx.size():
		var p: = (63 - (idx[k] & 63)) * 64 + (idx[k] >> 6)
		var y: float = 1000000000.0 if mode == 1 else heights[k] + STOREY * storeys[k]
		cv[p] = y
	for k in in_idx.size():
		var p: = (63 - (in_idx[k] & 63)) * 64 + (in_idx[k] >> 6)
		sh[p] = 1000000000.0 if mode == 1 else in_top[k]
		cv[p] = maxf(cv[p], sh[p])
	c["cover"] = Image.create_from_data(64, 64, false, Image.FORMAT_RF, cv.to_byte_array())
	c["shelter"] = Image.create_from_data(64, 64, false, Image.FORMAT_RF, sh.to_byte_array())
	c["mode"] = mode


func _push_wet() -> void :
	RenderingServer.global_shader_parameter_set("rain_wet", wet)
	RenderingServer.global_shader_parameter_set("rain_time", fmod(time, 1000.0))


func _audio(delta: float) -> void :
	_muffle = move_toward(_muffle, 1.0 if _indoors() else 0.0, delta * 1.5)
	if _lowpass != null:
		_lowpass.cutoff_hz = 20000.0 * pow(700.0 / 20000.0, _muffle)
	var vol: float = sfx.volume * sfx.ambience if sfx != null else 0.6
	var want: = level * vol * lerpf(1.0, 0.55, _muffle)
	if want < 0.01:
		if _rain_audio.playing:
			_rain_audio.stop()
		return
	if _rain_audio.stream == null:
		return
	if not _rain_audio.playing:
		_rain_audio.play(randf() * 120.0)
	_rain_audio.volume_db = linear_to_db(want * 0.9)



func _indoors() -> bool:
	var main: = get_parent()
	var pl = main.get("player") if main != null else null
	if pl == null or not pl.has_method("under_roof"):
		return false
	return pl.under_roof()



func _make_bus() -> void :
	var idx: = AudioServer.get_bus_index("Rain")
	if idx < 0:
		idx = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "Rain")
		AudioServer.set_bus_send(idx, "Master")
		_lowpass = AudioEffectLowPassFilter.new()
		_lowpass.cutoff_hz = 20000.0
		AudioServer.add_bus_effect(idx, _lowpass)
	else:
		for i in AudioServer.get_bus_effect_count(idx):
			if AudioServer.get_bus_effect(idx, i) is AudioEffectLowPassFilter:
				_lowpass = AudioServer.get_bus_effect(idx, i)
	_rain_audio.bus = "Rain"
	_thunder_audio.bus = "Rain"




func _storm(delta: float) -> void :
	var th: = float(gfx.p.get("thunder", 0.0))
	if th > 0.01 and level > 0.3:
		_next_bolt -= delta
		if _next_bolt <= 0.0:
			_next_bolt = randf_range(35.0, 80.0) / maxf(th, 0.2)
			_bolt_t = 0.0
			_thunder_in = randf_range(0.8, 4.5)
	if _thunder_in >= 0.0:
		_thunder_in -= delta
		if _thunder_in < 0.0:
			var vol: float = sfx.volume * sfx.ambience if sfx != null else 0.6
			_thunder_audio.pitch_scale = randf_range(0.8, 1.1)
			_thunder_audio.volume_db = linear_to_db(maxf(vol, 0.01) * 0.7)
			_thunder_audio.play()
	if _bolt_t >= 0.0:
		_bolt_t += delta
		var f: = _flash_curve(_bolt_t)
		if f > 0.0:
			_flashing = true
			var env: Environment = gfx.env
			env.background_energy_multiplier = 1.0 + f * 2.2
			env.ambient_light_energy = float(gfx.p["ambient_energy"]) * float(gfx.p["brightness"]) + f * 1.8
			gfx.sun.light_energy = float(gfx.p["sun_energy"]) + f * 1.6
		elif _flashing and _bolt_t > 0.5:
			_flashing = false
			_bolt_t = -1.0
			gfx.apply()
			gfx.env.background_energy_multiplier = 1.0



func _flash_curve(t: float) -> float:
	if t < 0.07:
		return 1.0
	if t < 0.13:
		return 0.1
	if t < 0.4:
		return 0.7 * (1.0 - (t - 0.13) / 0.27)
	return 0.0





func _load_rain_loop() -> AudioStream:
	var path: = preload("res://asset_path.gd").of("res://assets/sfx/rain_loop.ogg")
	if not FileAccess.file_exists(path):
		return null
	var s: = AudioStreamOggVorbis.load_from_file(path)
	if s != null:
		s.loop = true
	return s



func _make_thunder() -> AudioStreamWAV:
	var rate: = 22050
	var n: = rate * 6
	var rng: = RandomNumberGenerator.new()
	rng.seed = 5
	var bytes: = PackedByteArray()
	bytes.resize(n * 2)
	var lo: = 0.0
	var lo2: = 0.0
	for i in n:
		var t: = float(i) / float(rate)
		var w: = rng.randf() * 2.0 - 1.0
		lo += (w - lo) * 0.012
		lo2 += (lo - lo2) * 0.2
		var env: = minf(t / 0.35, 1.0) * exp( - t * 0.65) * (0.7 + 0.3 * sin(t * 9.0 + sin(t * 3.1) * 2.0))
		bytes.encode_s16(i * 2, int(clampf(lo2 * 9.0 * env, -1.0, 1.0) * 26000.0))
	var s: = AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.stereo = false
	s.data = bytes
	return s
