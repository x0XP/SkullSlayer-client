extends Node3D






const Bundle: = preload("res://asset_bundle.gd")
const WebColour: = preload("res://web_colour.gd")
const WebFiles: = preload("res://web_files.gd")
signal pose_changed
const GatherTools: = preload("res://gather_tools.gd")
const TICK_SECONDS: = 0.02
const FADE_SECONDS: = 0.18
const LEG_FADE_SECONDS: = 0.12

const LEG_LABELS: = [35, 47, 43, 76, 36, 39, 82, 38, 158, 40, 37, 57, 167, 46, 81, 48, 127, 33, 166, 42, 44, 126, 160, 34, 80, 45, 32, 83, 159, 77, 31]

var mi: MeshInstance3D
var lib: Dictionary = {}
var anims: = {}
var current: = ""
var time: = 0.0
var speed: = 1.0
var stepped: = false
var part_surfaces: = {}
var once: = false
var _loop_anim: = "ready"
var _span_anim: = ""
var _span: = Vector2.ZERO
var _span_phase: = 0.0
var _hold_age: = 0.0
var _loop_speed: = 1.0
var hold: = false
var once_end: = 0.0
var current_is_emote: = false

var prev: = ""
var prev_time: = 0.0
var fade: = 1.0

static var _libs: = {}
static var _path_libs: = {}
static var _meshes: = {}
static var _npc_bounds: = {}
static var _npc_bounds_loaded: = false
var _lib_name: = ""
static var _skin_shader: Shader
const OPAC_SOLID: = 0.98
const HEAD_SLOT: = 0
const CAPE_SLOT: = 1
const CAPE_LABELS: = [8, 9, 10, 11, 12, 13, 14, 15, 16]
const EYE_ALPHA: = 0.96
const BLENDED_GFX: = [361, 363, 367, 369, 1767]
const DARK_EFFECT: = 0.08
static var _hidden_mat: ShaderMaterial


static var PAGED: = OS.has_feature("android") or OS.get_environment("SKULL_ANIM_PAGED") == "1"
const AnimPages: = preload("res://anim_pages.gd")




static func _assets_dir() -> String:
	return preload("res://asset_path.gd").of("res://assets/")


static func _load_lib(lib_name: String) -> Dictionary:
	if _libs.has(lib_name):
		return _libs[lib_name]
	var base: = lib_name if lib_name.is_absolute_path() else _assets_dir() + lib_name

	var web: = OS.has_feature("web") and not lib_name.is_absolute_path() and WebFiles.want(base + ".json") != ""
	if web and lib_waiting(lib_name):
		return {}
	var meta = null
	if web:
		meta = JSON.parse_string(WebFiles.take(base + ".json").get_string_from_utf8())
	else:
		var f: = FileAccess.open(base + ".json", FileAccess.READ)
		if f == null:
			push_error("missing animation library " + base)
			return {}
		meta = JSON.parse_string(f.get_as_text())
	if typeof(meta) != TYPE_DICTIONARY:
		return {}
	var slot_count: int = int(meta["slot_count"])
	var frames: int = int(meta["frames"])
	var slots: = {}
	for k in meta["slots"]:
		slots[int(k)] = int(meta["slots"][k])
	var anims_out: = {}
	for anim_name in meta["anims"]:
		var a: Dictionary = meta["anims"][anim_name]
		var delays: = PackedInt32Array()
		for d in a["delays"]:
			delays.append(int(d))
		anims_out[anim_name] = {"delays": delays, "start": int(a["start"]), "count": int(a["count"]), "loop": a["loop"], "seq": int(a.get("seq", -1))}
	if PAGED and frames > MAX_TILE_ROWS:
		return _load_paged(lib_name, base, meta, slots, anims_out)
	var img: Image
	var web_bin: = web and WebFiles.want(base + ".bin") == "+"
	var bytes: = WebFiles.take(base + ".bin") if web_bin else Bundle.joined(base + ".bin")
	var base_ok: = frames > 0 and bytes.size() == slot_count * 3 * 8 * frames
	var extra: = _add_clips(base, meta, anims_out) if base_ok else PackedByteArray()
	var total: = frames + extra.size() / (slot_count * 3 * 8)
	if base_ok:
		img = _tiled(slot_count * 3, total, bytes, extra)
	else:

		var row: = Image.create(slot_count * 3, 1, false, Image.FORMAT_RGBAF)
		for s in slot_count:
			row.set_pixel(s * 3, 0, Color(1, 0, 0, 0))
			row.set_pixel(s * 3 + 1, 0, Color(0, 1, 0, 0))
			row.set_pixel(s * 3 + 2, 0, Color(0, 0, 1, 0))
		img = row
	var tex: = ImageTexture.create_from_image(img)
	tex.set_meta("tiles", maxi(1, img.get_width() / (slot_count * 3)))
	var out: = {"tex": tex, "slots": slots, "anims": anims_out, "frames": total if base_ok else frames}
	if base_ok:
		out["bin"] = base + ".bin"
		out["row"] = slot_count * 3 * 8
		out["bin_frames"] = frames
		out["extra"] = extra
		if web_bin:
			out["bin_frames"] = 0
			out["extra"] = bytes + extra
	_libs[lib_name] = out
	return out




static func lib_waiting(lib_name: String) -> bool:
	if not OS.has_feature("web") or lib_name.is_absolute_path() or _libs.has(lib_name):
		return false
	var base: = _assets_dir() + lib_name
	var a: = WebFiles.want(base + ".json")
	var b: = WebFiles.want(base + ".bin")
	return a == "-" or b == "-"




static func _load_paged(lib_name: String, base: String, meta: Dictionary, slots: Dictionary, anims_out: Dictionary) -> Dictionary:
	var frames: = int(meta["frames"])
	var extra: = _add_clips(base, meta, anims_out)
	var total: = frames + extra.size() / (int(meta["slot_count"]) * 3 * 8)
	var pager: = AnimPages.new(meta, anims_out, base + ".bin", frames, extra, total)
	var out: = {"tex": pager.map, "slots": slots, "anims": anims_out, "frames": total, "pager": pager, 
		"bin": base + ".bin", "row": int(meta["slot_count"]) * 3 * 8, "bin_frames": frames, "extra": extra}
	_libs[lib_name] = out
	return out



static func bind_anim(m: ShaderMaterial, tex: Texture2D) -> void :
	m.set_shader_parameter("anim_tex", tex)
	m.set_shader_parameter("anim_tiles", int(tex.get_meta("tiles", 1)))
	if tex.has_meta("pages"):
		m.set_shader_parameter("anim_pages", tex.get_meta("pages"))
		m.set_shader_parameter("anim_paged", true)






static func _add_clips(base: String, meta: Dictionary, anims: Dictionary) -> PackedByteArray:
	var dir: = base + ".d"
	var names: = Array(Bundle.names_in(dir))
	if DirAccess.dir_exists_absolute(dir):
		names.append_array(Array(DirAccess.get_files_at(dir)))
	var clips: = {}
	for n in names:
		if String(n).ends_with(".json"):
			clips[String(n).trim_suffix(".json")] = true
	var order: Array = clips.keys()
	order.sort()
	var extra: = PackedByteArray()
	if order.is_empty():
		return extra
	var slot_count: = int(meta["slot_count"])
	var row: = slot_count * 3 * 8
	var labels: Array = (meta["slots"] as Dictionary).keys()
	labels.sort_custom( func(a, b): return int(meta["slots"][a]) < int(meta["slots"][b]))
	var slots_sha: = ",".join(PackedStringArray(labels)).sha256_text()
	var start: = int(meta["frames"])
	for clip_name in order:
		if anims.has(clip_name):
			continue
		var c = JSON.parse_string(Bundle.text(dir + "/" + clip_name + ".json"))
		var data: = Bundle.bytes(dir + "/" + clip_name + ".bin")
		if not (c is Dictionary) or not (c.get("delays") is Array):
			push_error("animation clip %s/%s: unreadable json, left out" % [dir, clip_name])
			continue
		var count: = int(c.get("count", 0))
		if int(c.get("slot_count", -1)) != slot_count or str(c.get("slots", "")) != slots_sha:
			push_error("animation clip %s/%s: baked for another skeleton (slots), left out" % [dir, clip_name])
			continue
		if count <= 0 or (c["delays"] as Array).size() != count or data.size() != count * row:
			push_error("animation clip %s/%s: %d bytes for %d frames, expected %d, left out" % [dir, clip_name, data.size(), count, count * row])
			continue
		var delays: = PackedInt32Array()
		for d in c["delays"]:
			delays.append(int(d))
		anims[clip_name] = {"delays": delays, "start": start, "count": count, "loop": c.get("loop", true), "seq": int(c.get("seq", -1))}
		extra.append_array(data)
		start += count
	return extra





const MAX_TILE_ROWS: = 4096



static func _tiled(w: int, frames: int, bytes: PackedByteArray, extra: = PackedByteArray()) -> Image:
	var rb: = w * 8
	if frames <= MAX_TILE_ROWS:
		return Image.create_from_data(w, frames, false, Image.FORMAT_RGBAH, bytes + extra if not extra.is_empty() else bytes)
	var tiles: = (frames + MAX_TILE_ROWS - 1) / MAX_TILE_ROWS
	var rows: = (frames + tiles - 1) / tiles
	var own: = bytes.size() / rb
	var blank: = PackedByteArray()
	blank.resize(rb)
	var out: = PackedByteArray()
	for r in rows:
		for t in tiles:
			var src: = t * rows + r
			if src < own:
				out.append_array(bytes.slice(src * rb, (src + 1) * rb))
			elif src < frames:
				out.append_array(extra.slice((src - own) * rb, (src - own + 1) * rb))
			else:
				out.append_array(blank)
	return Image.create_from_data(w * tiles, rows, false, Image.FORMAT_RGBAH, out)



static func clear_caches() -> void :
	_libs.clear()
	_meshes.clear()
	preload("res://character_body_mesh.gd").cache.clear()


static var _one_holder: = {0: RefCounted.new()}
static var _npc_idle: = {}






static func trim_npcs(keep: int, most: = 8) -> void :
	var picks: Dictionary = preload("res://pose_pick.gd")._surfaces
	var cached: = _holders(_one_holder, 0)
	var now: = Time.get_ticks_msec()
	var idle: Array = []
	for key: String in _meshes:
		if not (key.begins_with("npcpack:") or key.contains("/npc/npc_") or key.contains("@npc")):
			continue
		if _holders(_meshes, key) > cached + (1 if picks.has(_meshes[key]) else 0):
			_npc_idle.erase(key)
			continue
		if not _npc_idle.has(key):
			_npc_idle[key] = now
		idle.append(key)
	if idle.size() <= keep:
		return
	idle.sort_custom( func(a, b): return int(_npc_idle[a]) < int(_npc_idle[b]))
	var pack = preload("res://npc_pack.gd")._shared
	for key: String in idle.slice(0, mini(most, idle.size() - keep)):
		picks.erase(_meshes[key])
		_meshes.erase(key)
		_npc_idle.erase(key)
		if pack != null and key.begins_with("npcpack:"):
			var type: = key.trim_prefix("npcpack:")
			pack.forget(int(type) if type.is_valid_int() else type)
	for lib_name: String in _libs.keys():
		if lib_name.begins_with("npcanim/") and _holders(_libs[lib_name], "tex") <= cached:
			_libs.erase(lib_name)


static func _holders(d: Dictionary, key) -> int:
	return (d[key] as RefCounted).get_reference_count()


static func _shader() -> Shader:
	if _skin_shader == null:
		_skin_shader = Shader.new()
		var code: = "\r\nshader_type spatial;\r\nrender_mode cull_disabled;\r\n\r\nuniform sampler2D anim_tex : filter_nearest, repeat_disable;\r\nuniform int anim_tiles = 1;                 // the frames' texture is cut into this many tiles side by side (see _tiled)\r\nuniform bool anim_paged = false;            // anim_pages.gd: anim_tex maps a frame to a pool row, anim_pages holds the rows\r\nuniform sampler2DArray anim_pages : filter_nearest, repeat_disable;\r\nconst int PAGE_ROWS = 256;                  // anim_pages.gd ROWS\r\nuniform vec3 rs = vec3(0.0078125);\r\nuniform vec4 pose_a = vec4(0.0);            // frame, next frame, blend, weight (local/fallback; remote actors use pose_buffer)\r\nuniform vec4 pose_b = vec4(0.0);            // the animation being faded out\r\nuniform sampler2D pose_buffer : filter_nearest, repeat_disable;\r\nuniform int pose_slot = -1;\r\nvec4 actor_pose(int column, vec4 fallback_pose) {\r\n\treturn pose_slot >= 0 ? texelFetch(pose_buffer, ivec2(column, pose_slot), 0) : fallback_pose;\r\n}\r\nuniform vec4 cape_a = vec4(0.0);   // a ridden mount's wind on the cape (character.gd _update_cape): its pose, moved by cape_fix onto the neck\r\nuniform mat4 cape_fix = mat4(1.0);\r\nuniform vec4 legs_a = vec4(0.0);   // a second animation for the legs only (frame, next frame, blend, weight): walking while shooting\r\nuniform vec3 upper_shift = vec3(0.0);   // ... and how far the rest of the body moves to stand on those legs' hips (eating while sitting: Seats.kt)\r\nuniform vec3 hit_flash = vec3(0.0);         // the glow of a hit (impact.gd, `flash` below)\r\n// the Cosmetics Store's eyes (set_eyes, cosmetics_fx.gd): the head's eye faces (marked EYE_ALPHA by compose) lit in a colour, one an eye\r\nuniform int eye_mode = 0;                   // 0 their own colour, 1 glowing, 2 dark sockets with a pinpoint\r\nuniform vec3 eye_l = vec3(1.0);             // the colour of the eye on the model's -x side, and of the +x one\r\nuniform vec3 eye_r = vec3(1.0);\r\nuniform vec3 eye_cl = vec3(-4.0, -183.0, -17.0);      // the eyes' centres in the model (the cache's units), for the sockets' pinpoints\r\nuniform vec3 eye_cr = vec3(4.0, -183.0, -17.0);\r\nuniform float eye_size = 3.0;               // an eye's half width (the cache's units): the iris and pupil are drawn across it\r\nuniform int eye_pupil = 0;                  // the pupil: 0 round, 1 a slit (a dragon's), 2 a pinpoint\r\nuniform float eye_pupil_r = 0.3;            // its size, of the eye's half width\r\nuniform float eye_dark = 0.0;               // 1: a black iris with a ring in the colour (Void Stare)\r\nuniform float eye_glow = 1.6;               // how bright the iris glows\r\nuniform float eye_pulse = 0.12;             // a slow pulse of the glow (of 1)\r\nuniform float eye_flicker = 0.0;            // a fire's flicker (of 1)\r\nuniform int eye_iris = 0;                   // the iris: 0 plain, 1 night sky with twinkling stars, 2 spiral, 3 clockwork, 4 glitch, 5 rainbow wheel\r\nuniform vec3 eye_c2 = vec3(1.0);            // the iris pattern's second colour (the spiral's other arm, the sky's stars, the glitch's other layer)\r\nuniform vec3 eye_pc = vec3(0.0);            // the pupil's colour (black when 0) and how brightly it glows\r\nuniform float eye_pe = 0.0;\r\nuniform float eye_speed = 2.4;              // the glow pulse's speed (Vital Gaze: faster when you are low)\r\nuniform vec4 tint = vec4(0.0);              // OSRS's actor tint: weight / 128 (alpha) of this colour over the model (`set_tint` below)\r\n// metres the model is drawn towards the camera (depth only): a cape over body armour. The game draws a player's faces back to\r\n// front, so a cape whose top sits a little inside a platebody's back still covers it; a depth buffer would show the platebody.\r\nuniform float pull = 0.0;\r\ninstance uniform float actor_floor_y = -1.0e9;\r\nuniform bool recolor = false;               // a worn item on a player with a look (set_look): faces of the colour re_from[i] are drawn re_to[i], as the game recolours what is worn\r\nuniform vec3 re_from[7];\r\nuniform vec3 re_to[7];\r\nuniform float stow = 0.0;                   // a stowed weapon (sheathe.gd): 0 in the hand, 1 stowed, between while it is drawn or put away\r\nuniform int stow_slot = 0;                  // the animation slot of the label it is stowed on\r\nuniform mat4 stow_xf;                       // the move from the hand to the stowed place, in model space before skinning\r\nvarying vec3 objp;                         // model space position (before skinning), for procedural textures\r\n\r\n// The Cosmetics Store's eye looks (cosmetics_fx.gd EYE_STYLES): the pupils that are pictures (8 x 8 pixels, a row an int, the left pixel the top bit)\r\nconst int PUP_HEART[8] = int[8](0, 0, 54, 126, 60, 24, 0, 0);\r\nconst int PUP_STAR[8] = int[8](0, 0, 24, 60, 60, 24, 0, 0);\r\nfloat eye_hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }\r\nvec3 eye_hue(float h) { return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }\r\n\r\n// Lava (the fire cape): glowing cells split by dark cracks, two layers flowing against each other, a slow heat pulse, hot yellow\r\n// cores and a hotter hem. Faces flagged textured carry alpha < 0.9. Emissive (HDR) so the bloom makes it glow.\r\nvec2 hash2(vec2 p) {\r\n\tp = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));\r\n\treturn fract(sin(p) * 43758.5453);\r\n}\r\n\r\n// x = distance to the nearest cell centre, y = gap between the nearest two (small at the cell borders)\r\nvec2 cells(vec2 uv, float t) {\r\n\tvec2 g = floor(uv);\r\n\tvec2 f = fract(uv);\r\n\tfloat d1 = 8.0;\r\n\tfloat d2 = 8.0;\r\n\tfor (int j = -1; j <= 1; j++) {\r\n\t\tfor (int i = -1; i <= 1; i++) {\r\n\t\t\tvec2 o = vec2(float(i), float(j));\r\n\t\t\tvec2 h = 0.5 + 0.5 * sin(t + 6.2831 * hash2(g + o));\r\n\t\t\tfloat d = length(o + h - f);\r\n\t\t\tif (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }\r\n\t\t}\r\n\t}\r\n\treturn vec2(d1, d2 - d1);\r\n}\r\n\r\nvec3 lava(vec3 op) {\r\n\tvec2 p = op.xy * 0.05;\r\n\tp += 0.07 * vec2(sin(op.y * 0.09 + TIME * 0.9), cos(op.x * 0.11 + TIME * 0.7));       // heat shimmer\r\n\tvec2 a = cells(p + vec2(0.0, TIME * 0.05), TIME * 0.6);                                 // big slow cells\r\n\tvec2 b = cells(p * 2.1 + vec2(TIME * 0.035, -TIME * 0.04) + 3.7, TIME * 0.9);          // small fast ones, flowing the other way\r\n\tfloat crack = smoothstep(0.0, 0.2, a.y) * smoothstep(0.0, 0.14, b.y * 1.4);\r\n\tfloat core = smoothstep(0.5, 0.05, a.x);\r\n\tfloat hem = smoothstep(-60.0, -30.0, op.y);                                              // the lower edge burns hotter\r\n\tvec3 crust = vec3(0.30, 0.02, 0.0);\r\n\tvec3 orange = vec3(1.0, 0.36, 0.03);\r\n\tvec3 yellow = vec3(1.0, 0.82, 0.18);\r\n\tvec3 c = mix(crust, orange, crack);\r\n\tc = mix(c, yellow, core * crack * (0.55 + 0.25 * sin(TIME * 1.6 + a.x * 9.0)) + hem * 0.35 * crack);\r\n\treturn c;\r\n}\r\n\r\nvec3 skin_frame(vec3 p, int slot, int frame) {\r\n\tvec4 r0;\r\n\tvec4 r1;\r\n\tvec4 r2;\r\n\tivec2 sz = textureSize(anim_tex, 0);\r\n\tif (anim_paged) {\r\n\t\tint row = int(texelFetch(anim_tex, ivec2(frame % sz.x, frame / sz.x), 0).r);\r\n\t\tivec3 at = ivec3(slot * 3, row % PAGE_ROWS, row / PAGE_ROWS);\r\n\t\tr0 = texelFetch(anim_pages, at, 0);\r\n\t\tr1 = texelFetch(anim_pages, at + ivec3(1, 0, 0), 0);\r\n\t\tr2 = texelFetch(anim_pages, at + ivec3(2, 0, 0), 0);\r\n\t} else {\r\n\t\tint tile = frame / sz.y;\r\n\t\tint x = slot * 3 + tile * (sz.x / anim_tiles);\r\n\t\tint y = frame - tile * sz.y;\r\n\t\tr0 = texelFetch(anim_tex, ivec2(x, y), 0);\r\n\t\tr1 = texelFetch(anim_tex, ivec2(x + 1, y), 0);\r\n\t\tr2 = texelFetch(anim_tex, ivec2(x + 2, y), 0);\r\n\t}\r\n\treturn vec3(dot(r0.xyz, p) + r0.w, dot(r1.xyz, p) + r1.w, dot(r2.xyz, p) + r2.w);\r\n}\r\n\r\nvec3 skin_pose(vec3 p, int slot, vec4 pose) {\r\n\treturn mix(skin_frame(p, slot, int(pose.x)), skin_frame(p, slot, int(pose.y)), pose.z);\r\n}\r\n\r\nvoid vertex() {\r\n\tvec4 draw_a = actor_pose(0, pose_a);\r\n\tvec4 draw_b = actor_pose(1, pose_b);\r\n\tint slot = int(UV.x + 0.5);\r\n\tobjp = VERTEX;\r\n\tif (recolor) {\r\n\t\tfor (int i = 0; i < 7; i++) {\r\n\t\t\tif (all(lessThan(abs(COLOR.rgb - re_from[i]), vec3(0.006)))) {\r\n\t\t\t\tCOLOR.rgb = re_to[i];\r\n\t\t\t\tbreak;\r\n\t\t\t}\r\n\t\t}\r\n\t}\r\n\tvec3 q = VERTEX;\r\n\tif (stow < 0.999 && draw_a.w + draw_b.w > 0.001) {\r\n\t\tq = skin_pose(VERTEX, slot, draw_a) * draw_a.w;\r\n\t\tif (draw_b.w > 0.0) {\r\n\t\t\tq += skin_pose(VERTEX, slot, draw_b) * draw_b.w;\r\n\t\t}\r\n\t}\r\n\tif (stow > 0.001) {\r\n\t\tvec3 sp = (stow_xf * vec4(VERTEX, 1.0)).xyz;           // (stowed: moved first, then skinned to the stow label instead of the hand's)\r\n\t\tvec3 qs = sp;\r\n\t\tif (draw_a.w + draw_b.w > 0.001) {\r\n\t\t\tqs = skin_pose(sp, stow_slot, draw_a) * draw_a.w;\r\n\t\t\tif (draw_b.w > 0.0) {\r\n\t\t\t\tqs += skin_pose(sp, stow_slot, draw_b) * draw_b.w;\r\n\t\t\t}\r\n\t\t}\r\n\t\tq = stow > 0.999 ? qs : mix(q, qs, stow);\r\n\t}\r\n\tif (cape_a.w > 0.001 && UV.y > 1.5) {\r\n\t\tq = mix(q, (cape_fix * vec4(skin_pose(VERTEX, slot, cape_a), 1.0)).xyz, cape_a.w);       // a cape label: the wind's pose, on this neck\r\n\t}\r\n\tif (legs_a.w > 0.001 && UV.y > 0.5 && UV.y < 1.5) {\r\n\t\tq = mix(q, skin_pose(VERTEX, slot, legs_a), legs_a.w);       // a leg label: the legs animation takes over\r\n\t} else if (legs_a.w > 0.001) {\r\n\t\tq += upper_shift * legs_a.w;       // the rest: onto the legs' hips (zero unless sitting)\r\n\t}\r\n\tVERTEX = vec3(q.x, -q.y, -q.z) * rs;\r\n\tvec4 vp = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);\r\n\tvp.xyz -= normalize(vp.xyz) * pull;\r\n\tPOSITION = PROJECTION_MATRIX * vp;\r\n}\r\n\r\nvoid fragment() {\r\n\tif (INV_VIEW_MATRIX[3].y < actor_floor_y && (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y < actor_floor_y + 0.001) { discard; }\r\n\tvec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));\r\n\tif (dot(n, VIEW) < 0.0) { n = -n; }\r\n\tNORMAL = n;\r\n\tif (COLOR.a < 0.9) {\r\n\t\tvec3 l = lava(objp);\r\n\t\tfloat pulse = 0.85 + 0.15 * sin(TIME * 1.4 + objp.y * 0.05);\r\n\t\tALBEDO = l * l * 0.15;\r\n\t\tEMISSION = l * l * 2.2 * pulse + hit_flash;\r\n\t} else {\r\n\t\tALBEDO = pow(COLOR.rgb, vec3(2.2));\r\n\t\tEMISSION = hit_flash;\r\n\t}\r\n\tif (eye_mode > 0 && COLOR.a > 0.955 && COLOR.a < 0.965) {          // (an eye face of the head: EYE_ALPHA)\r\n\t\t// an iris in the colour with a dark pupil and a white glint, in chunky pixels (8 across an eye) to stay in the game's look\r\n\t\tbool left = objp.x < 0.0;\r\n\t\tvec3 c = pow(left ? eye_l : eye_r, vec3(2.2));\r\n\t\tvec2 q = (objp.xy - (left ? eye_cl : eye_cr).xy) / max(eye_size, 0.5);\r\n\t\tq = (floor(q * 4.0) + 0.5) / 4.0;\r\n\t\tfloat r = length(q);\r\n\t\tfloat side = left ? 0.0 : 1.7;\r\n\t\tfloat beat = floor(TIME * 10.0) + side * 13.0;\r\n\t\tfloat glow = 1.0 + eye_pulse * sin(TIME * eye_speed + side) + eye_flicker * (fract(sin(beat * 91.7) * 43758.5453) - 0.5);\r\n\t\tivec2 cell = ivec2(floor(q * 4.0)) + ivec2(4);                  // (the eye's pixel, 0 - 7 across and down)\r\n\t\tbool inside = cell.x >= 0 && cell.x < 8 && cell.y >= 0 && cell.y < 8;\r\n\t\tfloat pupil = step(r, eye_pupil_r);\r\n\t\tif (eye_pupil == 1) {\r\n\t\t\tpupil = step(abs(q.x), eye_pupil_r * 0.45) * step(abs(q.y), 0.8);\r\n\t\t} else if (eye_pupil == 3) {                                  // (a heart)\r\n\t\t\tpupil = inside ? float((PUP_HEART[cell.y] >> (7 - cell.x)) & 1) : 0.0;\r\n\t\t} else if (eye_pupil == 4) {                                  // (a four point star)\r\n\t\t\tpupil = inside ? float((PUP_STAR[cell.y] >> (7 - cell.x)) & 1) : 0.0;\r\n\t\t} else if (eye_pupil == 5) {                                  // (a crosshair: a ring that tightens and eases, four ticks, a dot)\r\n\t\t\tfloat ring = 0.46 + 0.1 * step(0.0, sin(TIME * 2.6));\r\n\t\t\tpupil = max(step(ring, r) * step(r, ring + 0.24), max(min(step(abs(q.x), 0.13) + step(abs(q.y), 0.13), 1.0) * step(ring + 0.24, r) * step(r, 1.05), step(r, 0.2)));\r\n\t\t}\r\n\t\tfloat glint = step(length(q - vec2(-0.375, -0.375)), 0.2) * (1.0 - pupil);\r\n\t\tif (eye_mode == 2) {                                      // (sockets: dark and hollow, a pinpoint glowing in the middle)\r\n\t\t\tALBEDO = vec3(0.004);\r\n\t\t\tEMISSION = c * 3.5 * glow * pupil + hit_flash;\r\n\t\t} else {\r\n\t\t\tvec3 iris = mix(c, vec3(0.012), eye_dark);\r\n\t\t\tiris = mix(iris, c * 1.3, eye_dark * step(0.5, r));     // (Void Stare: the black iris's ring in the colour)\r\n\t\t\tfloat boost = 1.0;\r\n\t\t\tvec3 c2 = pow(eye_c2, vec3(2.2));\r\n\t\t\tfloat ang = atan(q.y, q.x) / 6.2832;\r\n\t\t\tif (eye_iris == 0) {\r\n\t\t\t\tiris *= 1.0 - 0.35 * step(0.75, r) * (1.0 - eye_dark);  // (a darker rim round the iris)\r\n\t\t\t} else if (eye_iris == 1) {                               // (night sky: the odd pixel a twinkling star)\r\n\t\t\t\tfloat h = eye_hash(vec2(cell));\r\n\t\t\t\tif (h > 0.9) {\r\n\t\t\t\t\tiris = c2 * (0.55 + 0.45 * sin(TIME * 3.0 + h * 60.0));\r\n\t\t\t\t\tboost = 2.2;\r\n\t\t\t\t}\r\n\t\t\t} else if (eye_iris == 2) {                               // (a spiral of two colours, turning slowly)\r\n\t\t\t\tiris = fract(ang * 2.0 + r * 1.8 - TIME * 0.25) < 0.5 ? c : c2;\r\n\t\t\t} else if (eye_iris == 3) {                               // (brass: teeth round the rim, a dark band, a hand that ticks)\r\n\t\t\t\tiris = c * 0.9;\r\n\t\t\t\tif (r > 0.9) {\r\n\t\t\t\t\tiris = mod(floor((ang + 0.5) * 12.0), 2.0) < 1.0 ? c * 0.55 : c;\r\n\t\t\t\t} else if (r > 0.7) {\r\n\t\t\t\t\tiris = c * 0.45;\r\n\t\t\t\t}\r\n\t\t\t\tfloat hand = floor(TIME) * 0.5236;\r\n\t\t\t\tvec2 dir = vec2(sin(hand), -cos(hand));\r\n\t\t\t\tfloat along = dot(q, dir);\r\n\t\t\t\tif ((along > 0.0 && along < 0.7 && length(q - dir * along) < 0.16) || r < 0.2) {\r\n\t\t\t\t\tiris = c * 0.2;\r\n\t\t\t\t}\r\n\t\t\t} else if (eye_iris == 4) {                               // (glitch: a row now and then in the other colour or gone)\r\n\t\t\t\tfloat row = eye_hash(vec2(float(cell.y), floor(TIME * 8.0) + side));\r\n\t\t\t\tiris = row > 0.82 ? c2 : (row < 0.1 ? vec3(0.004) : c);\r\n\t\t\t} else if (eye_iris == 5) {                               // (a colour wheel that turns)\r\n\t\t\t\tiris = mix(pow(eye_hue(ang + 0.5 + TIME * 0.12), vec3(2.2)), vec3(1.0), 0.2);\r\n\t\t\t}\r\n\t\t\tvec3 pc = pow(eye_pc, vec3(2.2));\r\n\t\t\tALBEDO = mix(iris * 0.45, pc * 0.45 + vec3(0.002), pupil) + vec3(0.6) * glint;\r\n\t\t\tEMISSION = mix(iris * eye_glow * glow * boost, pc * eye_pe, pupil) + vec3(1.6) * glint + hit_flash;\r\n\t\t}\r\n\t}\r\n\tALBEDO = mix(ALBEDO, pow(tint.rgb, vec3(2.2)), tint.a);\r\n\tROUGHNESS = 1.0;\r\n}\r\n"






























































































































































































































































		if OS.has_feature("web"):



			code = code.replace("instance uniform float actor_floor_y", "uniform float actor_floor_y")
		WebColour.set_code(_skin_shader, code)
	return _skin_shader




static var _effect_shaders: = {}


static func _effect_shader(additive: bool) -> Shader:
	if not _effect_shaders.has(additive):
		var code: String = WebColour.code_of(_shader())
		code = code.replace("render_mode cull_disabled;", 
			"render_mode cull_disabled, unshaded, depth_draw_never, shadows_disabled, fog_disabled%s;" % (", blend_add" if additive else ""))
		code = code.replace("uniform float pull = 0.0;", """uniform float pull = 0.0;
uniform bool animated_alpha = false;
uniform sampler2D alpha_tex : filter_nearest, repeat_disable;
float effect_alpha(vec4 pose, int face) {
	return mix(texelFetch(alpha_tex, ivec2(face, int(pose.x)), 0).r,
		texelFetch(alpha_tex, ivec2(face, int(pose.y)), 0).r, pose.z);
}
""")
		code = code.substr(0, code.find("void fragment()")) + """void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * %s;
	vec4 draw_a = actor_pose(0, pose_a);
	vec4 draw_b = actor_pose(1, pose_b);
	ALPHA = animated_alpha ? effect_alpha(draw_a, int(UV2.x + 0.5)) * draw_a.w + effect_alpha(draw_b, int(UV2.x + 0.5)) * draw_b.w : COLOR.a;
}
""" %("1.7" if additive else "1.0")
		var sh: = Shader.new()
		WebColour.set_code(sh, code)
		_effect_shaders[additive] = sh
	return _effect_shaders[additive]


static func _effect_material(tex: Texture2D, rs: Vector3, additive: bool, opacity: Texture2D = null) -> ShaderMaterial:
	var m: = ShaderMaterial.new()
	m.shader = _effect_shader(additive)
	bind_anim(m, tex)
	m.set_shader_parameter("rs", rs)
	if opacity != null:
		m.set_shader_parameter("animated_alpha", true)
		m.set_shader_parameter("alpha_tex", opacity)
	m.render_priority = 5
	return m



static var _multi_shader: Shader


static func _shader_multi() -> Shader:
	if _multi_shader == null:
		var code: String = WebColour.code_of(_shader())
		var a: = code.find("void vertex() {")
		var b: = code.find("void fragment()")
		code = code.substr(0, a) + """void vertex() {
	vec4 draw_a = actor_pose(0, pose_a);
	vec4 draw_b = actor_pose(1, pose_b);
	objp = VERTEX;
	vec3 q = VERTEX;
	if (draw_a.w + draw_b.w > 0.001) {
		vec3 qa = vec3(0.0);
		vec3 qb = vec3(0.0);
		float tw = 0.0;
		for (int i = 0; i < 4; i++) {
			float w = CUSTOM1[i];
			if (w > 0.0) {
				int s = int(CUSTOM0[i] + 0.5);
				tw += w;
				qa += skin_pose(VERTEX, s, draw_a) * w;
				if (draw_b.w > 0.0) {
					qb += skin_pose(VERTEX, s, draw_b) * w;
				}
			}
		}
		if (tw > 0.001) {          // (a vertex with no bones, an unskinned part of a loc, keeps its bind pose)
			q = qa * draw_a.w + qb * draw_b.w;
		}
	}
	VERTEX = vec3(q.x, -q.y, -q.z) * rs;
}

""" + code.substr(b)
		_multi_shader = Shader.new()
		WebColour.set_code(_multi_shader, code)
	return _multi_shader


static func _material(tex: Texture2D, rs: Vector3, multi: = false) -> ShaderMaterial:
	var m: = ShaderMaterial.new()
	m.shader = _shader_multi() if multi else _shader()
	bind_anim(m, tex)
	m.set_shader_parameter("rs", rs)
	return m






static var _translucent_shaders: = {}


static func _translucent_shader(multi: bool, depth_only: = false) -> Shader:
	var key: = Vector2i(int(multi), int(depth_only))
	if not _translucent_shaders.has(key):
		var code: String = WebColour.code_of(_shader_multi() if multi else _shader())
		code = code.substr(0, code.find("void fragment()")) + "void fragment() {\r\n\tif (INV_VIEW_MATRIX[3].y < actor_floor_y && (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y < actor_floor_y + 0.001) { discard; }\r\n\tvec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));\r\n\tif (dot(n, VIEW) < 0.0) { n = -n; }\r\n\tNORMAL = n;\r\n\tALBEDO = pow(COLOR.rgb, vec3(2.2));\r\n\tEMISSION = hit_flash;\r\n\tALBEDO = mix(ALBEDO, pow(tint.rgb, vec3(2.2)), tint.a);\r\n\tROUGHNESS = 1.0;\r\n\tALPHA = COLOR.a;\r\n}\r\n"











		if depth_only:

			code = code.replace("render_mode cull_disabled;", "render_mode cull_disabled, blend_mul, depth_draw_always, unshaded, fog_disabled, shadows_disabled;")
			code = code.substr(0, code.find("void fragment()")) + "void fragment() { if (INV_VIEW_MATRIX[3].y < actor_floor_y && (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y < actor_floor_y + 0.001) { discard; } ALBEDO = vec3(1.0); }\n"
		var sh: = Shader.new()
		WebColour.set_code(sh, code)
		_translucent_shaders[key] = sh
	return _translucent_shaders[key]





static func _translucent_material(tex: Texture2D, rs: Vector3, multi: = false, front_only: = false, frame_alpha: Texture2D = null, part: = -1) -> ShaderMaterial:
	if part < 0:
		part = 1 if frame_alpha != null and not front_only else 0
	var m: = ShaderMaterial.new()
	m.shader = _translucent_shader(multi, front_only)
	if frame_alpha != null:
		m.shader = _frame_alpha_shader(m.shader, part)
		m.set_shader_parameter("frame_alpha_tex", frame_alpha)
	bind_anim(m, tex)
	m.set_shader_parameter("rs", rs)
	if front_only:
		var colour: = _translucent_material(tex, rs, multi, false, frame_alpha, 0)
		colour.render_priority = 1
		m.next_pass = colour
	elif part == 1:
		m.next_pass = _translucent_material(tex, rs, multi, false, frame_alpha, 2)
	return m






static var _frame_alpha_shaders: = {}




static func _frame_alpha_shader(base: Shader, part: = 0) -> Shader:
	var key: = base.get_instance_id() * 4 + part
	if not _frame_alpha_shaders.has(key):
		var code: = WebColour.code_of(base).replace("uniform float pull = 0.0;", """uniform float pull = 0.0;
uniform sampler2D frame_alpha_tex : filter_nearest, repeat_disable;
float frame_alpha_at(vec4 pose, int face) {
	return texelFetch(frame_alpha_tex, ivec2(face, int(pose.x)), 0).r;
}
float frame_alpha(float rest, int face) {
	vec4 pa = actor_pose(0, pose_a);
	vec4 pb = actor_pose(1, pose_b);
	float w = pa.w + pb.w;
	if (w < 0.001) { return rest; }
	float a = frame_alpha_at(pa, face) * pa.w;
	if (pb.w > 0.0) { a += frame_alpha_at(pb, face) * pb.w; }
	return a / w;
}
""")
		code = code.replace("void fragment() {", "void fragment() {\n\tfloat face_alpha = frame_alpha(COLOR.a, int(UV2.x + 0.5));\n\tif (face_alpha < 0.02) { discard; }")
		if part == 1:
			code = code.replace("if (face_alpha < 0.02) { discard; }", "if (face_alpha < 0.998) { discard; }").replace("ALPHA = COLOR.a;", "")
		else:
			if part == 2:
				code = code.replace("if (face_alpha < 0.02) { discard; }", "if (face_alpha < 0.02 || face_alpha >= 0.998) { discard; }")
			code = code.replace("ALPHA = COLOR.a;", "ALPHA = face_alpha;")
		var sh: = Shader.new()
		WebColour.set_code(sh, code)
		_frame_alpha_shaders[key] = sh
	return _frame_alpha_shaders[key]




static var _image_shader_code: Shader
static var _glow_shader_code: Shader
static var _lava_shader_code: Shader
static var _cache_tex_shader: Shader
static var _images: = {}


static func _image_shader() -> Shader:
	if _image_shader_code == null:
		var code: String = WebColour.code_of(_shader())
		code = code.replace("varying vec3 objp;", """varying vec3 objp;
uniform sampler2D skin_img : source_color, filter_linear_mipmap, repeat_disable;""")
		code = code.substr(0, code.find("void fragment()")) + "void fragment() {\r\n\tif (INV_VIEW_MATRIX[3].y < actor_floor_y && (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y < actor_floor_y + 0.001) { discard; }\r\n\tvec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));\r\n\tif (dot(n, VIEW) < 0.0) { n = -n; }\r\n\tNORMAL = n;\r\n\tALBEDO = texture(skin_img, UV2).rgb;\r\n\tEMISSION = hit_flash;\r\n\tALBEDO = mix(ALBEDO, pow(tint.rgb, vec3(2.2)), tint.a);\r\n\tROUGHNESS = 1.0;\r\n}\r\n"










		_image_shader_code = Shader.new()
		WebColour.set_code(_image_shader_code, code)
	return _image_shader_code






static func _glow_image_shader() -> Shader:
	if _glow_shader_code == null:
		var code: String = WebColour.code_of(_image_shader())
		code = code.replace("filter_linear_mipmap, repeat_disable;", "filter_linear_mipmap, repeat_disable;\nuniform sampler2D glow_img : hint_default_black, filter_linear_mipmap, repeat_disable;\nuniform float glow_level = 1.0;\n" + 
			"uniform vec3 glow_lo = vec3(0.42, 0.02, 0.02);\nuniform vec3 glow_mid = vec3(0.9, 0.09, 0.03);\nuniform vec3 glow_hot = vec3(1.0, 0.42, 0.06);")
		code = code.replace("ALBEDO = texture(skin_img, UV2).rgb;", "ALBEDO = texture(skin_img, UV2).rgb;\n" + 
			"\tfloat g = texture(glow_img, UV2).r;\n" + 
			"\tfloat pulse = 0.7 + 0.3 * floor(4.0 * (0.5 + 0.5 * sin(TIME * 1.1)) + 0.5) / 4.0;\n" + 
			"\tvec3 hot = g > 0.8 ? glow_hot : (g > 0.5 ? glow_mid : glow_lo);\n" + 
			"\tvec3 glow_e = hot * step(0.2, g) * 2.6 * pulse * glow_level;")
		code = code.replace("EMISSION = hit_flash;", "EMISSION = glow_e + hit_flash;")
		_glow_shader_code = Shader.new()
		WebColour.set_code(_glow_shader_code, code)
	return _glow_shader_code







const LAVA_UNIFORMS: = "uniform float lava_size = 0.075;\r\nuniform float lava_speed = 0.18;\r\nuniform float lava_width = 0.06;\r\nuniform float lava_fine = 0.45;\r\nuniform float lava_glow = 2.2;\r\nuniform float lava_pulse = 0.4;\r\nuniform float lava_pulse_speed = 3.0;\r\nuniform float lava_char = 0.45;\r\nuniform vec3 lava_cool = vec3(0.9, 0.05, 0.01);\r\nuniform vec3 lava_hot = vec3(1.0, 0.38, 0.04);\r\nuniform vec3 lava_white = vec3(1.0, 0.8, 0.35);\r\n"













static func _lava_image_shader() -> Shader:
	if _lava_shader_code == null:
		var code: String = WebColour.code_of(_image_shader())
		code = code.replace("filter_linear_mipmap, repeat_disable;", "filter_linear_mipmap, repeat_disable;\nuniform sampler2D lava_img : hint_default_black, filter_linear_mipmap, repeat_disable;\nuniform float glow_level = 1.0;\n" + LAVA_UNIFORMS)
		code = code.replace("\tALBEDO = texture(skin_img, UV2).rgb;", """	vec3 base = texture(skin_img, UV2).rgb;
	float m = smoothstep(0.4, 0.85, texture(lava_img, UV2).r);
	vec3 mn = abs(normalize(cross(dFdx(objp), dFdy(objp))));
	vec2 lp = (mn.x > max(mn.y, mn.z) ? objp.zy : (mn.y > mn.z ? objp.xz : objp.xy)) * lava_size;
	vec2 big = cells(lp + vec2(0.0, -TIME * lava_speed), TIME * lava_speed * 1.7);                     // (y is down: the veins run down the helm)
	vec2 fine = cells(lp * 2.3 + vec2(3.1, -TIME * lava_speed * 2.2), TIME * lava_speed * 2.8);
	float vein = max(1.0 - smoothstep(lava_width * 0.25, lava_width, big.y), (1.0 - smoothstep(lava_width * 0.13, lava_width * 0.58, fine.y)) * lava_fine) * m;
	float wave = 1.0 - lava_pulse + lava_pulse * sin(objp.y * 0.2 - TIME * lava_pulse_speed + big.x * 2.5);              // (a heat wave travelling down them)
	vec3 hot = mix(lava_cool, lava_hot, smoothstep(0.4, 0.8, vein * wave));
	hot = mix(hot, lava_white, smoothstep(0.88, 1.0, vein * wave));
	float char_ = smoothstep(0.0, 0.5, max(1.0 - smoothstep(0.0, 0.2, big.y), 0.0) * m);   // (the plate edges by a vein are charred)
	ALBEDO = base * (1.0 - lava_char * char_) * (1.0 - 0.6 * vein);
	vec3 lava_e = hot * vein * lava_glow * wave * glow_level;""")
		code = code.replace("EMISSION = hit_flash;", "EMISSION = lava_e + hit_flash;")
		_lava_shader_code = Shader.new()
		WebColour.set_code(_lava_shader_code, code)
	return _lava_shader_code











static var _cape_fx_shader_code: Shader


static func _cape_fx_image_shader() -> Shader:
	if _cape_fx_shader_code == null:
		var code: String = WebColour.code_of(_image_shader())
		code = code.replace("filter_linear_mipmap, repeat_disable;", """filter_linear_mipmap, repeat_disable;
uniform sampler2D cfx_img : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform float cfx_level = 1.0;
uniform vec4 cfx_rainbow = vec4(1.6, 0.12, 0.8, 1.2);
uniform vec4 cfx_star = vec4(1.3, 2.4, 0.0, 0.0);
uniform vec4 cfx_spin = vec4(0.5, 0.435, 0.25, 16.0);
uniform vec4 cfx_flow = vec4(60.0, 20.0, 0.8, 0.0);
uniform vec3 cfx_flow_col = vec3(0.4, 0.7, 1.0);
float cfx_hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float cfx_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(cfx_hash(i), cfx_hash(i + vec2(1.0, 0.0)), u.x), mix(cfx_hash(i + vec2(0.0, 1.0)), cfx_hash(i + vec2(1.0, 1.0)), u.x), u.y);
}
float cfx_fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 3; i++) {
		v += amp * cfx_noise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		amp *= 0.5;
	}
	return v / 0.875;
}
vec3 cfx_hue(float h) { return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }""")
		code = code.replace("\tALBEDO = texture(skin_img, UV2).rgb;", """	vec3 base = texture(skin_img, UV2).rgb;
	vec4 fm = texture(cfx_img, UV2);
	vec2 px = UV2 * vec2(512.0, 1344.0);
	vec3 cfx_e = vec3(0.0);
	float lum = dot(base, vec3(0.3, 0.59, 0.11));
	if (fm.r > 0.004) {
		vec3 rgb = mix(vec3(1.0), cfx_hue(fract(UV2.y * cfx_rainbow.x + UV2.x * 0.15 - TIME * cfx_rainbow.y)), cfx_rainbow.z);
		base = mix(base, rgb * (0.3 + 1.2 * lum), fm.r);
		cfx_e += rgb * fm.r * cfx_rainbow.w * 0.3;
	}
	if (fm.g > 0.004) {
		float ph = cfx_hash(floor(px / 28.0));
		float tw = pow(0.5 + 0.5 * sin(TIME * cfx_star.x * (0.6 + ph) + ph * 6.2832), 6.0);
		base = mix(base, base * (0.3 + 0.9 * tw), fm.g);
		cfx_e += base * fm.g * tw * cfx_star.y;
	}
	if (fm.b > 0.004) {
		vec2 d = px - cfx_spin.xy * vec2(512.0, 1344.0);
		float a = atan(d.y, d.x) - TIME * cfx_spin.z;
		float ray = pow(0.5 + 0.5 * cos(a * cfx_spin.w), 4.0) * fm.b;
		vec3 rgb = mix(vec3(1.0), cfx_hue(fract(a / 6.2832)), 0.9);
		base = mix(base, rgb, ray * 0.85);
		cfx_e += rgb * ray * 0.35;
	}
	if (fm.a > 0.004) {
		vec2 q = px / cfx_flow.x + vec2(0.0, TIME * cfx_flow.y / cfx_flow.x);
		float n = cfx_noise(q) * 0.65 + cfx_noise(q * 2.3 + vec2(5.2, TIME * 0.3)) * 0.35;
		if (cfx_flow.w < 0.5) {
			// smoke: thin wisps rising and curling (ridges of a noise warped by two more), a faint haze between them
			vec2 sq = px / vec2(cfx_flow.x, cfx_flow.x * 1.8);        // (stretched up: rising columns)
			float st = TIME * cfx_flow.y / cfx_flow.x;
			vec2 warp = vec2(cfx_fbm(sq + vec2(0.0, st * 0.6)), cfx_fbm(sq + vec2(5.2, 1.3 + st * 0.4)));
			float sn = cfx_fbm(sq * 1.4 + (warp - 0.5) * 2.2 + vec2(0.0, st));
			float ridge = 1.0 - abs(sn * 2.0 - 1.0);
			float dense = 0.25 + 0.75 * cfx_noise(sq * 0.5 + vec2(3.1, st * 0.5));          // (thicker and thinner patches drifting up)
			float sm = clamp((pow(ridge, 6.0) * 0.8 + smoothstep(0.55, 0.9, sn) * 0.2) * dense * fm.a * cfx_flow.z, 0.0, 1.0);
			base = mix(base, cfx_flow_col, sm);
			cfx_e += cfx_flow_col * sm * 0.35;
		} else {
			float fl = smoothstep(0.35, 0.9, cfx_noise(vec2(px.x / cfx_flow.x, px.y / (cfx_flow.x * 2.5) + TIME * cfx_flow.y / (cfx_flow.x * 2.5)))) * fm.a;
			base *= 1.0 + 0.45 * fl * cfx_flow.z;
			cfx_e += cfx_flow_col * fl * cfx_flow.z;
		}
	}
	ALBEDO = base;""")
		code = code.replace("EMISSION = hit_flash;", "EMISSION = cfx_e * cfx_level + hit_flash;")
		_cape_fx_shader_code = Shader.new()
		WebColour.set_code(_cape_fx_shader_code, code)
	return _cape_fx_shader_code




static func _cache_texture_shader() -> Shader:
	if _cache_tex_shader == null:
		var code: String = WebColour.code_of(_image_shader())
		code = code.replace("filter_linear_mipmap, repeat_disable;", "filter_linear_mipmap, repeat_enable;\nuniform vec2 img_scroll = vec2(0.0);")
		code = code.replace("\tALBEDO = texture(skin_img, UV2).rgb;", """	vec4 t = texture(skin_img, UV2 + img_scroll * TIME);
	if (t.a < 0.5) { discard; }
	ALBEDO = t.rgb * pow(COLOR.rgb, vec3(2.2));""")
		_cache_tex_shader = Shader.new()
		WebColour.set_code(_cache_tex_shader, code)
	return _cache_tex_shader


static func _image_texture(rel: String) -> Texture2D:
	if not _images.has(rel):
		var img: = Image.load_from_file(_assets_dir() + rel)
		if img == null:
			push_error("missing model image " + rel)
			return null
		img.generate_mipmaps()
		_images[rel] = ImageTexture.create_from_image(img)
	return _images[rel]


static func _image_material(tex: Texture2D, rs: Vector3, image: Texture2D, glow: Texture2D = null, lava: Texture2D = null, tint: Array = [], 
		cfx: Texture2D = null, cfx_params: Dictionary = {}) -> ShaderMaterial:
	var m: = ShaderMaterial.new()
	m.shader = _lava_image_shader() if lava != null else (_image_shader() if glow == null else _glow_image_shader())
	if cfx != null:
		m.shader = _cape_fx_image_shader()
		m.set_shader_parameter("cfx_img", cfx)
		for k in cfx_params:
			var v: Array = cfx_params[k]
			m.set_shader_parameter(str(k), Vector4(float(v[0]), float(v[1]), float(v[2]), float(v[3])) if v.size() == 4 else Vector3(float(v[0]), float(v[1]), float(v[2])))
	if lava != null:
		m.set_shader_parameter("lava_img", lava)
	bind_anim(m, tex)
	m.set_shader_parameter("rs", rs)
	m.set_shader_parameter("skin_img", image)
	if glow != null:
		m.set_shader_parameter("glow_img", glow)
		if tint.size() == 3:
			for i in 3:
				var c: Array = tint[i]
				m.set_shader_parameter(["glow_lo", "glow_mid", "glow_hot"][i], Vector3(float(c[0]), float(c[1]), float(c[2])))
	return m


static func _cache_texture_material(tex: Texture2D, rs: Vector3, image: Texture2D, scroll: Vector2) -> ShaderMaterial:
	var m: = ShaderMaterial.new()
	m.shader = _cache_texture_shader()
	bind_anim(m, tex)
	m.set_shader_parameter("rs", rs)
	m.set_shader_parameter("skin_img", image)
	m.set_shader_parameter("img_scroll", scroll)
	return m




static var keep_arrays: = false



static func _effect_bounds(verts: PackedVector3Array, uvs: PackedVector2Array, library: Dictionary, rs: Vector3) -> AABB:
	var groups: = {}
	for i in verts.size():
		var slot: = int(uvs[i].x)
		groups[slot] = (groups[slot] as AABB).expand(verts[i]) if groups.has(slot) else AABB(verts[i], Vector3.ZERO)
	var axes: = Transform3D(Basis.from_scale(Vector3(rs.x, - rs.y, - rs.z)), Vector3.ZERO)
	var bounds: = AABB(); var first: = true
	var ctx: = {"lib": library, "tex": library["tex"]}
	for slot in groups:
		var rest: AABB = axes * (groups[slot] as AABB)
		bounds = rest if first else bounds.merge(rest);first = false
		for frame in maxi(1, int(library["frames"])):
			var rows: Array = preload("res://pose_pick.gd")._frame(ctx, int(slot), frame)
			var x: Vector4 = rows[0]; var y: Vector4 = rows[1]; var z: Vector4 = rows[2]
			var pose: = Transform3D(Basis(Vector3(x.x, y.x, z.x), Vector3(x.y, y.y, z.y), Vector3(x.z, y.z, z.z)), Vector3(x.w, y.w, z.w))
			bounds = bounds.merge(axes * pose * (groups[slot] as AABB))
	return bounds




static func _exported_npc_bounds(data: Dictionary) -> Array:
	if not data.has("npc"): return []
	if not _npc_bounds_loaded:
		_npc_bounds_loaded = true
		var path: = "res://assets/npc_bounds.json"
		if Bundle.has(path):
			var parsed = JSON.parse_string(Bundle.text(path))
			if parsed is Dictionary: _npc_bounds = parsed
	var row: Dictionary = _npc_bounds.get(str(int(data["npc"])), {})
	if row.get("lib", "") != data.get("lib", "") or int(row.get("vertices", -1)) != data["label"].size(): return []
	return row.get("bounds", [])


static func _mesh_from(data: Dictionary, library: Dictionary, translucent: = true) -> ArrayMesh:
	var pos: Array = data["pos"]
	var labels: Array = data["label"]
	var face_colors: Array = data["colors"]
	var face_tex: Array = data.get("tex", [])
	var face_alpha: Array = data.get("alpha", [])
	var face_opac: Array = data.get("opac", []) if translucent and face_alpha.is_empty() else []
	var front_only: = face_opac.filter( func(o): return float(o) < OPAC_SOLID).size() * 2 > face_opac.size()

	var see_through: = 0
	for av in face_alpha:
		if float(av) < 0.95:
			see_through += 1
	var additive: = bool(data.get("additive", see_through * 2 > face_alpha.size() and not int(data.get("gfx", -1)) in BLENDED_GFX))

	if additive and face_alpha.size() > 0:
		var bright: = 0.0
		for c in face_colors:
			bright += float(c)
		if bright / face_colors.size() < DARK_EFFECT:
			additive = false
	var n: = labels.size()
	var eye_set: = {}
	for e in data.get("eye_faces", []):
		eye_set[int(e)] = true
	var slots: Dictionary = library["slots"]
	var cape: = bool(data.get("cape", false))
	var verts: = PackedVector3Array()
	var uvs: = PackedVector2Array()
	var colors: = PackedColorArray()
	verts.resize(n)
	uvs.resize(n)
	colors.resize(n)
	for i in n:
		verts[i] = Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2])
		uvs[i] = Vector2(float(slots.get(int(labels[i]), 0)), 2.0 if cape and int(labels[i]) in CAPE_LABELS else (1.0 if int(labels[i]) in LEG_LABELS else 0.0))
		var f: = (i / 3) * 3
		var lava_face: = (i / 3) < face_tex.size() and int(face_tex[i / 3]) == 1
		var fa_idx: = i / 3
		var alpha: = 0.5 if lava_face else (EYE_ALPHA if eye_set.has(i / 3) else 1.0)
		if fa_idx < face_alpha.size():
			alpha = float(face_alpha[fa_idx])
		elif fa_idx < face_opac.size() and float(face_opac[fa_idx]) < OPAC_SOLID:
			alpha = float(face_opac[fa_idx])
		colors[i] = Color(face_colors[f], face_colors[f + 1], face_colors[f + 2], alpha)
	if int(data.get("gfx", 0)) >= 400000:
		verts = preload("res://instanced.gd").lift_shallow(verts)
	var corner_colors: Array = data.get("ccol", [])
	if corner_colors.size() >= n * 3:
		for i in n:
			colors[i] = Color(corner_colors[i * 3], corner_colors[i * 3 + 1], corner_colors[i * 3 + 2], colors[i].a)
	var rsv: Array = data["rs"]
	var rs: = Vector3(rsv[0], rsv[1], rsv[2])

	var image: Texture2D = _image_texture(str(data["image"])) if (data.has("uv") and data.has("image")) else null
	var glow: Texture2D = _image_texture(str(data["glow"])) if (image != null and data.has("glow")) else null
	var lava: Texture2D = _image_texture(str(data["lava"])) if (image != null and data.has("lava")) else null
	var cfx: Texture2D = _image_texture(str(data["fx_img"])) if (image != null and data.has("fx_img")) else null

	var face_texid: Array = data.get("texid", [])
	var uv2: = PackedVector2Array()
	var opacity: ImageTexture = null
	var alpha_frames: Array = data.get("alpha_frames", [])
	if not alpha_frames.is_empty():

		var alpha_rows: Array[PackedByteArray] = []
		for row: Array in alpha_frames:
			alpha_rows.append(PackedFloat32Array(row).to_byte_array())
		var alpha_map: Array = data.get("alpha_map", range(alpha_frames.size()))
		var alpha_bytes: = PackedByteArray()
		for row in alpha_map:
			alpha_bytes.append_array(alpha_rows[int(row)])
		opacity = ImageTexture.create_from_image(Image.create_from_data(int(data["faces"]), alpha_map.size(), false, Image.FORMAT_RF, alpha_bytes))
		uv2.resize(n)
		for i in n:
			uv2[i] = Vector2(float(i / 3), 0)

	var alpha_anim: PackedByteArray = data.get("alpha_anim", PackedByteArray()) if translucent and face_alpha.is_empty() else PackedByteArray()
	var frame_alpha: Texture2D = null
	if not alpha_anim.is_empty() and data.get("alpha_img") is Image:
		if not data.has("alpha_tex"):
			data["alpha_tex"] = ImageTexture.create_from_image(data["alpha_img"])
		frame_alpha = data["alpha_tex"]
		uv2.resize(n)
		for i in n:
			uv2[i] = Vector2(float(i / 3), 0)
	if image != null or face_texid.size() > 0:
		var uvd: Array = data["uv"] if image != null else data["tuv"]
		uv2.resize(n)
		for i in n:
			uv2[i] = Vector2(float(uvd[i * 2]), float(uvd[i * 2 + 1]))
	elif data.has("huv"):
		var huv: Array = data["huv"]
		uv2.resize(n)
		for i in n:
			uv2[i] = Vector2(float(huv[i * 2]), float(huv[i * 2 + 1]))

	var multi: bool = data.has("bone4")
	var c0: = PackedFloat32Array()
	var c1: = PackedFloat32Array()
	if multi:
		var b4: Array = data["bone4"]
		var w4: Array = data["w4"]
		c0.resize(n * 4)
		c1.resize(n * 4)
		for i in n * 4:
			c0[i] = float(slots.get(int(b4[i]), 0))
			c1[i] = float(w4[i])
	var mesh: = ArrayMesh.new()

	var ranges: Array = []
	if data.has("parts"):
		for p in data["parts"]:
			ranges.append([str(p["name"]), int(p["start"]) * 3, int(p["count"]) * 3])
	elif face_texid.size() > 0:
		var f0: = 0
		for f in face_texid.size() + 1:
			if f == face_texid.size() or int(face_texid[f]) != int(face_texid[f0]):
				ranges.append(["all" if f0 == 0 else "tex%d" % int(face_texid[f0]), f0 * 3, (f - f0) * 3, int(face_texid[f0])])
				f0 = f
	else:
		ranges.append(["all", 0, n])
	var tex_scroll: Dictionary = data.get("texscroll", {})
	var part_map: = {}

	var pieces: Array = []
	for r in ranges:
		var solid: = PackedInt32Array()
		var blended: = PackedInt32Array()
		if not face_opac.is_empty() or frame_alpha != null:
			for f in range(int(r[1]) / 3, (int(r[1]) + int(r[2])) / 3):
				if (f < face_opac.size() and float(face_opac[f]) < OPAC_SOLID) or (frame_alpha != null and f < alpha_anim.size() and alpha_anim[f] == 1):
					blended.append(f)
				else:
					solid.append(f)
		var tid: int = int(r[3]) if r.size() > 3 else -1
		if blended.is_empty():
			pieces.append([r[0], int(r[1]), int(r[2]), tid, null, false])
		else:
			pieces.append([r[0], 0, solid.size() * 3, tid, solid, false])
			pieces.append([r[0], 0, blended.size() * 3, -1, blended, true])
	for r in pieces:
		var lo: int = r[1]
		var cnt: int = r[2]
		if cnt <= 0:
			continue
		var arrays: = []
		arrays.resize(Mesh.ARRAY_MAX)
		var flags: = 0
		if r[4] == null:
			arrays[Mesh.ARRAY_VERTEX] = verts.slice(lo, lo + cnt)
			arrays[Mesh.ARRAY_COLOR] = colors.slice(lo, lo + cnt)
			arrays[Mesh.ARRAY_TEX_UV] = uvs.slice(lo, lo + cnt)
			if not uv2.is_empty():
				arrays[Mesh.ARRAY_TEX_UV2] = uv2.slice(lo, lo + cnt)
			if multi:
				arrays[Mesh.ARRAY_CUSTOM0] = c0.slice(lo * 4, (lo + cnt) * 4)
				arrays[Mesh.ARRAY_CUSTOM1] = c1.slice(lo * 4, (lo + cnt) * 4)
		else:
			var gv: = PackedVector3Array()
			var gc: = PackedColorArray()
			var gu: = PackedVector2Array()
			var gu2: = PackedVector2Array()
			var g0: = PackedFloat32Array()
			var g1: = PackedFloat32Array()
			for f in r[4]:
				gv.append_array(verts.slice(f * 3, f * 3 + 3))
				gc.append_array(colors.slice(f * 3, f * 3 + 3))
				gu.append_array(uvs.slice(f * 3, f * 3 + 3))
				if not uv2.is_empty():
					gu2.append_array(uv2.slice(f * 3, f * 3 + 3))
				if multi:
					g0.append_array(c0.slice(f * 12, f * 12 + 12))
					g1.append_array(c1.slice(f * 12, f * 12 + 12))
			arrays[Mesh.ARRAY_VERTEX] = gv
			arrays[Mesh.ARRAY_COLOR] = gc
			arrays[Mesh.ARRAY_TEX_UV] = gu
			if not gu2.is_empty():
				arrays[Mesh.ARRAY_TEX_UV2] = gu2
			if multi:
				arrays[Mesh.ARRAY_CUSTOM0] = g0
				arrays[Mesh.ARRAY_CUSTOM1] = g1
		var idx: = PackedInt32Array()
		idx.resize(cnt)
		for i in cnt:
			idx[i] = i
		arrays[Mesh.ARRAY_INDEX] = idx
		if multi:
			flags = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
		if keep_arrays:
			var kept: Array = mesh.get_meta("surface_arrays", [])
			kept.append([Mesh.PRIMITIVE_TRIANGLES, arrays, flags])
			mesh.set_meta("surface_arrays", kept)
		var si: = mesh.get_surface_count() - 1
		var cache_tex: Texture2D = _image_texture("tex/%d.png" % r[3]) if int(r[3]) >= 0 else null
		if r[5]:
			mesh.surface_set_material(si, _translucent_material(library["tex"], rs, multi, front_only, frame_alpha))
		elif cache_tex != null:
			var sv: Array = tex_scroll.get(str(r[3]), [0.0, 0.0])
			mesh.surface_set_material(si, _cache_texture_material(library["tex"], rs, cache_tex, Vector2(float(sv[0]), float(sv[1]))))
			var by_tex: Dictionary = mesh.get_meta("tex_surfaces", {})
			by_tex[int(r[3])] = by_tex.get(int(r[3]), []) + [si]
			mesh.set_meta("tex_surfaces", by_tex)
		elif image != null:
			mesh.surface_set_material(si, _image_material(library["tex"], rs, image, glow, lava, data.get("glow_tint", []), cfx, data.get("fx", {})))
		elif data.has("hair"):
			mesh.surface_set_material(si, load("res://hair_style.gd").material(library["tex"], rs))
		else:
			mesh.surface_set_material(si, _effect_material(library["tex"], rs, additive, opacity) if face_alpha.size() > 0 else _material(library["tex"], rs, multi))
		if data.has("pull"):
			var material: = mesh.surface_get_material(si) as ShaderMaterial
			material.set_shader_parameter("pull", float(data["pull"]) * rs.y)
			if material.next_pass != null:
				(material.next_pass as ShaderMaterial).set_shader_parameter("pull", float(data["pull"]) * rs.y)
		if not r[5]:
			part_map[r[0]] = si
	mesh.set_meta("parts", part_map)
	if not (data.get("eye_at", []) as Array).is_empty():
		mesh.set_meta("eye_at", data["eye_at"])
		mesh.set_meta("eye_size", float(data.get("eye_size", 3.0)))
	mesh.set_meta("lava", face_tex.any( func(v): return int(v) == 1))
	if data.has("hair"):
		mesh.set_meta("hair", str(data["hair"]))
	mesh.set_meta("skin_glow", glow != null and not data.has("glow_tint") and not data.has("whip_fx") and not data.has("blade_fx"))
	if data.has("whip_fx"):
		mesh.set_meta("whip_fx", str(data["whip_fx"]))
		mesh.set_meta("whip_points", load("res://whip_skin_fx.gd").points(data))
	if data.has("cape_fx"):
		mesh.set_meta("cape_fx", str(data["cape_fx"]))
	if data.has("blade_fx"):
		mesh.set_meta("blade_fx", str(data["blade_fx"]))
		mesh.set_meta("blade_points", load("res://blade_skin_fx.gd").points(data))
	if data.has("helm_fx"):
		mesh.set_meta("helm_fx", str(data["helm_fx"]))
		mesh.set_meta("helm_anchors", data.get("helm_anchors", {}))
		var count: = {}
		for l in labels:
			count[int(l)] = int(count.get(int(l), 0)) + 1
		mesh.set_meta("head_label", count.keys().reduce( func(x, y): return x if count[x] >= count[y] else y, 1))
	mesh.custom_aabb = AABB(Vector3(-2, -0.5, -2), Vector3(4, 4, 4))

	var animated_bounds: Array = data.get("animated_bounds", [])
	if animated_bounds.is_empty(): animated_bounds = _exported_npc_bounds(data)
	if animated_bounds.size() == 6:
		mesh.custom_aabb = AABB(Vector3(animated_bounds[0], animated_bounds[1], animated_bounds[2]), Vector3(animated_bounds[3], animated_bounds[4], animated_bounds[5]))
	elif data.has("gfx") and not multi and not library.has("pager"):
		mesh.custom_aabb = _effect_bounds(verts, uvs, library, rs)
	return mesh




func load_from(path: String) -> bool:
	var lib_name: String = _path_libs.get(path, "")
	var data = null
	if lib_name.is_empty() or not _meshes.has(path):
		var f: = FileAccess.open(path, FileAccess.READ)
		if f == null:
			push_error("cannot open " + path)
			return false
		data = JSON.parse_string(Bundle.inflated(f.get_buffer(f.get_length())).get_string_from_utf8())
		if typeof(data) != TYPE_DICTIONARY or not data.has("lib"):
			push_error("bad character json " + path)
			return false
		lib_name = str(data["lib"])
		_path_libs[path] = lib_name
	lib = _load_lib(lib_name)
	if lib.is_empty():
		return false
	_lib_name = lib_name
	anims = lib["anims"]
	if not _meshes.has(path):
		_meshes[path] = _mesh_from(data, lib)
	_attach(_meshes[path])
	return true




func load_from_data(key: String, data: Dictionary, library: Dictionary) -> bool:
	if library.is_empty() or not data.has("pos"):
		return false
	preload("res://npc_pack.gd").lib_texture(library)
	lib = library
	_lib_name = key
	anims = lib["anims"]
	if not _meshes.has(key):
		_meshes[key] = _mesh_from(data, lib)
	_attach(_meshes[key])
	return true



func load_npc(id: int) -> bool:
	var path: = "res://assets/npc/npc_%d.json" % id
	if FileAccess.file_exists(path):
		return load_from(preload("res://asset_path.gd").of(path))
	var pack = preload("res://npc_pack.gd").shared()
	if not pack.has(id):
		return false
	var built: Array = pack.build(id)
	return not built.is_empty() and not built[0].get("invisible", false) and load_from_data("npcpack:%d" % id, built[0], built[1])


func _attach(mesh: ArrayMesh) -> void :
	mi = MeshInstance3D.new()
	mi.mesh = mesh
	_body_mesh = mesh
	_own_materials(mi)
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(mi)
	part_surfaces = mesh.get_meta("parts", {})




var _equipment_revision: = 0
static var reuse_attachments: = true
var attachments: = {}


var mount_npc: = -1
var _mount: Node3D
var _mount_roles: = {}
var _mount_image: Image
var _mount_rest: = Vector3.ZERO
var _mount_def: = {}
var _mount_seat: = Vector3.ZERO
















const MOUNTS: = {
	2849: {"label": 50, "anchor": Vector3(0, -150, -10), "scale": 1.09, "seat": "a7536", "frame": 32, "rider": Vector3(0, 41, -2), "tack": "unicorn", "gait": "halves"}, 
	2064: {"label": 90, "anchor": Vector3(0, -109, 5), "scale": 1.0, "seat": "a4107", "frame": -1, "rider": Vector3(0, 43, -2), "tack": "terrorbird", "ready": "mount_ready", "walk": "mount_walk"}, 
	2065: {"label": 90, "anchor": Vector3(0, -109, 5), "scale": 1.0, "seat": "a4107", "frame": -1, "rider": Vector3(0, 43, -2), "tack": "terrorbird", "ready": "mount_ready", "walk": "mount_walk"}, 
	2066: {"label": 90, "anchor": Vector3(0, -109, 5), "scale": 1.0, "seat": "a4107", "frame": -1, "rider": Vector3(0, 43, -2), "tack": "terrorbird", "ready": "mount_ready", "walk": "mount_walk"}, 


	6593: {"scale": 1.0, "seat": "a4107", "frame": -1, "rider": Vector3(6, 37, -95), "sprint": "mount_fly", "fly": 60}, 
	8079: {"scale": 0.8, "seat": "a1461", "seat_walk": "a1462", "frame": -1, "rider": Vector3(0, 73, -41), "sprint": "mount_fly", "fly": 60}, 
	14857: {"scale": 0.98, "seat": "a4107", "frame": -1, "rider": Vector3(0, 57, 15), "tack": "gryphon", "gait": "halves"}, 
	6075: {"scale": 1.0, "seat": "a10061", "frame": 9, "rider": Vector3(0, 176, 18), "sprint": "walk", "tack": "turtle"}, 
	11992: {"scale": 1.04, "seat": "a1461", "seat_walk": "a1462", "frame": -1, "rider": Vector3(-3, 159, -14), "tack": "callisto", "gait": "halves", "reach": 1.7}, 
	13668: {"scale": 0.7, "seat": "a1461", "seat_walk": "a1462", "frame": -1, "rider": Vector3(0, 110, -20), "sprint": "mount_run"}, 
	8061: {"scale": 0.65, "seat": "a1461", "seat_walk": "a1462", "frame": -1, "rider": Vector3(0, 98, -59)}, 
	109: {"scale": 1.2, "seat": "a1461", "seat_walk": "a1462", "frame": -1, "rider": Vector3(0, 125, -36)}, 
	2474: {"scale": 1.2, "seat": "a1461", "seat_walk": "a1462", "frame": -1, "rider": Vector3(0, 62, -65)}, 
	731: {"scale": 1.0, "seat": "a1461", "seat_walk": "a1462", "frame": -1, "rider": Vector3(0, 90, -20)}, 






	2835: {"scale": 1.3, "seat": "a7536", "frame": 32, "rider": Vector3(0, 41, 0), "tack": "saddle", "on_hips": true}, 
	1845: {"scale": 1.1, "seat": "a7536", "frame": 32, "rider": Vector3(0, 41, 0), "tack": "saddle", "on_hips": true, "gait": "halves"}, 
	13133: {"scale": 1.1, "seat": "a7536", "frame": 32, "rider": Vector3(0, 41, 0), "tack": "saddle", "on_hips": true, "gait": "halves"}, 
	13132: {"scale": 1.1, "seat": "a7536", "frame": 32, "rider": Vector3(0, 41, 0), "tack": "saddle", "on_hips": true, "gait": "halves"}, 
	9029: {"scale": 1.05, "seat": "a7536", "frame": 32, "rider": Vector3(0, 41, 0), "tack": "saddle", "on_hips": true, "gait": "halves"}, 
	3601: {"scale": 1.15, "seat": "a7536", "frame": 32, "rider": Vector3(0, 41, 0), "tack": "saddle", "on_hips": true, "gait": "halves", "reach": 2.0}, 
	5816: {"scale": 1.1, "seat": "a1461", "seat_walk": "a1462", "frame": -1, "rider": Vector3(0, 90, -30), "tack": "saddle", "on_hips": true, "gait": "halves"}, 
	6604: {"scale": 1.0, "seat": "a1461", "seat_walk": "a1462", "frame": -1, "rider": Vector3(0, 90, -30), "tack": "saddle", "on_hips": true, "steps": "dragon"}, 
	2907: {"scale": 1.3, "seat": "a1461", "seat_walk": "a1462", "frame": -1, "rider": Vector3(0, 90, -30), "tack": "saddle", "on_hips": true, "steps": "paw", "gait": "halves"}, 
	2909: {"scale": 1.3, "seat": "a1461", "seat_walk": "a1462", "frame": -1, "rider": Vector3(0, 90, -30), "tack": "saddle", "on_hips": true, "steps": "paw", "gait": "halves"}, 
	2908: {"scale": 1.2, "seat": "a1461", "seat_walk": "a1462", "frame": -1, "rider": Vector3(0, 90, -30), "tack": "saddle", "on_hips": true, "steps": "paw", "gait": "halves"}, 
	2207: {"scale": 1.0, "seat": "a1461", "seat_walk": "a1462", "frame": -1, "rider": Vector3(0, 90, -30), "tack": "saddle", "on_hips": true, "steps": "paw", "gait": "halves", "reach": 1.5}, 
	104: {"scale": 1.5, "seat": "a1461", "seat_walk": "a1462", "frame": -1, "rider": Vector3(0, 90, -30), "tack": "saddle", "on_hips": true, "steps": "paw"}, 
	9031: {"scale": 1.4, "seat": "a1461", "seat_walk": "a1462", "frame": -1, "rider": Vector3(0, 90, -30), "tack": "saddle", "on_hips": true, "steps": "paw", "gait": "halves"}, 
	9032: {"scale": 0.9, "seat": "a1461", "seat_walk": "a1462", "frame": -1, "rider": Vector3(0, 90, -30), "tack": "saddle", "on_hips": true, "steps": "paw", "gait": "halves", "reach": 1.6}, 
	5862: {"scale": 0.6, "seat": "a1461", "seat_walk": "a1462", "frame": -1, "rider": Vector3(0, 90, -10), "tack": "beast_saddle", "on_hips": true, "steps": "paw", "gait": "halves", "reach": 1.5}, 
	8612: {"scale": 0.7, "seat": "a1461", "seat_walk": "a1462", "frame": -1, "rider": Vector3(0, 90, 0), "tack": "beast_saddle", "on_hips": true, "steps": "dragon"}, 
	8609: {"scale": 0.9, "seat": "a1461", "seat_walk": "a1462", "frame": -1, "rider": Vector3(0, 90, 40), "tack": "beast_saddle", "on_hips": true, "steps": "hydra"}, 
	9033: {"scale": 0.55, "seat": "a1461", "seat_walk": "a1462", "frame": -1, "rider": Vector3(0, 90, 0), "tack": "beast_saddle", "on_hips": true, "steps": "dragon", "sprint": "mount_fly", "fly": 60}, 
	7795: {"scale": 0.75, "seat": "a1461", "seat_walk": "a1462", "frame": -1, "rider": Vector3(0, 90, 0), "tack": "beast_saddle", "on_hips": true, "steps": "fly", "sprint": "walk", "idle_sfx": true}, 
}













const TACK: = {
	"unicorn": {"scale": 81.0 / 128.0, "at": Vector3(0, 132, -7), "rein": 931, "bit": 72, "out": 24, "lift": [8, 16], 
		"hands": [Vector3(-16, -18, -25), Vector3(16, -18, -25)], "mouth": [Vector3(-26, -17, -205), Vector3(26, -17, -205)], 
		"parts": [["arch", [-38, -30, 0, 30, 38], [17, 1, -10, 1, 17], [23, 7, -4, 7, 23], -41, 39, 931], 
			["arch", [-28, -22, 0, 22, 28], [4, -12, -22, -12, 4], [9, -6, -15, -6, 9], -32, 28, 13], 
			["box", -17, 17, -25, -15, 20, 29, 21], ["box", -21, 21, -24, -15, -33, -25, 21], 
			["box", -39, -34, 12, 31, -7, 8, 72], ["box", 34, 39, 12, 31, -7, 8, 72]]}, 


	"terrorbird": {"scale": 1.0, "at": Vector3(0, 124, 2), "rein": 6046, "bit": 6840, "out": 18, "lift": [7, 12], 
		"hands": [Vector3(-18, -48, -5), Vector3(18, -48, -5)], "mouth": [Vector3(-12, -25, -90), Vector3(12, -25, -90)], 
		"parts": [["arch", [-24, -18, 0, 18, 24], [-8, -13, -15, -13, -8], [-1, -4, -5, -4, -1], -22, 24, 20896], 
			["box", -24, 24, -7, -4, -24, -20, 7110], ["box", -23, 23, -7, -4, 21, 26, 7110], 
			["box", -22, 22, -43, -7, 23, 28, 20758], ["box", -21, 21, -45, -42, 22, 29, 7110], 
			["box", -28, -25, -3, 11, -16, 16, 20758], ["box", 25, 28, -3, 11, -16, 16, 20758]]}, 

	"turtle": {"scale": 1.0, "at": Vector3(0, 150, -25), "fit": 2, "seat": -33, 
		"parts": [["arch", [-68, -51, 0, 51, 68], [8, -3, -10, -3, 8], [19, 9, 2, 9, 19], -48, 43, 5057], ["box", -61, 61, -14, -5, -44, 39, 5529], 
			["arch", [-38, -28, 0, 28, 38], [-20, -28, -33, -28, -20], [-11, -18, -23, -18, -11], -26, 25, 9630], 
			["box", -35, 35, -82, -24, 25, 37, 4380], ["box", -28, 28, -75, -29, 20, 27, 9630], ["box", -10, 10, -91, -81, 27, 35, 7110], 
			["box", -76, -60, -27, 15, -31, 31, 9630], ["box", -82, -70, -18, 24, -20, 20, 4380], ["box", -86, -76, -9, 31, -10, 10, 9630], 
			["box", 60, 76, -27, 15, -31, 31, 9630], ["box", 70, 82, -18, 24, -20, 20, 4380], ["box", 76, 86, -9, 31, -10, 10, 9630], 
			["strap", -66, -2, -42, -66, 27, 39, 3, 2, 7110], ["strap", -48, -3, -43, -48, 30, 40, 3, 2, 7110], 
			["strap", 48, -3, -43, 48, 30, 40, 3, 2, 7110], ["strap", 66, -2, -42, 66, 27, 39, 3, 2, 7110], 
			["box", 42, 79, -45, -26, -4, 26, 4380], ["box", 51, 69, -50, -34, -70, 13, 72], ["box", 48, 72, -53, -31, -83, -68, 7110], 
			["box", 45, 75, -56, -28, -96, -82, 72], ["box", 41, 79, -60, -24, -105, -94, 7110], ["box", 48, 72, -53, -31, -109, -104, 4380], 
			["box", -79, -42, -45, -26, -4, 26, 4380], ["box", -69, -51, -50, -34, -70, 13, 72], ["box", -72, -48, -53, -31, -83, -68, 7110], 
			["box", -75, -45, -56, -28, -96, -82, 72], ["box", -79, -41, -60, -24, -105, -94, 7110], ["box", -72, -48, -53, -31, -109, -104, 4380], 
			["cyl", 35, 86, -34, 4, 6, 7110], ["strap", 59, -37, 19, 59, -54, 42, 3, 2, 5057], 
			["cyl", -86, -35, -34, 4, 6, 7110], ["strap", -59, -37, 19, -59, -54, 42, 3, 2, 5057]]}, 

	"gryphon": {"scale": 81.0 / 128.0, "at": Vector3(0, 132, -22), "fit": -4, "seat": -16, "rein": 6041, "bit": 7110, "bit_r": 4, "bit_ext": 10, 
		"out": 42, "lift": [12, 24], "mouth": "auto", "hands": [Vector3(-15, -42, -56), Vector3(24, -36, -50)], 
		"parts": [["arch", [-43, -32, 0, 32, 43], [10, -4, -13, -4, 10], [18, 5, -4, 5, 18], -42, 35, 7110], 
			["arch", [-36, -27, 0, 27, 36], [7, -6, -16, -6, 7], [13, 1, -8, 1, 13], -37, 29, 127], 
			["box", -34, 34, -112, -3, 27, 39, 7110], ["box", -27, 27, -101, -9, 22, 31, 127], ["box", -13, 13, -121, -108, 29, 37, 6041], 
			["shield", 25, -88, -27, 40, 45, 72], ["shield", 18, -81, -34, 45, 48, 43915], 
			["strap", 0, -75, 49, 0, -39, 49, 2, 1, 7110], ["strap", -1, -58, 49, -15, -70, 49, 2, 1, 7110], ["strap", 1, -58, 49, 15, -70, 49, 2, 1, 7110], 
			["strap", -1, -51, 49, -14, -56, 49, 2, 1, 6041], ["strap", 1, -51, 49, 14, -56, 49, 2, 1, 6041], 
			["box", -50, -39, -58, -5, 15, 34, 7110], ["box", -57, -46, -43, 3, 2, 24, 6041], ["box", -62, -51, -27, 12, -9, 13, 7110], 
			["box", 39, 50, -58, -5, 15, 34, 7110], ["box", 46, 57, -43, 3, 2, 24, 6041], ["box", 51, 62, -27, 12, -9, 13, 7110]]}, 



	"saddle": {"scale": 81.0 / 128.0, "at": Vector3.ZERO, "follow": 0, "fit": -4, "seat": -22, "rein": 931, "bit": 72, "out": 24, "lift": [8, 16], 
		"hands": [Vector3(-16, -18, -25), Vector3(16, -18, -25)], "mouth": "auto", 
		"parts": [["arch", [-38, -30, 0, 30, 38], [17, 1, -10, 1, 17], [23, 7, -4, 7, 23], -41, 39, 931], 
			["arch", [-28, -22, 0, 22, 28], [4, -12, -22, -12, 4], [9, -6, -15, -6, 9], -32, 28, 13], 
			["box", -17, 17, -25, -15, 20, 29, 21], ["box", -21, 21, -24, -15, -33, -25, 21], 
			["box", -39, -34, 12, 31, -7, 8, 72], ["box", 34, 39, 12, 31, -7, 8, 72]]}, 

	"beast_saddle": {"scale": 81.0 / 128.0, "at": Vector3.ZERO, "follow": 0, "fit": -4, "seat": -22, 
		"parts": [["arch", [-38, -30, 0, 30, 38], [17, 1, -10, 1, 17], [23, 7, -4, 7, 23], -41, 39, 931], 
			["arch", [-28, -22, 0, 22, 28], [4, -12, -22, -12, 4], [9, -6, -15, -6, 9], -32, 28, 13], 
			["box", -17, 17, -25, -15, 20, 29, 21], ["box", -21, 21, -24, -15, -33, -25, 21], 
			["box", -39, -34, 12, 31, -7, 8, 72], ["box", 34, 39, 12, 31, -7, 8, 72]]}, 


	"callisto": {"scale": 1.28, "at": Vector3(-1, 154, -5), "fit": 3, "seat": -31, "rein": 4380, "bit": 13, "bit_r": 3, "bit_ext": 6, 
		"out": 22, "lift": [28, 28], "rein_w": [1, 1], "hands_fixed": true, "hands": [Vector3(-26, -47, -32), Vector3(26, -47, -32)], 
		"mouth": [Vector3(-21, 19, -148), Vector3(15, 19, -148)], 
		"parts": [["arch", [-43, -32, 0, 32, 43], [3, -3, -7, -3, 3], [13, 7, 3, 7, 13], -31, 30, 4380], 
			["arch", [-36, -27, 0, 27, 36], [0, -4, -9, -4, 0], [9, 4, 0, 4, 9], -26, 24, 4653], 
			["bar", -5, -28, -20, -26, -49, -32, 2, 2, 13], ["bar", 5, -28, -20, 26, -49, -32, 2, 2, 13], 
			["body", 0, -23, -5, 19, 8, 42, 4380, 4380], ["box", -35, 35, -14, -4, -31, 31, 13], 
			["rib", 0, -32, -5, 19, 42, 0, 13], ["rib", 0, -32, -5, 19, 42, 1, 13], ["rib", 0, -32, -5, 19, 42, 2, 13], ["rib", 0, -32, -5, 19, 42, 3, 13]]}, 
}
var _tack: = {}
var _tack_at: = Vector3.ZERO
var _mount_hips: = Vector3.ZERO
var _anchor_slot: = 0
var _anchor_at: = Vector3.ZERO
var _mount_lift: = 0.0
var _saddle: MeshInstance3D
var _reins: MeshInstance3D
var _mouth: = []
var _reins_key: = ""
const MOUNT_HIDDEN: = [3, 5]

func set_mount(id: int, info: Dictionary = {}) -> bool:
	if id != -1 and not MOUNTS.has(id):
		return false
	if not info.is_empty():
		_mount_roles.clear()
		for role in ["stand", "walk", "run"]:
			_mount_roles[str(info.get(role, ""))] = role
	if id == mount_npc:
		return true
	var def: Dictionary = MOUNTS.get(id, {})
	var next: Node3D
	if id >= 0:
		if not anims.has(def["seat"]) or (def.has("seat_walk") and not anims.has(def["seat_walk"])):
			return false
		next = load("res://character.gd").new()
		if not next.load_npc(id):
			next.free()
			return false
		next.drop_ground_shadow()
		var walk: = str(def.get("walk", "walk"))
		preload("res://mount_gait.gd").add_gallop(next, walk if next.anims.has(walk) else "walk", def.get("gait", "") != "halves", float(def.get("reach", 1.0)))
	if _mount != null:
		remove_child(_mount)
		_mount.queue_free()
	_mount = next
	_mount_def = def
	mount_npc = id
	if next != null:
		add_child(next)
		next.scale = Vector3.ONE * float(def["scale"])
		next.set_process(false)
		next.play(_mount_clip("ready"))
		next._process(0.0)
		_mount_image = next.lib["tex"].get_image()
		var own_rs: Vector3 = mi.mesh.surface_get_material(0).get_shader_parameter("rs") if mi != null else Vector3.ONE / 128.0
		var r: Vector3 = def["rider"]
		_mount_seat = Vector3(r.x, r.y, - r.z) * own_rs
		_mount_seat.z += _mount_offset()
		_mount_hips = _seat_hips(own_rs) if def.get("on_hips", false) else Vector3.ZERO
		_find_anchor()
		_mount_rest = _mount_point(next._pose_a, next._pose_b)
		if not def.has("label"):
			_seat_on_back(own_rs)
		_mount_lift = 0.0
	else:
		_mount_image = null
		_mount_seat = Vector3.ZERO
	_build_tack()
	current = ""
	prev = ""
	once = false
	hold = false
	set_legs("")
	_legs_w = 0.0
	_update_legs(0.0)
	if mi != null:
		mi.position = _mount_seat
	for key in attachments:
		attachments[key].position = _mount_seat
		attachments[key].visible = _attachment_shown(key)
	_show_hairstyle()
	return true




func drop_ground_shadow() -> void :
	if mi == null or mi.mesh == null:
		return
	var old: Mesh = mi.mesh
	var out: = ArrayMesh.new()
	var dropped: = 0
	for s in old.get_surface_count():
		var arr: Array = old.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var col = arr[Mesh.ARRAY_COLOR]
		var idx = arr[Mesh.ARRAY_INDEX]
		var n: int = idx.size() if idx != null else v.size()
		var keep: = PackedInt32Array()
		for t in range(0, n - 2, 3):
			var i0: int = idx[t] if idx != null else t
			var i1: int = idx[t + 1] if idx != null else t + 1
			var i2: int = idx[t + 2] if idx != null else t + 2
			var flat: = absf(v[i0].y - v[i1].y) <= 2.0 and absf(v[i1].y - v[i2].y) <= 2.0 and absf(v[i0].y) <= 6.0
			if flat and col != null and col.size() > i0 and col[i0].a < 0.7:
				dropped += 1
				continue
			keep.append_array([i0, i1, i2])
		if keep.is_empty():
			continue
		arr[Mesh.ARRAY_INDEX] = keep
		var had: = out.get_surface_count()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, old.surface_get_format(s) & ~ Mesh.ARRAY_FORMAT_INDEX)
		if out.get_surface_count() == had:
			return
		out.surface_set_material(had, old.surface_get_material(s))
	if dropped == 0:
		return
	for m in old.get_meta_list():
		out.set_meta(m, old.get_meta(m))
	mi.mesh = out
	_body_mesh = out
	for s in out.get_surface_count():
		var src: Material = out.surface_get_material(s)
		if src != null:
			mi.set_surface_override_material(s, _own_material(src))




func _find_anchor() -> void :
	if _mount_def.has("label"):
		_anchor_slot = int(_mount.lib["slots"].get(int(_mount_def["label"]), 0))
		_anchor_at = _mount_def["anchor"]
		return
	var rs: Vector3 = _mount.mi.mesh.surface_get_material(0).get_shader_parameter("rs")
	var k: = float(_mount_def["scale"])
	var want_x: = (_mount_seat.x + _mount_hips.x) / (rs.x * k)
	var want_z: = - (_mount_seat.z + _mount_hips.z - _mount_offset()) / (rs.z * k)
	var lo: = Vector3(INF, INF, INF)
	var hi: = - lo
	var all: = []
	for s in _mount.mi.mesh.get_surface_count():
		var arr: Array = _mount.mi.mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		for i in verts.size():
			lo = lo.min(verts[i])
			hi = hi.max(verts[i])
			all.append([verts[i], int(uvs[i].x)])



	var xf: = {}
	var tris: = []
	for s in _mount.mi.mesh.get_surface_count():
		var arr: Array = _mount.mi.mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var idx = arr[Mesh.ARRAY_INDEX]
		var n: int = idx.size() if idx != null else verts.size()
		var posed: = PackedVector3Array()
		posed.resize(verts.size())
		for i in verts.size():
			var sl: = int(uvs[i].x)
			if not xf.has(sl):
				var o: = _mount_pose_point(_mount._pose_a, sl, Vector3.ZERO) + _mount_pose_point(_mount._pose_b, sl, Vector3.ZERO)
				var ex: = _mount_pose_point(_mount._pose_a, sl, Vector3.RIGHT) + _mount_pose_point(_mount._pose_b, sl, Vector3.RIGHT) - o
				var ey: = _mount_pose_point(_mount._pose_a, sl, Vector3.UP) + _mount_pose_point(_mount._pose_b, sl, Vector3.UP) - o
				var ez: = _mount_pose_point(_mount._pose_a, sl, Vector3.BACK) + _mount_pose_point(_mount._pose_b, sl, Vector3.BACK) - o
				xf[sl] = Transform3D(Basis(ex, ey, ez), o)
			posed[i] = xf[sl] * verts[i]
		for t in range(0, n - 2, 3):
			var i0: int = idx[t] if idx != null else t
			var i1: int = idx[t + 1] if idx != null else t + 1
			var i2: int = idx[t + 2] if idx != null else t + 2
			tris.append([posed[i0], posed[i1], posed[i2], int(uvs[i0].x)])
	var hits: = []
	var rx: = 6.0 / k
	var rz: = 7.0 / k
	for i in range(-2, 3):
		for j in range(-2, 3):
			var q: = Vector2(want_x + i * rx, want_z + j * rz)
			var top = null
			for t in tris:
				var y = _ray_down(q, t[0], t[1], t[2])
				if y != null and (top == null or float(y) < float(top[0])):
					top = [y, t[3]]
			if top != null:
				hits.append(top)
	if hits.is_empty():
		var best = all[0]
		for v in all:
			if (v[0] as Vector3).y < (best[0] as Vector3).y:
				best = v
		_anchor_slot = best[1]
		_anchor_at = best[0]
		return
	hits.sort_custom( func(a, b): return float(a[0]) < float(b[0]))
	var mid: Array = hits[hits.size() / 2]
	_anchor_slot = mid[1]
	var t: Transform3D = xf.get(_anchor_slot, Transform3D.IDENTITY)
	_anchor_at = (t.affine_inverse() * Vector3(want_x, float(mid[0]), want_z)) if absf(t.basis.determinant()) > 1e-06 else Vector3(want_x, float(mid[0]), want_z)



static func _ray_down(q: Vector2, a: Vector3, b: Vector3, c: Vector3):
	var v0: = Vector2(b.x - a.x, b.z - a.z)
	var v1: = Vector2(c.x - a.x, c.z - a.z)
	var d: = v0.x * v1.y - v1.x * v0.y
	if absf(d) < 1e-06:
		return null
	var p: = Vector2(q.x - a.x, q.y - a.z)
	var u: = (p.x * v1.y - v1.x * p.y) / d
	var v: = (v0.x * p.y - p.x * v0.y) / d
	if u < 0.0 or v < 0.0 or u + v > 1.0:
		return null
	return a.y + u * (b.y - a.y) + v * (c.y - a.y)



const RIDER_HIPS: = [[39, Vector3(0, -95, 0)], [40, Vector3(17, -94, 1)], [42, Vector3(-17, -95, -2)]]



func _seat_hips(own_rs: Vector3) -> Vector3:
	var seat: String = _mount_def["seat"]
	if not anims.has(seat):
		return Vector3.ZERO
	var a: Dictionary = anims[seat]
	var f: = int(a["start"]) + clampi(int(_mount_def["frame"]), 0, int(a["count"]) - 1)
	var keep_a: = _pose_a
	var keep_b: = _pose_b
	_pose_a = Vector4(f, f, 0, 1)
	_pose_b = Vector4.ZERO
	var fx = load("res://weapon_skin_fx.gd")
	var mid: = Vector3.ZERO
	for h in RIDER_HIPS:
		mid += fx.label_transform(self, int(h[0])) * (h[1] as Vector3) / RIDER_HIPS.size()
	_pose_a = keep_a
	_pose_b = keep_b
	return Vector3(mid.x * own_rs.x, 0.0, - mid.z * own_rs.z)



func _seat_on_back(own_rs: Vector3) -> void :
	var seat: String = _mount_def["seat"]
	if not anims.has(seat):
		return
	var a: Dictionary = anims[seat]
	var f: = int(a["start"]) + clampi(int(_mount_def["frame"]), 0, int(a["count"]) - 1)
	var keep_a: = _pose_a
	var keep_b: = _pose_b
	_pose_a = Vector4(f, f, 0, 1)
	_pose_b = Vector4.ZERO
	var low: = - INF
	var fx = load("res://weapon_skin_fx.gd")
	for h in RIDER_HIPS:
		low = maxf(low, (fx.label_transform(self, int(h[0])) * (h[1] as Vector3)).y)

	var inv: = {}
	for l in lib["slots"]:
		inv[int(lib["slots"][l])] = int(l)
	var hips: = {}
	for h in RIDER_HIPS:
		hips[int(h[0])] = fx.label_transform(self, int(h[0]))
	for s in mi.mesh.get_surface_count():
		var arr: Array = mi.mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		for i in verts.size():
			var lab: int = inv.get(int(uvs[i].x), -1)
			if hips.has(lab):
				var p: Vector3 = hips[lab] * verts[i]
				if absf(p.x) < 12.0 and absf(p.z) < 30.0:
					low = maxf(low, p.y)
	_pose_a = keep_a
	_pose_b = keep_b
	var rs: Vector3 = _mount.mi.mesh.surface_get_material(0).get_shader_parameter("rs")
	var back: = _mount_vertex(_anchor_slot, _anchor_at, rs, float(_mount_def["scale"]))
	_mount_seat.y = back.y + low * own_rs.y
	var t: Dictionary = TACK.get(str(_mount_def.get("tack", "")), {})
	if t.has("fit"):
		_mount_seat.y += (float(t["fit"]) - float(t["seat"])) * float(t["scale"]) / 128.0





const MOUNT_SFX: = {
	"gallop": [[0.05, 11225, -6.0], [0.5, 11226, -6.0]], 
	"fly": [[0.0, 3754, -3.0]], 
	"run": [[0.0, 9429, -6.0], [0.33, 9395, -6.0], [0.66, 9412, -6.0]], 


	"paw": [[0.0, 8363, -6.0], [0.25, 8390, -6.0], [0.5, 8369, -6.0], [0.75, 8409, -6.0]], 
	"dragon": [[0.0, 3753, -6.0], [0.5, 3753, -6.0]], 
	"hydra": [[0.0, 4112, -6.0], [0.5, 4134, -6.0]], 
}
var _sfx_at: = -1.0

var _seq_at: = -1.0

func _mount_sounds() -> void :
	var sprint: = _mount_sprint()
	if sprint == "" or _mount.current != sprint or not _mount.anims.has(sprint) or not is_inside_tree():
		_sfx_at = -1.0
		_mount_seq_sounds()
		return
	_seq_at = -1.0
	var at: = fposmod(_mount.time / maxf(_mount._anim_length(_mount.anims[sprint]), 0.001), 1.0)
	var player = load("res://sfx.gd").shared
	var kind: = "fly" if _mount_def.has("fly") else _mount_steps()
	if _sfx_at >= 0.0 and player != null:
		for b in MOUNT_SFX[kind]:
			var x: float = b[0]
			if (_sfx_at < x and x <= at) or (at < _sfx_at and (x > _sfx_at or x <= at)):
				player.play_at(int(b[1]), global_position, float(b[2]), 1.0, 0.0, 30.0)
	_sfx_at = at





const WALK_SFX_DB: = -10.0

func _mount_seq_sounds() -> void :
	var a: Dictionary = _mount.anims.get(_mount.current, {})
	var idle: bool = _mount_def.get("idle_sfx", false) and _mount.current == _mount_clip("ready")
	if a.is_empty() or not is_inside_tree() or (_mount.current != _mount_clip("walk") and not idle):
		_seq_at = -1.0
		return
	var at: = fposmod(_mount.time / maxf(_mount._anim_length(a), 0.001), 1.0)
	var player = load("res://sfx.gd").shared
	if player != null and _seq_at >= 0.0:
		for b in MOUNT_SFX[_mount_steps()]:
			var x: float = b[0]
			if (_seq_at < x and x <= at) or (at < _seq_at and (x > _seq_at or x <= at)):
				player.play_at(int(b[1]), global_position, float(b[2]) + WALK_SFX_DB, 1.0, 0.0, 30.0)
	_seq_at = at



func _mount_steps() -> String:
	return str(_mount_def.get("steps", "run" if _mount_sprint() == "mount_run" else "gallop"))



func _mount_offset() -> float:
	return - float(_mount_def.get("offset", 0)) / 128.0


func _mount_frame_point(frame: int, slot: = -1, at = null) -> Vector3:
	if slot < 0:
		slot = _anchor_slot
	var rows: = _mount_image.get_height()
	var tiles: int = _mount.lib["tex"].get_meta("tiles", 1)
	var col: = slot * 3 + (frame / rows) * (_mount_image.get_width() / tiles)
	var row: = frame % rows
	var anchor: Vector3 = _anchor_at if at == null else at
	var p: = Vector4(anchor.x, anchor.y, anchor.z, 1)
	var a: = _mount_image.get_pixel(col, row)
	var b: = _mount_image.get_pixel(col + 1, row)
	var c: = _mount_image.get_pixel(col + 2, row)
	return Vector3(Vector4(a.r, a.g, a.b, a.a).dot(p), Vector4(b.r, b.g, b.b, b.a).dot(p), Vector4(c.r, c.g, c.b, c.a).dot(p))

func _mount_pose_point(pose: Vector4, slot: = -1, at = null) -> Vector3:
	return _mount_frame_point(int(pose.x), slot, at).lerp(_mount_frame_point(int(pose.y), slot, at), pose.z) * pose.w

func _mount_point(a: Vector4, b: Vector4) -> Vector3:
	return _mount_pose_point(a) + _mount_pose_point(b)





const MOUNT_WALK_PACE: = 2.8
const GALLOP_PACE: = 7.5
const GALLOP_FROM: = 5.3
var _mount_last: = Vector3.INF
var _mount_pace: = 0.0

func _step_mount(delta: float) -> void :
	if is_inside_tree() and delta > 0.0:
		var here: = global_position
		var v: = 0.0 if _mount_last == Vector3.INF else minf(Vector2(here.x - _mount_last.x, here.z - _mount_last.z).length() / delta, 12.0)
		_mount_last = here
		_mount_pace = lerpf(_mount_pace, v, minf(1.0, delta * 8.0))
		if _mount.current == _mount_sprint() and _mount_def.has("fly"):
			_mount.speed = 1.0
		elif _mount.current == _mount_sprint():
			_mount.speed = clampf(_mount_pace / GALLOP_PACE, 0.6, 2.0)
		elif _mount.current == _mount_clip("walk"):
			_mount.speed = clampf(_mount_pace / MOUNT_WALK_PACE, 0.6, 2.0)
	_mount._process(delta)
	_mount_sounds()
	var shift: = _mount_point(_mount._pose_a, _mount._pose_b) - _mount_rest

	var rs: Vector3 = _mount.mi.mesh.surface_get_material(0).get_shader_parameter("rs")
	var k: = float(_mount_def["scale"])
	var flying: bool = _mount_def.has("fly") and _mount.current == _mount_sprint()
	_mount_lift = move_toward(_mount_lift, float(_mount_def.get("fly", 0)) / 128.0 if flying else 0.0, delta * 1.2)
	_mount.position = Vector3( - shift.x * rs.x, 0, shift.z * rs.z) * k + Vector3(0, _mount_lift, _mount_offset())
	var seat: = _mount_seat + Vector3(0, - shift.y * rs.y * k + _mount_lift, 0)
	mi.position = seat
	for worn in attachments.values():
		worn.position = seat
	if _saddle != null:
		_saddle.position = Vector3(0, seat.y - _mount_seat.y, 0)
		_step_reins(_saddle.position.y, rs, k)


func _build_tack() -> void :
	for node in [_saddle, _reins]:
		if node != null:
			remove_child(node)
			node.queue_free()
	_saddle = null
	_reins = null
	_mouth = []
	_reins_key = ""
	_tack = TACK.get(str(_mount_def.get("tack", "")), {}) if _mount != null else {}
	if _tack.is_empty():
		return
	var rs: Vector3 = _mount.mi.mesh.surface_get_material(0).get_shader_parameter("rs")
	var k: = float(_mount_def["scale"])
	_tack_at = _tack["at"]
	if _tack.has("follow"):
		_tack_at.x = (_mount_seat.x + _mount_hips.x) * 128.0
		_tack_at.z = (_mount_seat.z + _mount_hips.z) * 128.0 + float(_tack["follow"])
	if _tack.has("fit"):
		_tack_at.y = _mount_vertex(_anchor_slot, _anchor_at, rs, k).y * 128.0 + float(_tack["fit"]) * float(_tack["scale"])
	var st: = _tack_tool()
	for part in _tack["parts"]:
		match str(part[0]):
			"arch": _tack_arch(st, part[1], part[2], part[3], part[4], part[5], part[6])
			"box": _tack_box(st, Vector3(part[1], part[3], part[5]), Vector3(part[2], part[4], part[6]), part[7])
			"strap": _tack_strap(st, Vector3(part[1], part[2], part[3]), Vector3(part[4], part[5], part[6]), part[9], Vector2(part[7], part[8]))
			"bar": _tack_bar(st, Vector3(part[1], part[2], part[3]), Vector3(part[4], part[5], part[6]), part[7], part[8], part[9])
			"cyl": _tack_cyl(st, part[1], part[2], part[3], part[4], part[5], part[6])
			"shield": _tack_shield(st, part[1], part[2], part[3], part[4], part[5], part[6])
			"body": _tack_body(st, Vector3(part[1], part[2], part[3]), Vector3(part[4], part[5], part[6]), part[7], part[8])
			"rib": _tack_rib(st, Vector3(part[1], part[2], part[3]), part[4], part[5], part[6], part[7])
	_saddle = _tack_mesh(st)
	if not _tack.has("mouth"):
		return


	var verts: = PackedVector3Array()
	var uvs: = PackedVector2Array()
	for sf in _mount.mi.mesh.get_surface_count():
		var arr: Array = _mount.mi.mesh.surface_get_arrays(sf)
		verts.append_array(arr[Mesh.ARRAY_VERTEX])
		uvs.append_array(arr[Mesh.ARRAY_TEX_UV])
	var wants: = []
	if str(_tack["mouth"]) == "auto":
		var front: = INF
		var back_z: = - INF
		for v in verts:
			front = minf(front, v.z)
			back_z = maxf(back_z, v.z)
		var lo_i: = -1
		var hi_i: = -1
		for i in verts.size():
			if verts[i].z <= front + (back_z - front) * 0.08:
				if lo_i < 0 or verts[i].x < verts[lo_i].x:
					lo_i = i
				if hi_i < 0 or verts[i].x > verts[hi_i].x:
					hi_i = i
		wants = [_mount_vertex(int(uvs[lo_i].x), verts[lo_i], rs, k), _mount_vertex(int(uvs[hi_i].x), verts[hi_i], rs, k)]
	else:
		wants = [_tack_point(_tack["mouth"][0], 0.0), _tack_point(_tack["mouth"][1], 0.0)]
	var taken = null
	for side in 2:
		var want: Vector3 = wants[side]
		var best: = INF
		var pick: = -1
		for i in verts.size():
			if taken != null and verts[i] == verts[taken]:
				continue
			var d: = _mount_vertex(int(uvs[i].x), verts[i], rs, k).distance_squared_to(want)
			if d < best:
				best = d
				pick = i
		taken = pick
		_mouth.append([int(uvs[pick].x), verts[pick]])
	_reins = MeshInstance3D.new()
	_reins.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(_reins)
	_step_reins(0.0, rs, k)



func _mount_vertex(slot: int, at: Vector3, rs: Vector3, k: float) -> Vector3:
	var p: = _mount_pose_point(_mount._pose_a, slot, at) + _mount_pose_point(_mount._pose_b, slot, at)
	return _mount.position + Vector3(p.x * rs.x, - p.y * rs.y, - p.z * rs.z) * k



func _tack_point(v: Vector3, bob: float) -> Vector3:
	var s: float = _tack["scale"]
	var at: = _tack_at
	return Vector3(at.x + v.x * s, at.y - v.y * s, at.z - v.z * s) / 128.0 + Vector3(0, bob, 0)



func _tack_local(g: Vector3, bob: float) -> Vector3:
	var s: float = _tack["scale"]
	var at: = _tack_at
	var w: = (g - Vector3(0, bob, 0)) * 128.0
	return Vector3((w.x - at.x) / s, (at.y - w.y) / s, (at.z - w.z) / s)



func _step_reins(bob: float, rs: Vector3, k: float) -> void :
	if _reins == null or _mouth.size() < 2:
		return
	_reins.position = Vector3(0, bob, 0)
	var mouth: = []
	var hands: = []
	for side in 2:
		mouth.append(_tack_local(_mount_vertex(_mouth[side][0], _mouth[side][1], rs, k), bob).round())
		hands.append(_tack["hands"][side] if _tack.get("hands_fixed", false) else _rider_hand(side, bob))
	var key: = str([mouth, hands])
	if key == _reins_key:
		return
	_reins_key = key
	var st: = _tack_tool()
	var out: float = _tack["out"]
	var lift: Array = _tack["lift"]
	for side in 2:
		var hand: Vector3 = hands[side]
		var end: Vector3 = mouth[side]
		var o: = - out if side == 0 else out
		var c1: = hand + (end - hand) / 3.0 + Vector3(o, lift[0], 0)
		var c2: = Vector3(end.x + (hand.x - end.x) / 4.0 + o, end.y + lift[1], end.z + (hand.z - end.z) / 5.0)
		var last: = hand
		for i in range(1, 4):
			var t: = i / 3.0
			var u: = 1.0 - t
			var p: = (u * u * u * hand + 3.0 * u * u * t * c1 + 3.0 * u * t * t * c2 + t * t * t * end).round()
			var w: Array = _tack.get("rein_w", [2, 1])
			_tack_strap(st, last, p, _tack["rein"], Vector2(w[0], w[1]))
			last = p
	var mid: Vector3 = (mouth[0] + mouth[1]) / 2.0
	if _tack.has("bit_r"):
		var ext: = float(_tack.get("bit_ext", 6))
		_tack_cyl(st, minf(mouth[0].x, mouth[1].x) - ext, maxf(mouth[0].x, mouth[1].x) + ext, mid.y, mid.z, _tack["bit_r"], _tack["bit"])
	else:
		var half: = maxf(absf(mouth[0].x), absf(mouth[1].x)) + 6.0
		_tack_box(st, Vector3( - half, mid.y - 2, mid.z - 3), Vector3(half, mid.y + 2, mid.z + 3), _tack["bit"])
	_reins.mesh = st.commit()
	_reins.material_override = _tack_material()



const RIDER_HANDS: = [[27, Vector3(-31, -96, 1)], [28, Vector3(31, -96, 1)]]



func _rider_hand(side: int, bob: float) -> Vector3:
	var label: int = RIDER_HANDS[side][0]
	if mi == null or not lib.get("slots", {}).has(label):
		return _tack["hands"][side]
	var p: Vector3 = load("res://weapon_skin_fx.gd").label_transform(self, label) * (RIDER_HANDS[side][1] as Vector3)
	var rs: Vector3 = mi.mesh.surface_get_material(0).get_shader_parameter("rs")
	return _tack_local(mi.position + Vector3(p.x * rs.x, - p.y * rs.y, - p.z * rs.z), bob).round()


func _tack_tool() -> SurfaceTool:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st



func _tack_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, colour: int) -> void :
	var pa: = _tack_point(a, 0.0)
	var pb: = _tack_point(b, 0.0)
	var pc: = _tack_point(c, 0.0)
	st.set_color(hsl_colour(colour))
	st.set_normal((pb - pa).cross(pc - pa).normalized())
	st.add_vertex(pa)
	st.add_vertex(pb)
	st.add_vertex(pc)



func _tack_corners(st: SurfaceTool, pts: Array, colour: int) -> void :
	for t in [[0, 2, 1], [0, 3, 2], [4, 5, 6], [4, 6, 7], [0, 1, 5], [0, 5, 4], [3, 7, 6], [3, 6, 2], [0, 4, 7], [0, 7, 3], [1, 2, 6], [1, 6, 5]]:
		_tack_tri(st, pts[t[0]], pts[t[1]], pts[t[2]], colour)


func _tack_box(st: SurfaceTool, lo: Vector3, hi: Vector3, colour: int) -> void :
	_tack_corners(st, [Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(lo.x, hi.y, lo.z), 
		Vector3(lo.x, lo.y, hi.z), Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z)], colour)



func _tack_strap(st: SurfaceTool, a: Vector3, b: Vector3, colour: int, half: = Vector2(2, 1)) -> void :
	var w: = half.x
	var t: = half.y
	_tack_corners(st, [a + Vector3( - w, - t, 0), a + Vector3(w, - t, 0), a + Vector3(w, t, 0), a + Vector3( - w, t, 0), 
		b + Vector3( - w, - t, 0), b + Vector3(w, - t, 0), b + Vector3(w, t, 0), b + Vector3( - w, t, 0)], colour)



func _tack_bar(st: SurfaceTool, a: Vector3, b: Vector3, thick: float, wide: float, colour: int) -> void :
	var d: = Vector2(b.x - a.x, b.y - a.y)
	var n: = Vector2( - d.y, d.x) / maxf(1.0, d.length()) * thick
	var pts: = [Vector3(a.x + n.x, a.y + n.y, a.z - wide), Vector3(a.x - n.x, a.y - n.y, a.z - wide), Vector3(a.x - n.x, a.y - n.y, a.z + wide), 
		Vector3(a.x + n.x, a.y + n.y, a.z + wide), Vector3(b.x + n.x, b.y + n.y, b.z - wide), Vector3(b.x - n.x, b.y - n.y, b.z - wide), 
		Vector3(b.x - n.x, b.y - n.y, b.z + wide), Vector3(b.x + n.x, b.y + n.y, b.z + wide)]
	for t in [[0, 1, 2], [0, 2, 3], [4, 6, 5], [4, 7, 6], [0, 5, 1], [0, 4, 5], [3, 6, 7], [3, 2, 6], [0, 7, 4], [0, 3, 7], [1, 6, 2], [1, 5, 6]]:
		_tack_tri(st, pts[t[0]], pts[t[1]], pts[t[2]], colour)



func _tack_cyl(st: SurfaceTool, x0: float, x1: float, cy: float, cz: float, r: float, colour: int) -> void :
	var ring: = []
	for e in 2:
		for i in 8:
			var a: = TAU * i / 8.0
			ring.append(Vector3(x0 if e == 0 else x1, cy + roundf(r * cos(a)), cz + roundf(r * sin(a))))
	for i in 8:
		var j: = (i + 1) % 8
		_tack_tri(st, ring[i], ring[j], ring[8 + j], colour)
		_tack_tri(st, ring[i], ring[8 + j], ring[8 + i], colour)
	for i in range(1, 7):
		_tack_tri(st, ring[0], ring[i + 1], ring[i], colour)
		_tack_tri(st, ring[8], ring[8 + i], ring[8 + i + 1], colour)



func _tack_shield(st: SurfaceTool, hw: float, top: float, point: float, z0: float, z1: float, colour: int) -> void :
	var px: = [ - hw, hw, hw - 3, 0.0, - hw + 3]
	var py: = [top, top, top + (point - top) * 2.0 / 3.0, point, top + (point - top) * 2.0 / 3.0]
	var v: = []
	for e in 2:
		for i in 5:
			v.append(Vector3(px[i], py[i], z0 if e == 0 else z1))
	for t in [[0, 1, 3], [0, 3, 4], [1, 2, 3], [5, 8, 6], [5, 9, 8], [6, 8, 7]]:
		_tack_tri(st, v[t[0]], v[t[1]], v[t[2]], colour)
	for i in 5:
		var j: = (i + 1) % 5
		_tack_tri(st, v[i], v[j], v[5 + j], colour)
		_tack_tri(st, v[i], v[5 + j], v[5 + i], colour)



func _tack_body(st: SurfaceTool, c: Vector3, half: Vector3, side: int, top_colour: int) -> void :
	var zs: = [ - half.z, - half.z / 3.0, half.z / 3.0, half.z]
	var wp: = [60, 95, 100, 72]
	var to: = [4, 0, -2, -5]
	var bo: = [1, 0, 0, -1]
	var v: = []
	for sct in 4:
		var w: = maxf(2.0, half.x * wp[sct] / 100.0)
		var top: float = c.y - half.y + to[sct]
		var bot: float = c.y + half.y + bo[sct]
		var z: float = c.z + zs[sct]
		v.append_array([Vector3(c.x - w, top, z), Vector3(c.x + w, top, z), Vector3(c.x - w, bot, z), Vector3(c.x + w, bot, z)])
	for sct in 3:
		var a: = sct * 4
		var b: = a + 4
		_tack_tri(st, v[a], v[b + 1], v[b], top_colour)
		_tack_tri(st, v[a], v[a + 1], v[b + 1], top_colour)
		for t in [[a + 3, b + 3, b + 2], [a + 3, b + 2, a + 2], [a, b, b + 2], [a, b + 2, a + 2], [a + 1, a + 3, b + 3], [a + 1, b + 3, b + 1]]:
			_tack_tri(st, v[t[0]], v[t[1]], v[t[2]], side)
	_tack_tri(st, v[0], v[2], v[1], side)
	_tack_tri(st, v[1], v[2], v[3], side)
	_tack_tri(st, v[12], v[13], v[14], side)
	_tack_tri(st, v[13], v[15], v[14], side)



func _tack_rib(st: SurfaceTool, c: Vector3, seat_hx: float, seat_hz: float, index: int, colour: int) -> void :
	var step: = index * 2 - 3
	var z: = c.z + step * seat_hz / 5.0
	var hz: = maxf(1.0, seat_hz / 16.0)
	var hx: = maxf(2.0, seat_hx * (92 - absi(step) * 6) / 100.0)
	var v: = [Vector3(c.x - hx, c.y, z - hz), Vector3(c.x + hx, c.y, z - hz), Vector3(c.x + hx, c.y, z + hz), Vector3(c.x - hx, c.y, z + hz)]
	_tack_tri(st, v[0], v[2], v[1], colour)
	_tack_tri(st, v[0], v[3], v[2], colour)



func _tack_arch(st: SurfaceTool, across: Array, top: Array, bottom: Array, z0: float, z1: float, colour: int) -> void :
	var v: = []
	for i in across.size():
		v.append_array([Vector3(across[i], top[i], z0), Vector3(across[i], top[i], z1), Vector3(across[i], bottom[i], z0), Vector3(across[i], bottom[i], z1)])
	for i in across.size() - 1:
		var a: = i * 4
		var b: = a + 4
		for t in [[a, b, b + 1], [a, b + 1, a + 1], [a + 2, b + 3, b + 2], [a + 2, a + 3, b + 3], [a, a + 2, b + 2], [a, b + 2, b], [a + 1, b + 1, b + 3], [a + 1, b + 3, a + 3]]:
			_tack_tri(st, v[t[0]], v[t[1]], v[t[2]], colour)
	var l: = 0
	var r: = (across.size() - 1) * 4
	for t in [[l, l + 1, l + 3], [l, l + 3, l + 2], [r, r + 3, r + 1], [r, r + 2, r + 3]]:
		_tack_tri(st, v[t[0]], v[t[1]], v[t[2]], colour)


func _tack_mesh(st: SurfaceTool) -> MeshInstance3D:
	var m: = MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = _tack_material()
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(m)
	return m


static var _tack_mat: StandardMaterial3D
static func _tack_material() -> StandardMaterial3D:
	if _tack_mat == null:
		_tack_mat = StandardMaterial3D.new()
		_tack_mat.vertex_color_use_as_albedo = true
		_tack_mat.vertex_color_is_srgb = true
		_tack_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_tack_mat.roughness = 1.0
	return _tack_mat



func _play_mount(label: String, rate: float) -> bool:
	var role: String = _mount_roles.get(label, "stand")
	if "walk" in label or "run" in label or label in ["left", "right", "back"]:
		role = "walk"
	var clip: = _mount_clip("ready")
	var moving: bool = role in ["walk", "run"]
	if moving:
		var sprint: = _mount_sprint()
		var fast: = _mount_pace > (GALLOP_FROM - 0.4 if _mount.current == sprint else GALLOP_FROM)
		clip = sprint if fast and sprint != "" else _mount_clip("walk")
	_mount.play(clip, rate)
	return moving



func _mount_sprint() -> String:
	var want: = str(_mount_def.get("sprint", "gallop"))
	if want == "walk":
		return ""
	if _mount.anims.has(want):
		return want
	return "gallop" if _mount.anims.has("gallop") else ""



func _mount_clip(role: String) -> String:
	var own: = str(_mount_def.get(role, ""))
	return own if own != "" and _mount != null and _mount.anims.has(own) else role


var model_npc: = -1
var _npc_form: Node3D
var _form_roles: = {}


func set_npc_form(id: int, info: Dictionary = {}) -> bool:
	_form_roles.clear()
	for role in ["stand", "walk", "run", "atk"]:
		var label: = str(info.get(role, ""))
		if label != "":
			_form_roles[label] = {"stand": "ready", "walk": "walk", "run": "run", "atk": "atk"}[role]
	if model_npc == id:
		return true
	var next: Node3D
	if id >= 0:
		next = load("res://character.gd").new()
		if not next.load_npc(id):
			next.free()
			return false
	if _npc_form != null:
		remove_child(_npc_form)
		_npc_form.queue_free()
	_npc_form = next
	model_npc = id
	current = ""
	prev = ""
	once = false
	hold = false
	if next != null:
		add_child(next)
		next.play(_form_anim("idle"))
	if mi != null:
		mi.visible = next == null
	for key in attachments:
		attachments[key].visible = _attachment_shown(key)
	_show_hairstyle()
	return true


func _form_anim(label: String) -> String:
	if _npc_form == null:
		return label
	if _npc_form.has_anim(label):
		return label
	var role: String = _form_roles.get(label, "ready")
	if "walk" in label or "run" in label:
		role = "walk"
	elif "death" in label or "dead" in label:
		role = "death"
	elif "attack" in label or "atk" in label:
		role = "atk"
	if role == "run" and not _npc_form.has_anim("run"):
		role = "walk"
	if _npc_form.has_anim(role):
		return role
	return "ready" if _npc_form.has_anim("ready") else ""




func add_attachment_data(key, name: String, data: Dictionary) -> bool:
	if lib.is_empty() or data.is_empty():
		return false
	var mesh_key: = name + "@" + _lib_name
	if not _meshes.has(mesh_key):
		_meshes[mesh_key] = _mesh_from(data, lib)
	return add_attachment(key, name)


func add_attachment(key, path: String) -> bool:
	var mesh_key: = path + "@" + _lib_name
	var mesh: ArrayMesh = _meshes.get(mesh_key)
	var existing: = attachments.get(key) as MeshInstance3D
	if reuse_attachments and existing != null and mesh != null and existing.mesh == mesh and str(existing.get_meta("attachment_mesh_key", "")) == mesh_key:
		existing.visible = _attachment_shown(key)
		return true
	remove_attachment(key)
	if mesh == null:
		var txt: = Bundle.text(path)
		if txt == "":
			return false
		var data = JSON.parse_string(txt)
		if typeof(data) != TYPE_DICTIONARY or not data.has("pos") or lib.is_empty():
			return false
		if key is int and key == HEAD_SLOT and not data.has("eye_at"):
			var we: = worn_eyes(data)
			if not we.is_empty():
				data["eye_faces"] = we["faces"]
				data["eye_at"] = we["at"]
				data["eye_size"] = we["size"]
		data["cape"] = key is int and key == CAPE_SLOT
		mesh = _mesh_from(data, lib)
		_meshes[mesh_key] = mesh
	var m: = MeshInstance3D.new()
	m.mesh = mesh
	m.set_meta("attachment_mesh_key", mesh_key)
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(m)
	attachments[key] = m
	m.position = _mount_seat if _mount != null else Vector3.ZERO
	m.visible = _attachment_shown(key)
	_own_materials(m)
	_recolour_worn(m)
	m.set_meta("clan_item", path.get_file().get_basename().to_int() in CLAN_ITEMS)
	_apply_motif(m)
	if mesh.get_meta("lava", false):
		_add_cape_fx(m)
	if mesh.get_meta("skin_glow", false):
		var fx: Node3D = load("res://weapon_skin_fx.gd").new()
		m.add_child(fx)
		fx.setup(m, self)
	if str(mesh.get_meta("whip_fx", "")) != "":
		var wfx: Node3D = load("res://whip_skin_fx.gd").new()
		m.add_child(wfx)
		wfx.setup(m, self, str(mesh.get_meta("whip_fx")), mesh.get_meta("whip_points", {}))
	if str(mesh.get_meta("blade_fx", "")) != "":
		var bfx: Node3D = load("res://blade_skin_fx.gd").new()
		m.add_child(bfx)
		bfx.setup(m, self, str(mesh.get_meta("blade_fx")), mesh.get_meta("blade_points", []))
	if str(mesh.get_meta("cape_fx", "")) != "":
		var cfx: Node3D = load("res://cape_skin_fx.gd").new()
		m.add_child(cfx)
		cfx.setup(m, self, str(mesh.get_meta("cape_fx")))
	if str(mesh.get_meta("helm_fx", "")) != "":
		var hfx: Node3D = load("res://helm_skin_fx.gd").new()
		m.add_child(hfx)
		hfx.setup(m, self, str(mesh.get_meta("helm_fx")))
	if key is int and key == GatherTools.WEAPON_SLOT:
		m.set_meta("wear_path", path)
		_apply_stow()
	if key is String and key == HAIRSTYLE:
		m.set_meta("path", path)
		_show_hairstyle()
	if key is int and key == HEAD_SLOT:
		_apply_eyes()
	return true




const Sheathe: = preload("res://sheathe.gd")
var _stow_place: = ""
var _stow_t: = 0.0
var _stow_tween: Tween



func set_stow(place: String, seconds: = 0.0) -> void :
	if place != "" and not Sheathe.PLACES.has(place):
		return
	if place != "":
		_stow_place = place
	if _stow_tween != null:
		_stow_tween.kill()
		_stow_tween = null
	var goal: = 1.0 if place != "" else 0.0
	_apply_stow()
	if seconds <= 0.0 or not is_inside_tree():
		_set_stow_t(goal)
	else:
		_stow_tween = create_tween()
		_stow_tween.tween_method(_set_stow_t, _stow_t, goal, seconds)



func cycle_stow() -> String:
	var i: = Sheathe.ORDER.find(_stow_place) if _stow_t > 0.5 else -1
	var next: String = Sheathe.ORDER[i + 1] if i + 1 < Sheathe.ORDER.size() else ""
	set_stow(next, 0.2)
	return next


func _set_stow_t(t: float) -> void :
	_stow_t = t
	_stow_values(attachments.get(GatherTools.WEAPON_SLOT), {"stow": t, "pull": _stow_pull()})



func _stow_pull() -> float:
	var place: Dictionary = Sheathe.PLACES.get(_stow_place, {})
	return float(place.get("pull", 0.0)) * _stow_t * 0.0078125



func _apply_stow() -> void :
	var inst: = attachments.get(GatherTools.WEAPON_SLOT) as MeshInstance3D
	if inst == null:
		return
	var values: = {"stow": _stow_t, "pull": _stow_pull()}
	var path: = str(inst.get_meta("wear_path", ""))
	if _stow_place != "" and path != "":
		values["stow_xf"] = Sheathe.xf(Sheathe.geom(path, Bundle.text(path)), _stow_place)
		values["stow_slot"] = int(lib["slots"].get(Sheathe.LABEL, 0))
	_stow_values(inst, values)


func _stow_values(inst: Variant, values: Dictionary) -> void :
	if inst == null or not is_instance_valid(inst):
		return
	var mi3: = inst as MeshInstance3D
	for s in mi3.mesh.get_surface_count():
		var m: = mi3.get_surface_override_material(s) as ShaderMaterial
		while m != null:
			for k in values:
				m.set_shader_parameter(k, values[k])
			m = m.next_pass as ShaderMaterial



func helm_skin() -> String:
	for worn in attachments.values():
		for c in (worn as Node).get_children():
			if c.has_method("helm_skin"):
				return c.helm_skin()
	return ""



func blade_skin() -> String:
	for worn in attachments.values():
		for c in (worn as Node).get_children():
			if c.has_method("blade_skin"):
				return c.blade_skin()
	return ""



func weapon_skin() -> String:
	for worn in attachments.values():
		for c in (worn as Node).get_children():
			if c.has_method("skin_of"):
				return "infernal"
	return ""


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
		t.width = 64
		t.height = 64
		_soft_tex = t
	return _soft_tex




func _add_cape_fx(parent: Node3D) -> void :
	var emitters: = [

		[29, 0.57, 0.04, 0.05, 0.35, 0.45, [[0.0, Color(1.0, 0.9, 0.4, 0.0)], [0.1, Color(1.0, 0.75, 0.2, 1.0)], 
			[0.55, Color(1.0, 0.33, 0.05, 0.8)], [1.0, Color(0.4, 0.04, 0.0, 0.0)]]], 
		[4, 0.72, 0.26, 0.03, 0.15, 0.2, [[0.0, Color(1.0, 0.5, 0.1, 0.0)], [0.3, Color(1.0, 0.42, 0.08, 0.2)], 
			[1.0, Color(0.6, 0.08, 0.0, 0.0)]]], 
	]
	for e in emitters:
		var p: = GPUParticles3D.new()
		p.amount = int(e[0])
		p.lifetime = float(e[1])
		p.local_coords = false
		p.position = Vector3(0, 0.74, -0.19)
		p.visibility_aabb = AABB(Vector3(-4, -2, -4), Vector3(8, 6, 8))
		p.draw_order = GPUParticles3D.DRAW_ORDER_INDEX
		var pm: = ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(0.2, 0.42, 0.03)
		pm.direction = Vector3(0, 1, -0.3)
		pm.spread = 38.0
		pm.initial_velocity_min = float(e[3])
		pm.initial_velocity_max = float(e[4])
		pm.gravity = Vector3(0, float(e[5]), 0)
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 1.2
		pm.turbulence_noise_scale = 2.0
		pm.turbulence_influence_min = 0.05
		pm.turbulence_influence_max = 0.25
		pm.scale_min = 0.6
		pm.scale_max = 1.4
		var grad: = Gradient.new()
		var offs: = PackedFloat32Array()
		var cols: = PackedColorArray()
		for stop in e[6]:
			offs.append(float(stop[0]))
			cols.append(stop[1])
		grad.offsets = offs
		grad.colors = cols
		var ramp: = GradientTexture1D.new()
		ramp.gradient = grad
		pm.color_ramp = ramp
		p.process_material = pm
		var quad: = QuadMesh.new()
		quad.size = Vector2(float(e[2]), float(e[2]))
		var mat: = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.vertex_color_use_as_albedo = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mat.albedo_texture = _soft()
		mat.albedo_color = Color(1.8, 1.4, 1.0)
		quad.material = mat
		p.draw_pass_1 = quad
		parent.add_child(p)
	var light: = OmniLight3D.new()
	light.light_color = Color(1.0, 0.45, 0.12)
	light.light_energy = 0.9
	light.omni_range = 2.6
	light.shadow_enabled = false
	light.position = Vector3(0, 0.8, -0.35)
	parent.add_child(light)


func remove_attachment(key) -> void :
	_equipment_revision += 1
	if attachments.has(key):
		(attachments[key] as Node).queue_free()
		attachments.erase(key)


func has_attachment(key) -> bool:
	return attachments.has(key)







const LOOK_SIZE: = 13


const KIT_HAIR_OFF: = LOOK_SIZE
const KIT_PARTS: = ["head", "jaw", "torso", "arms", "hands", "legs", "feet"]
const TEX_FALLBACK: = Color(0.45, 0.4, 0.35)
static var _kit_file: = {}
static var _hsl_colours: = {}

var _body_mesh: ArrayMesh
var _look_key: = ""
var _look_type: = 0
var look_now: Array = []
var _worn_to: = PackedVector3Array()


static func kit_file() -> Dictionary:
	if _kit_file.is_empty():
		var parsed = JSON.parse_string(Bundle.text(_assets_dir() + "kits.json"))
		_kit_file = parsed if typeof(parsed) == TYPE_DICTIONARY else {"kits": {}, "palette": {}, "defaults": []}
	return _kit_file




const NO_KIT: = -1
const OPTIONAL_PARTS: = [Vector2i(1, 1)]



static func default_look(type: = 0) -> Array:
	var kits: Array = kit_file().get("defaults", [[0, 0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0, 0]])[type]
	var out: Array = [type] + kits.map( func(k): return int(k)) + [0, 0, 0, 0, 0]
	for p in 7:
		if Vector2i(p, type) in OPTIONAL_PARTS:
			out[1 + p] = NO_KIT
	return out



static func kits_of(part: int, type: int) -> Array:
	var out: = []
	for id in kit_file().get("kits", {}):
		if int(kit_file()["kits"][id]["p"]) == part + 7 * type:
			out.append(int(id))
	out.sort()
	if Vector2i(part, type) in OPTIONAL_PARTS:
		out.push_front(NO_KIT)
	return out



static func hsl_colour(hsl: int) -> Color:
	if hsl < 0:
		return TEX_FALLBACK
	if _hsl_colours.has(hsl):
		return _hsl_colours[hsl]
	var hue: = float((hsl >> 10) & 63) / 64.0 + 0.0078125
	var sat: = float((hsl >> 7) & 7) / 8.0 + 0.0625
	var lum: = float(hsl & 127) / 128.0
	var r: = lum
	var g: = lum
	var b: = lum
	if sat != 0.0:
		var q: = lum * (1.0 + sat) if lum < 0.5 else lum + sat - lum * sat
		var p: = 2.0 * lum - q
		r = _hue_channel(p, q, hue + 1.0 / 3.0)
		g = _hue_channel(p, q, hue)
		b = _hue_channel(p, q, hue - 1.0 / 3.0)
	var c: = Color(pow(r, 0.75), pow(g, 0.75), pow(b, 0.75))
	_hsl_colours[hsl] = c
	return c


static func _hue_channel(p: float, q: float, t: float) -> float:
	t = fposmod(t, 1.0)
	if 6.0 * t < 1.0:
		return p + (q - p) * 6.0 * t
	if 2.0 * t < 1.0:
		return q
	if 3.0 * t < 2.0:
		return p + (q - p) * (2.0 / 3.0 - t) * 6.0
	return p



static func palette_size(slot: int) -> int:
	return (kit_file().get("palette", {}).get("to1", [[], [], [], [], []])[slot] as Array).size()



static func palette_colour(slot: int, choice: int) -> Color:
	var to: Array = kit_file()["palette"]["to1"][slot]
	return hsl_colour(int(to[clampi(choice, 0, to.size() - 1)]))




static func compose(look: Array) -> Dictionary:
	var kits: Dictionary = kit_file()["kits"]
	var swap: = look_swap(look)
	var pos: = []
	var label: = []
	var colors: = []
	var parts: = []
	var faces: = 0
	var eyes: = []
	var eye_at: = []
	var eye_size: = 0.0
	for p in KIT_PARTS.size():
		var kit = kits.get(str(int(look[1 + p])))
		if kit == null:
			continue
		if p == 0 and look.size() > KIT_HAIR_OFF and int(look[KIT_HAIR_OFF]) == 1:
			kit = _kit_without_hair(kit)
		pos.append_array(kit["pos"])
		label.append_array(kit["label"])
		for h in kit["hsl"]:
			var c: = hsl_colour(int(swap.get(int(h), int(h))))
			colors.append_array([c.r, c.g, c.b])
		if p == 0:
			var found: = eye_faces(kit)
			for e in found["faces"]:
				eyes.append(faces + int(e))
			eye_at = found["at"]
			eye_size = float(found.get("size", 0.0))
		var n: Array = kit["n"]
		if p == 2 and n.size() > 1:
			parts.append({"name": "torso", "start": faces, "count": int(n[0])})
			parts.append({"name": "hair", "start": faces + int(n[0]), "count": int(kit["hsl"].size()) - int(n[0])})
		else:
			parts.append({"name": KIT_PARTS[p], "start": faces, "count": int(kit["hsl"].size())})
		faces += int(kit["hsl"].size())
	return {"lib": "anims/human", "faces": faces, "rs": [0.0078125, 0.0078125, 0.0078125], "pos": pos, "label": label, "colors": colors, "parts": parts, 
		"eye_faces": eyes, "eye_at": eye_at, "eye_size": eye_size}




static func _kit_without_hair(kit: Dictionary) -> Dictionary:
	var pal: Dictionary = kit_file()["palette"]
	var hair: = [int(pal["from1"][0]), int(pal["from2"][0])]
	var pos: Array = kit["pos"]
	var lab: Array = kit["label"]
	var hsl: Array = kit["hsl"]
	var P: = []
	var L: = []
	var H: = []
	for f in hsl.size():
		if int(hsl[f]) in hair:
			continue
		H.append(hsl[f])
		P.append_array(pos.slice(f * 9, f * 9 + 9))
		L.append_array(lab.slice(f * 3, f * 3 + 3))
	if H.size() == hsl.size():
		return kit
	var out: = kit.duplicate()
	out["pos"] = P
	out["label"] = L
	out["hsl"] = H
	return out






static func eye_faces(kit: Dictionary) -> Dictionary:
	var pos: Array = kit["pos"]
	var lab: Array = kit["label"]
	var hsl: Array = kit["hsl"]
	var cand: = []
	for f in hsl.size():
		if int(hsl[f]) != 0 or int(lab[f * 3]) != 1 or int(lab[f * 3 + 1]) != 1 or int(lab[f * 3 + 2]) != 1:
			continue
		var c: = Vector3.ZERO
		var zlo: = INF
		var zhi: = - INF
		for i in 3:
			var v: = Vector3(pos[f * 9 + i * 3], pos[f * 9 + i * 3 + 1], pos[f * 9 + i * 3 + 2])
			c += v / 3.0
			zlo = minf(zlo, v.z)
			zhi = maxf(zhi, v.z)
		if zhi - zlo > 1.0 or absf(c.x) > 12.0 or c.y < -192.0 or c.y > -170.0:
			continue
		cand.append([f, c, zlo])
	if cand.is_empty():
		return {"faces": [], "at": []}
	var front: = INF
	var low: = - INF
	for e in cand:
		front = minf(front, e[2])
	cand = cand.filter( func(e): return e[2] - front < 1.5)
	for e in cand:
		low = maxf(low, (e[1] as Vector3).y)
	cand = cand.filter( func(e): return (e[1] as Vector3).y > low - 3.0)
	var sides: = [Vector3.ZERO, Vector3.ZERO]
	var count: = [0, 0]
	var faces: = []
	for e in cand:
		var side: = 0 if (e[1] as Vector3).x < 0.0 else 1
		sides[side] += e[1]
		count[side] += 1
		faces.append(e[0])
	if count[0] == 0 or count[1] == 0:
		return {"faces": [], "at": [], "size": 0.0}
	var at: = [sides[0] / count[0], sides[1] / count[1]]
	var size: = 0.0
	for e in cand:
		var side: = 0 if (e[1] as Vector3).x < 0.0 else 1
		var far: = 0.0
		var centre: = Vector2((at[side] as Vector3).x, (at[side] as Vector3).y)
		for i in 3:
			far = maxf(far, Vector2(pos[int(e[0]) * 9 + i * 3], pos[int(e[0]) * 9 + i * 3 + 1]).distance_to(centre))
		size += far / cand.size()
	return {"faces": faces, "at": at, "size": size}





static func worn_eyes(data: Dictionary) -> Dictionary:
	var pos: Array = data.get("pos", [])
	var lab: Array = data.get("label", [])
	var col: Array = data.get("colors", [])
	var n: = lab.size() / 3
	if n == 0 or pos.size() < n * 9 or col.size() < n * 3:
		return {}
	var skin: = _worn_from()
	var tag: = []
	var skin_faces: = 0
	for f in n:
		var r: = float(col[f * 3])
		var g: = float(col[f * 3 + 1])
		var b: = float(col[f * 3 + 2])
		var black: = r + g + b < 0.01
		tag.append(0 if black else 1)
		if black or int(lab[f * 3]) != 1:
			continue
		for c in skin:
			if absf(c.x - r) < 0.01 and absf(c.y - g) < 0.01 and absf(c.z - b) < 0.01:
				skin_faces += 1
				break
	if skin_faces < 6:
		return {}
	var found: = eye_faces({"pos": pos, "label": lab, "hsl": tag})
	return found if not (found.get("at", []) as Array).is_empty() else {}



static func look_swap(look: Array) -> Dictionary:
	var pal: Dictionary = kit_file()["palette"]
	var swap: = {}
	for slot in 5:
		var choice: = int(look[8 + slot])
		var to1: Array = pal["to1"][slot]
		if choice >= 0 and choice < to1.size():
			swap[int(pal["from1"][slot])] = int(to1[choice])
			var to2: Array = pal["to2"][slot]
			if choice < to2.size():
				swap[int(pal["from2"][slot])] = int(to2[choice])
	return swap



func set_look(look: Array) -> void :
	if mi == null or _body_mesh == null:
		return
	var key: = "look:" + ",".join(look.map( func(v): return str(int(v)))) if look.size() >= LOOK_SIZE and not kit_file()["kits"].is_empty() else ""
	if key == _look_key:
		return
	var mesh: ArrayMesh = _body_mesh
	if key != "":
		if not _meshes.has(key):
			var data: = compose(look)
			_meshes[key] = _mesh_from(data, lib) if int(data["faces"]) > 0 else _body_mesh
		mesh = _meshes[key]
	_look_key = key
	_look_type = int(look[0]) if key != "" else 0
	look_now = look.duplicate() if key != "" else []
	_worn_to = _worn_colours(look) if key != "" else PackedVector3Array()
	for worn in attachments.values():
		_recolour_worn(worn)
	for s in mi.mesh.get_surface_count():
		_pose_mats.erase(mi.mesh.surface_get_material(s))
	mi.mesh = mesh
	_own_materials(mi)
	part_surfaces = mesh.get_meta("parts", {})
	set_hidden_parts(_hidden_last)
	_apply_eyes()




var eye_colours: = [Color.WHITE, Color.WHITE]
var eye_mode: = 0
var eye_style: = {}


func set_eyes(left: Color, right: Color, mode: int, style: = {}) -> void :
	eye_colours = [left, right]
	eye_mode = mode
	eye_style = style
	_apply_eyes()




func eye_centres() -> Array:
	if not head_shown():
		var hood: = attachments.get(HEAD_SLOT) as MeshInstance3D
		return hood.mesh.get_meta("eye_at", []) if hood != null and hood.mesh != null else []
	return mi.mesh.get_meta("eye_at", []) if mi != null and mi.mesh != null else []



func head_shown() -> bool:
	return not ("head" in _hidden_last)


func _apply_eyes() -> void :
	if mi == null:
		return
	if part_surfaces.has("head"):
		var m: = _pose_mats.get(mi.mesh.surface_get_material(int(part_surfaces["head"]))) as ShaderMaterial
		if m != null:
			_eye_params(m, mi.mesh.get_meta("eye_at", []) if head_shown() else [], float(mi.mesh.get_meta("eye_size", 3.0)))
	var hood: = attachments.get(HEAD_SLOT) as MeshInstance3D
	if hood != null and hood.mesh != null and not (hood.mesh.get_meta("eye_at", []) as Array).is_empty():
		var at: Array = hood.mesh.get_meta("eye_at", []) if not head_shown() else []
		for s in hood.mesh.get_surface_count():
			var m: = hood.get_surface_override_material(s) as ShaderMaterial
			while m != null:
				_eye_params(m, at, float(hood.mesh.get_meta("eye_size", 3.0)))
				m = m.next_pass as ShaderMaterial



func _eye_params(m: ShaderMaterial, at: Array, size: float) -> void :
	m.set_shader_parameter("eye_mode", eye_mode if not at.is_empty() else 0)
	m.set_shader_parameter("eye_l", Vector3(eye_colours[0].r, eye_colours[0].g, eye_colours[0].b))
	m.set_shader_parameter("eye_r", Vector3(eye_colours[1].r, eye_colours[1].g, eye_colours[1].b))
	if not at.is_empty():
		m.set_shader_parameter("eye_cl", at[0])
		m.set_shader_parameter("eye_cr", at[1])
		m.set_shader_parameter("eye_size", size)
	m.set_shader_parameter("eye_pupil", int(eye_style.get("pupil", 0)))
	m.set_shader_parameter("eye_pupil_r", float(eye_style.get("pupil_r", 0.3)))
	m.set_shader_parameter("eye_dark", float(eye_style.get("dark", 0.0)))
	m.set_shader_parameter("eye_glow", float(eye_style.get("glow", 1.6)))
	m.set_shader_parameter("eye_pulse", float(eye_style.get("pulse", 0.12)))
	m.set_shader_parameter("eye_flicker", float(eye_style.get("flicker", 0.0)))
	m.set_shader_parameter("eye_iris", int(eye_style.get("iris", 0)))
	m.set_shader_parameter("eye_speed", float(eye_style.get("speed", 2.4)))
	var c2: = Color.html("#" + str(eye_style["c2"])) if str(eye_style.get("c2", "")).is_valid_html_color() else Color.WHITE
	m.set_shader_parameter("eye_c2", Vector3(c2.r, c2.g, c2.b))
	var pc: = Color.html("#" + str(eye_style["pc"])) if str(eye_style.get("pc", "")).is_valid_html_color() else Color.BLACK
	m.set_shader_parameter("eye_pc", Vector3(pc.r, pc.g, pc.b))
	m.set_shader_parameter("eye_pe", float(eye_style.get("pe", 0.0)))



func wear_path(id: int) -> String:
	if _look_type == 1:
		var own: = preload("res://asset_path.gd").of("res://assets/wear/b/%d.json" % id)
		if Bundle.has(own):
			return own
	return preload("res://asset_path.gd").of("res://assets/wear/%d.json" % id)



static func _worn_from() -> PackedVector3Array:
	var pal: Dictionary = kit_file()["palette"]
	var out: = PackedVector3Array()
	for v in Array(pal["from1"]) + Array(pal["from2"]).slice(0, 2):
		var c: = hsl_colour(int(v))
		out.append(Vector3(c.r, c.g, c.b))
	return out


static func _worn_colours(look: Array) -> PackedVector3Array:
	var pal: Dictionary = kit_file()["palette"]
	var out: = PackedVector3Array()
	for i in 7:
		var to: Array = pal["to1"][i] if i < 5 else pal["to2"][i - 5]
		var c: = hsl_colour(int(to[clampi(int(look[8 + i % 5]), 0, to.size() - 1)]))
		out.append(Vector3(c.r, c.g, c.b))
	return out


func _recolour_worn(worn: MeshInstance3D) -> void :
	for s in worn.mesh.get_surface_count():
		var m: = worn.get_surface_override_material(s) as ShaderMaterial
		while m != null:
			m.set_shader_parameter("recolor", not _worn_to.is_empty())
			if not _worn_to.is_empty():
				m.set_shader_parameter("re_from", _worn_from())
				m.set_shader_parameter("re_to", _worn_to)
			m = m.next_pass as ShaderMaterial


var _hidden_last: Array = []
var first_person_view: = false



func _attachment_shown(key: Variant) -> bool:
	return _npc_form == null and not (_mount != null and key in MOUNT_HIDDEN) and not (first_person_view and key in [HEAD_SLOT, HAIRSTYLE])



func set_first_person_view(on: bool) -> void :
	if first_person_view == on:
		return
	first_person_view = on
	set_hidden_parts(_hidden_last)
	var helm: Node3D = attachments.get(HEAD_SLOT)
	if helm != null:
		helm.visible = _attachment_shown(HEAD_SLOT)



func set_hidden_parts(names: Array) -> void :
	if mi == null:
		return
	_hidden_last = names
	var hidden: = names.duplicate()
	if first_person_view:
		for part in ["head", "jaw", "hair"]:
			if part not in hidden: hidden.append(part)
	var visible_body: = preload("res://character_body_mesh.gd").visible_mesh(mi.mesh, hidden)
	if mi.mesh != visible_body:
		mi.mesh = visible_body

		_own_materials(mi)
		part_surfaces = visible_body.get_meta("parts", {})
	if _hidden_mat == null:
		var sh: = Shader.new()
		sh.code = "shader_type spatial;\nvoid fragment() { discard; }\n"
		_hidden_mat = ShaderMaterial.new()
		_hidden_mat.shader = sh
	for part in part_surfaces:
		var surface: int = part_surfaces[part]
		var shown: Material = _pose_mats.get(mi.mesh.surface_get_material(surface))
		mi.set_surface_override_material(surface, _hidden_mat if part in names or (first_person_view and part in ["head", "jaw", "hair"]) else shown)
	_show_hairstyle()
	_apply_eyes()




const HAIRSTYLE: = "hairstyle"


func _show_hairstyle() -> void :
	var hs: Node3D = attachments.get(HAIRSTYLE)
	if hs != null:
		hs.visible = not first_person_view and _npc_form == null and not ("hair" in _hidden_last or "head" in _hidden_last)




func anim_length(anim_name: String) -> float:
	if "@" in anim_name:
		var pt: = part(anim_name)
		var whole: = anim_length(pt[0])
		return minf(pt[2], whole - pt[1]) if pt[2] > 0.0 else maxf(whole - pt[1], 0.0)
	if _npc_form != null:
		return _npc_form.anim_length(_form_anim(anim_name))
	if not anims.has(anim_name):
		return 0.0
	return _anim_length(anims[anim_name])



func anim_seq_info(anim_name: String) -> Array:
	var pt: = part(anim_name)
	anim_name = pt[0]
	if _npc_form != null:
		return _npc_form.anim_seq_info(_form_anim(anim_name))
	if not anims.has(anim_name):
		return [-1, PackedInt32Array()]
	var a: Dictionary = anims[anim_name]
	return [int(a.get("seq", -1)), a["delays"], pt[1], pt[2]]


func has_anim(anim_name: String) -> bool:
	anim_name = anim_name.get_slice("@", 0).get_slice("#", 0)
	if _npc_form != null:
		return _form_anim(anim_name) != ""
	return anims.has(anim_name)




static func part(anim_name: String) -> Array:
	if not "@" in anim_name:
		return [anim_name, 0.0, 0.0]
	var tail: = anim_name.get_slice("@", 1)
	return [anim_name.get_slice("@", 0), maxf(float(tail.get_slice("+", 0)), 0.0), maxf(float(tail.get_slice("+", 1)), 0.0) if "+" in tail else 0.0]


func is_busy() -> bool:
	if _npc_form != null:
		return _npc_form.is_busy()
	return once




var fade_seconds: = FADE_SECONDS
var prev_once: = false
var prev_speed: = 1.0


var seat_clip: = ""



func play_once(anim_name: String, new_speed: = 1.0, blend: = -1.0) -> void :
	if _mount != null:
		return
	var pt: = part(anim_name)
	anim_name = pt[0]
	if _npc_form != null:
		current = anim_name
		_npc_form.play_once(_form_anim(anim_name), new_speed, blend)
		return
	if not anims.has(anim_name):
		return
	prev_once = once
	prev_speed = speed
	fade_seconds = blend if blend > 0.0 else FADE_SECONDS
	speed = new_speed
	prev = current
	prev_time = time
	current = anim_name
	time = pt[1]
	_unseen_owed = 0.0
	_pose_phase = 0.0
	once_end = pt[1] + pt[2] if pt[2] > 0.0 else 0.0
	once = true
	hold = false
	fade = 0.0 if prev != "" else 1.0



func play_hold(anim_name: String, new_speed: = 1.0) -> void :
	if _npc_form != null:
		current = anim_name
		hold = true
		_npc_form.play_hold(_form_anim(anim_name), new_speed)
		return
	if not anims.has(anim_name):
		return
	play_once(anim_name, new_speed)
	hold = true


func release() -> void :
	if _npc_form != null:
		_npc_form.release()
	hold = false
	once = false


func play(anim_name: String, new_speed: = 1.0) -> void :


	var asked: = anim_name
	var held: = -1
	var span: = Vector2i(-1, -1)
	if "#" in anim_name:
		var frames: = anim_name.get_slice("#", 1)
		anim_name = anim_name.get_slice("#", 0)
		if "-" in frames:
			span = Vector2i(maxi(int(frames.get_slice("-", 0)), 0), int(frames.get_slice("-", 1)))
		else:
			held = maxi(int(frames), 0)
			new_speed = 0.0
	if _mount != null:


		var moving: = _play_mount(asked, 1.0 if held >= 0 else new_speed)
		anim_name = _mount_def["seat_walk"] if moving and _mount_def.has("seat_walk") else _mount_def["seat"]
		new_speed = 0.0 if int(_mount_def["frame"]) >= 0 else 1.0
		asked = anim_name
		held = -1
	if _npc_form != null:

		if not _npc_form.is_busy():
			current = anim_name
		_npc_form.play(_form_anim(asked), 1.0 if held >= 0 or span.y > span.x else new_speed)
		return
	if anims.has(anim_name):
		_loop_anim = asked
		_loop_speed = new_speed
		_span_anim = anim_name if span.y > span.x else ""
		if _span_anim != "":
			_span = Vector2(_frame_time(anim_name, span.x), _frame_time(anim_name, span.y))
	if once:
		return
	speed = new_speed
	if not anims.has(anim_name) or (anim_name == current and held < 0):
		return
	if anim_name == current:
		time = _frame_time(anim_name, held)
		return

	if anims.has(current) and int(anims[anim_name].get("seq", -1)) >= 0 and int(anims[anim_name]["seq"]) == int(anims[current].get("seq", -2))\
	and int(anims[anim_name]["count"]) == int(anims[current]["count"]):
		current = anim_name
		return
	prev_once = false
	prev_speed = new_speed
	fade_seconds = FADE_SECONDS
	prev = current
	prev_time = time
	current = anim_name
	time = 0.0
	_unseen_owed = 0.0
	_pose_phase = 0.0
	if _mount != null and int(_mount_def["frame"]) >= 0 and anim_name == _mount_def["seat"]:
		var delays: Array = anims[anim_name]["delays"]
		for f in mini(int(_mount_def["frame"]), delays.size() - 1):
			time += delays[f] * TICK_SECONDS
	if held >= 0:
		time = _frame_time(anim_name, held)
	elif _span_anim == anim_name:
		time = _span.x
		_span_phase = 0.0
	fade = 0.0 if prev != "" else 1.0



func _frame_time(anim_name: String, frame: int) -> float:
	var delays: Array = anims[anim_name]["delays"]
	var t: = 0.0
	for f in mini(frame, delays.size() - 1):
		t += delays[f] * TICK_SECONDS
	return t


var _tail_anim: = ""
var _tail_frame: = 0




func play_loop(anim_name: String, step: int, new_speed: = 1.0) -> void :
	if anims.has(anim_name):
		var count: int = anims[anim_name]["delays"].size()
		_tail_anim = anim_name
		_tail_frame = count - step if step > 0 and step < count else 0
	play(anim_name, new_speed)



func _tail_start(a: Dictionary) -> float:
	var total: = 0.0
	for i in _tail_frame:
		total += a["delays"][i] * TICK_SECONDS
	return total



func loop_seconds(anim_name: String) -> float:
	if _npc_form != null or anim_name != _tail_anim:
		return anim_length(anim_name)
	return anim_length(anim_name) - _tail_start(anims[anim_name])


func _anim_length(a: Dictionary) -> float:
	if a.has("seconds"):
		return a["seconds"]
	var total: = 0.0
	for d in a["delays"]:
		total += d * TICK_SECONDS
	a["seconds"] = total
	return total



func _pose(anim_name: String, t: float, weight: float, wrap: bool) -> Vector4:
	var a: Dictionary = anims[anim_name]
	if lib.has("pager"):
		lib["pager"].need(anim_name)
	var delays: PackedInt32Array = a["delays"]
	var k: = 0
	for i in delays.size():
		var dur: = delays[i] * TICK_SECONDS
		k = i
		if t < dur:
			break
		t -= dur
	var w: = 0.0 if stepped else clampf(t / (delays[k] * TICK_SECONDS), 0.0, 1.0)
	var next: = (k + 1) % delays.size() if wrap else mini(k + 1, delays.size() - 1)
	if wrap and anim_name == _tail_anim and k == delays.size() - 1:
		next = _tail_frame
	var start: int = a["start"]
	return Vector4(start + k, start + next, w, weight)


var _pose_a: = Vector4.ZERO
var _pose_b: = Vector4.ZERO
var legs_anim: = ""
var legs_speed: = 1.0
var _legs_time: = 0.0
var _legs_w: = 0.0
var _legs_shown: = false



func set_legs(anim_name: String, new_speed: = 1.0) -> void :
	if _mount != null:
		anim_name = ""
	if anim_name != "" and not anims.has(anim_name):
		anim_name = ""
	if anim_name != legs_anim and anim_name != "":
		_legs_time = 0.0 if legs_anim == "" else _legs_time
	legs_anim = anim_name
	legs_speed = new_speed


var _shift_sent: = Vector3.ZERO



func _seat_shift(legs_pose: Vector4) -> Vector3:
	var fx = load("res://weapon_skin_fx.gd")
	var mid_body: = Vector3.ZERO
	for h in RIDER_HIPS:
		mid_body += fx.label_transform(self, int(h[0])) * (h[1] as Vector3) / RIDER_HIPS.size()
	var keep_a: = _pose_a
	var keep_b: = _pose_b
	_pose_a = Vector4(legs_pose.x, legs_pose.y, legs_pose.z, 1.0)
	_pose_b = Vector4.ZERO
	var mid_sit: = Vector3.ZERO
	for h in RIDER_HIPS:
		mid_sit += fx.label_transform(self, int(h[0])) * (h[1] as Vector3) / RIDER_HIPS.size()
	_pose_a = keep_a
	_pose_b = keep_b
	return mid_sit - mid_body


func _update_legs(delta: float) -> void :

	var seat_legs: = seat_clip != "" and once and _mount == null and _npc_form == null and anims.has(seat_clip)
	if seat_legs and legs_anim != seat_clip:
		legs_anim = seat_clip
		legs_speed = 1.0
	elif not seat_legs and legs_anim != "" and legs_anim == seat_clip:
		legs_anim = ""
	var want: = 1.0 if legs_anim != "" else 0.0
	_legs_w = move_toward(_legs_w, want, delta / LEG_FADE_SECONDS)
	if legs_anim != "":
		_legs_time = fposmod(_legs_time + delta * legs_speed, _anim_length(anims[legs_anim]))

	var pose: = _pose(legs_anim, _legs_time, _legs_w, true) if legs_anim != "" else Vector4.ZERO
	if legs_anim == "":
		pose = _legs_last
		pose.w = _legs_w
	else:
		_legs_last = pose
	if _legs_w <= 0.0:
		pose = Vector4.ZERO
		_legs_last = Vector4.ZERO
	_legs_shown = _legs_w > 0.0



	var shift: = _seat_shift(pose) * pose.w if pose.w > 0.0 else Vector3.ZERO
	if shift != _shift_sent:
		_shift_sent = shift
		for src in _pose_mats:
			(_pose_mats[src] as ShaderMaterial).set_shader_parameter("upper_shift", shift)
	if pose != _legs_sent:
		_legs_sent = pose
		for src in _pose_mats:
			(_pose_mats[src] as ShaderMaterial).set_shader_parameter("legs_a", pose)





const CAPE_WIND: = "a1462"
const CAPE_NECK: = 2
var _cape_time: = 0.0
var _cape_w: = 0.0
var _cape_sent: = Vector4.ZERO
var _cape_fix_sent: = Projection.IDENTITY

func _update_cape(delta: float) -> void :
	var on: bool = _mount != null and not _mount_def.has("seat_walk") and anims.has(CAPE_WIND) and _mount.current != _mount_clip("ready")
	_cape_w = move_toward(_cape_w, 1.0 if on else 0.0, delta / LEG_FADE_SECONDS)
	var pose: = Vector4.ZERO
	var fix: = Projection.IDENTITY
	if _cape_w > 0.0 and anims.has(CAPE_WIND):
		_cape_time = fposmod(_cape_time + delta, _anim_length(anims[CAPE_WIND]))
		pose = _pose(CAPE_WIND, _cape_time, 1.0, true)
		var fx = load("res://weapon_skin_fx.gd")
		var keep_a: = _pose_a
		var keep_b: = _pose_b
		var own: Transform3D = fx.label_transform(self, CAPE_NECK)
		_pose_a = pose
		_pose_b = Vector4.ZERO
		var wind: Transform3D = fx.label_transform(self, CAPE_NECK)
		_pose_a = keep_a
		_pose_b = keep_b
		if absf(wind.basis.determinant()) > 1e-06:
			fix = Projection(own * wind.affine_inverse())
		pose.w = _cape_w
	if pose != _cape_sent or fix != _cape_fix_sent:
		_cape_sent = pose
		_cape_fix_sent = fix
		for src in _pose_mats:
			(_pose_mats[src] as ShaderMaterial).set_shader_parameter("cape_a", pose)
			(_pose_mats[src] as ShaderMaterial).set_shader_parameter("cape_fix", fix)


var _legs_last: = Vector4.ZERO
var _legs_sent: = Vector4.ZERO
var _pose_a_sent: = Vector4.ZERO
var _pose_b_sent: = Vector4.ZERO
static var buffered_poses: = true
var _pose_buffer: Node
var _pose_slot: = -1
var _pose_via_buffer: = false

func _exit_tree() -> void :
	if _pose_slot >= 0 and is_instance_valid(_pose_buffer):
		_pose_buffer.release(_pose_slot)
	if _pose_via_buffer:
		for mat in _pose_mats.values():
			mat.set_shader_parameter("pose_slot", -1)
			mat.set_shader_parameter("pose_a", _pose_a_sent)
			mat.set_shader_parameter("pose_b", _pose_b_sent)
	_pose_slot = -1
	_pose_via_buffer = false




var _pose_mats: = {}





const MOTIF_SLOTS: = [88, 12]

const CLAN_ITEMS: = [25712, 25714, 25715, 25716, 25717, 25718, 25719, 25720, 25721, 25723, 25724, 25725, 25726, 25727, 25728, 25729]
var motif: = [-1, -1, 0, 0]


const MOTIF_TINTS: = [Color.WHITE, Color("#2a2625"), Color("#da9935"), Color("#353666"), Color("#9b1710"), Color("#7d9705"), Color("#dcda43"), 
	Color("#c4cdd7"), Color("#996db2")]
static var _tinted: = {}


func set_motif(top: int, bottom: int, top_tint: = 0, bottom_tint: = 0) -> void :
	if motif == [top, bottom, top_tint, bottom_tint]:
		return
	motif = [top, bottom, top_tint, bottom_tint]
	for k in attachments:
		if attachments[k] is MeshInstance3D:
			_apply_motif(attachments[k])


func _apply_motif(inst: MeshInstance3D) -> void :
	if not inst.get_meta("clan_item", false):
		return
	var by_tex: Dictionary = inst.mesh.get_meta("tex_surfaces", {}) if inst.mesh != null else {}
	for i in MOTIF_SLOTS.size():
		var tex: Texture2D = _image_texture("tex/%d.png" % (int(motif[i]) if int(motif[i]) >= 0 else MOTIF_SLOTS[i]))
		if int(motif[i]) >= 0 and tex != null:
			tex = _tint_texture(tex, int(motif[i]), clampi(int(motif[i + 2]), 0, MOTIF_TINTS.size() - 1))
		for s in by_tex.get(MOTIF_SLOTS[i], []):
			var mat: = inst.get_surface_override_material(s) as ShaderMaterial
			if mat != null and tex != null:
				mat.set_shader_parameter("skin_img", tex)



static func _tint_texture(tex: Texture2D, id: int, tint: int) -> Texture2D:
	if tint <= 0:
		return tex
	var key: = "%d:%d" % [id, tint]
	if not _tinted.has(key):
		var img: Image = tex.get_image()
		if img == null:
			return tex
		img = img.duplicate()
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		var c: Color = MOTIF_TINTS[tint]
		for y in img.get_height():
			for x in img.get_width():
				var p: = img.get_pixel(x, y)
				img.set_pixel(x, y, Color(p.r * c.r, p.g * c.g, p.b * c.b, p.a))
		img.generate_mipmaps()
		_tinted[key] = ImageTexture.create_from_image(img)
	return _tinted[key]


func _own_materials(inst: MeshInstance3D) -> void :
	var mesh: = inst.mesh
	for s in mesh.get_surface_count():
		var src: Material = mesh.surface_get_material(s)
		if src == null:
			continue
		inst.set_surface_override_material(s, _own_material(src))


func _own_material(src: Material) -> ShaderMaterial:
	if not _pose_mats.has(src):
		var m: = preload("res://world_fx.gd").copy_material(src as ShaderMaterial)
		m.set_shader_parameter("pose_a", _pose_a)
		m.set_shader_parameter("pose_b", _pose_b)
		m.set_shader_parameter("legs_a", _legs_last if _legs_shown else Vector4.ZERO)
		m.set_shader_parameter("upper_shift", _shift_sent)
		m.set_shader_parameter("cape_a", _cape_sent)
		m.set_shader_parameter("cape_fix", _cape_fix_sent)
		m.set_shader_parameter("tint", _tint)
		if _pose_via_buffer:
			m.set_shader_parameter("pose_buffer", _pose_buffer.texture)
			m.set_shader_parameter("pose_slot", _pose_slot)
		_pose_mats[src] = m
		if src.next_pass != null:
			m.next_pass = _own_material(src.next_pass)
	return _pose_mats[src]


func _pose_instance(_m: MeshInstance3D, a: Vector4, b: Vector4) -> void :
	var changed_a: = a != _pose_a_sent
	var changed_b: = b != _pose_b_sent
	var buffered: = buffered_poses and cull_unseen and is_inside_tree()
	if buffered and _pose_slot < 0:
		_pose_buffer = preload("res://character_pose_buffer.gd").for_actor(self)
		if _pose_buffer != null: _pose_slot = _pose_buffer.acquire(self)
	buffered = buffered and _pose_slot >= 0 and is_instance_valid(_pose_buffer)
	if buffered != _pose_via_buffer:
		for mat in _pose_mats.values():
			mat.set_shader_parameter("pose_slot", _pose_slot if buffered else -1)
			if buffered: mat.set_shader_parameter("pose_buffer", _pose_buffer.texture)
		_pose_via_buffer = buffered
		changed_a = true
		changed_b = true
	if not changed_a and not changed_b:
		return
	_pose_a_sent = a
	_pose_b_sent = b
	if buffered:
		_pose_buffer.write(_pose_slot, a, b)
		return
	for src in _pose_mats:
		var mat: ShaderMaterial = _pose_mats[src]
		if changed_a:
			mat.set_shader_parameter("pose_a", a)
		if changed_b:
			mat.set_shader_parameter("pose_b", b)




var stop_left: = 0.0
var _stop_owed: = 0.0


func hitstop(seconds: float) -> void :
	stop_left = maxf(stop_left, minf(seconds, 0.3))



var _flash_left: = 0.0
var _flash_len: = 1.0
var _flash_color: = Color.BLACK
var _guide_glow: = Color(0, 0, 0, 0)
var _hint_glow: = 0.0




var _tint: = Color(0, 0, 0, 0)


func set_tint(colour: Color) -> void :
	if colour == _tint:
		return
	_tint = colour
	for m in _pose_mats.values():
		(m as ShaderMaterial).set_shader_parameter("tint", _tint)


func flash(color: Color, seconds: float) -> void :
	_flash_color = color
	_flash_len = maxf(seconds, 0.01)
	_flash_left = _flash_len



func guide_glow(colour: Color) -> void :
	if colour != _guide_glow:
		_guide_glow = colour
		_tick_flash(0.0)




const OUTLINE_PX: = 1.5
var _outline: = []
var _outline_mats: Array = []
static var _outline_shaders: = {}


func guide_outline(colour: Color) -> void :
	var body: = mi.get_surface_override_material(0) as ShaderMaterial if mi != null and mi.mesh != null and mi.mesh.get_surface_count() > 0 else null
	var want: = [colour, mi.mesh, body] if colour.a > 0.0 and body != null else []
	if want == _outline:
		return
	_outline = want
	for m in _outline_mats:
		_pose_mats.erase(m)
	_outline_mats.clear()
	if mi != null:
		mi.material_overlay = null
	if want.is_empty():
		return
	var first: ShaderMaterial = null
	var last: ShaderMaterial = null
	for at in [Vector2.ZERO, Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var m: = ShaderMaterial.new()
		m.shader = _outline_shader(body.shader, at == Vector2.ZERO)
		for u in body.shader.get_shader_uniform_list():
			var v = body.get_shader_parameter(u.name)
			if v != null:
				m.set_shader_parameter(u.name, v)
		m.set_shader_parameter("outline_at", at * OUTLINE_PX * maxf(1.0, preload("res://ui_scale.gd").screen()))
		m.set_shader_parameter("outline_colour", colour)
		m.render_priority = 1 if at == Vector2.ZERO else 2
		_pose_mats[m] = m
		_outline_mats.append(m)
		if first == null:
			first = m
		else:
			last.next_pass = m
		last = m
	mi.material_overlay = first


static func _outline_shader(base: Shader, mark: bool) -> Shader:
	var key: = [base.get_instance_id(), mark]
	if not _outline_shaders.has(key):
		var code: = WebColour.code_of(base)
		var modes: = RegEx.create_from_string("render_mode [^;]*;")
		code = modes.sub(code, "render_mode cull_disabled, unshaded, depth_draw_never, shadows_disabled, fog_disabled%s;\nstencil_mode %s, 64;\nuniform vec2 outline_at;\nuniform vec4 outline_colour : source_color;"
			%[", depth_test_disabled" if mark else "", "write, compare_always" if mark else "read, compare_not_equal"])
		code = code.substr(0, code.find("void fragment()")).strip_edges().trim_suffix("}") + """	vec4 op = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	op.xy += outline_at * 2.0 / VIEWPORT_SIZE * op.w;
	POSITION = op;
}
void fragment() { ALBEDO = outline_colour.rgb; ALPHA = %s; }
""" %("0.0" if mark else "outline_colour.a")
		var sh: = Shader.new()
		sh.code = code
		_outline_shaders[key] = sh
	return _outline_shaders[key]


func hint_glow(amount: float) -> void :
	_hint_glow = amount
	_tick_flash(0.0)


func _tick_flash(delta: float) -> void :
	_flash_left = maxf(_flash_left - delta, 0.0)
	var glow: Color = _flash_color * (_flash_left / _flash_len) + Color(_hint_glow, _hint_glow, _hint_glow, 0.0) + _guide_glow
	for m in _pose_mats.values():
		(m as ShaderMaterial).set_shader_parameter("hit_flash", Vector3(glow.r, glow.g, glow.b))





var cull_unseen: = false
var cull_radius: = 8.0
var _unseen_owed: = 0.0
var _pose_phase: = 0.0
static var far_steps: = true
static var shadow_lods: = true
static var _view_at: = Vector3.ZERO
static var _view_frame: = -1
static var _view_planes: Array[Plane] = []
var _shadow_wait: = 0.0
var _shadow_far: = false



func _shadow_lod(delta: float) -> void :
	_shadow_wait -= delta
	if _shadow_wait > 0.0:
		return
	_shadow_wait = 0.2
	var distance: = global_position.distance_to(_view_at) - cull_radius
	_shadow_far = shadow_lods and distance > (32.0 if _shadow_far else 40.0)
	var meshes: Array = attachments.values()
	if mi != null:
		meshes.append(mi)
	for mesh in meshes:
		if not mesh is MeshInstance3D:
			continue
		if not mesh.has_meta("near_shadow_mode"):
			mesh.set_meta("near_shadow_mode", mesh.cast_shadow)
		var mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if _shadow_far else int(mesh.get_meta("near_shadow_mode"))
		if mesh.cast_shadow != mode:
			mesh.cast_shadow = mode

func _seen() -> bool:
	if not is_visible_in_tree():
		return false
	var f: = Engine.get_process_frames()
	if f != _view_frame:
		_view_frame = f
		var cam: = get_viewport().get_camera_3d()
		_view_planes = cam.get_frustum() if cam != null else ([] as Array[Plane])
		_view_at = cam.global_position if cam != null else global_position
	if _view_planes.is_empty():
		return true
	var at: = global_position + Vector3(0.0, cull_radius * 0.5, 0.0)
	for plane in _view_planes:
		if plane.distance_to(at) > cull_radius:
			return false
	return true




func _step_secs() -> float:
	if not far_steps:
		return 0.0
	var d: = global_position.distance_squared_to(_view_at)
	if OS.has_feature("android"):
		return 1.0 / 60.0 if d < 26.0 * 26.0 else (0.1 if d < 38.0 * 38.0 else 0.2)
	return 1.0 / 60.0 if d < 20.0 * 20.0 else (1.0 / 30.0 if d < 32.0 * 32.0 else (1.0 / 15.0 if d < 48.0 * 48.0 else 0.1))




var _floor_occlusion_y: = -1000000000.0
func set_floor_occlusion(height: float) -> void :
	if OS.has_feature("web"):
		return
	if height == -1000000000.0 and _floor_occlusion_y == height:
		return
	_floor_occlusion_y = height
	var meshes: Array = attachments.values()
	if mi != null:
		meshes.append(mi)
	for mesh: MeshInstance3D in meshes:


		if mesh.get_meta(&"_actor_floor_y", INF) != height:
			mesh.set_instance_shader_parameter("actor_floor_y", height)
			mesh.set_meta(&"_actor_floor_y", height)
	for form in [_npc_form, _mount]:
		if form != null:
			form.set_floor_occlusion(height)


var _elapsed_visual_clock: = false
var _visual_clock_usec: = 0



func use_elapsed_visual_clock() -> void :
	_elapsed_visual_clock = true
	_visual_clock_usec = Time.get_ticks_usec()

func _notification(what: int) -> void :
	if _elapsed_visual_clock and what in [NOTIFICATION_PAUSED, NOTIFICATION_UNPAUSED, NOTIFICATION_DISABLED, NOTIFICATION_ENABLED]:
		_visual_clock_usec = Time.get_ticks_usec()

func _process(delta: float) -> void :
	if _elapsed_visual_clock:
		var now: = Time.get_ticks_usec()
		if is_processing() and _visual_clock_usec > 0:
			delta = (now - _visual_clock_usec) / 1000000.0 * Engine.time_scale
		_visual_clock_usec = now
	if _npc_form != null:
		_npc_form.cull_unseen = cull_unseen
	if _mount != null:
		_mount.cull_unseen = cull_unseen
	if cull_unseen:
		var seen: = _seen()
		_shadow_lod(delta)
		var interval: = _step_secs()
		_pose_phase = _pose_phase + delta if seen else 0.0
		if not seen or _pose_phase + 1e-06 < interval:
			_unseen_owed = minf(_unseen_owed + delta, 5.0)
			return
		_pose_phase = maxf(_pose_phase - interval * floorf((_pose_phase + 1e-06) / interval), 0.0) if interval > 0.0 else 0.0
		delta += _unseen_owed
		_unseen_owed = 0.0
	if _mount != null:
		_step_mount(delta)
	if _npc_form != null:
		_npc_form.hold = hold
		return
	if _flash_left > 0.0:
		_tick_flash(delta)
	if stop_left > 0.0:
		var held: = minf(stop_left, delta)
		stop_left -= held
		_stop_owed = minf(_stop_owed + held, 0.3)
		delta -= held
		if delta <= 0.0:
			return
	elif _stop_owed > 0.0:
		var extra: = minf(_stop_owed, delta * 0.5)
		_stop_owed -= extra
		delta += extra
	if mi != null:
		_update_legs(delta)
		_update_cape(delta)
	if current == "" or mi == null or not anims.has(current):
		return
	var a: Dictionary = anims[current]
	var length: = _anim_length(a)
	if once and once_end > 0.0:
		length = minf(length, once_end)
	if once:
		time += delta * speed
		if time >= length:
			if hold:
				time = length
			else:
				once = false
				prev = current
				prev_time = length - 0.001
				prev_once = true
				prev_speed = speed
				var back: = _loop_anim.get_slice("#", 0)
				current = back if anims.has(back) else "ready"
				speed = _loop_speed
				time = _frame_time(current, int(_loop_anim.get_slice("#", 1))) if "#" in _loop_anim and current == back else 0.0
				fade = 0.0
				fade_seconds = FADE_SECONDS
				if not anims.has(current):
					return
				a = anims[current]
				length = _anim_length(a)
	elif current == _tail_anim and _tail_frame > 0:
		time += delta * speed
		if time >= length:
			var tail_at: = _tail_start(a)
			time = tail_at + fmod(time - length, maxf(length - tail_at, 0.001))
	elif current == _span_anim and _span.y > _span.x:
		var span_len: = _span.y - _span.x
		_span_phase = fposmod(_span_phase + delta * speed, span_len * 2.0)
		time = _span.x + (_span_phase if _span_phase < span_len else span_len * 2.0 - _span_phase)
	elif GatherTools.HOLD_FRAMES.has(current):
		var hold_at: = GatherTools.hold_times(current, a["delays"], TICK_SECONDS)
		_hold_age = _hold_age + delta if time >= hold_at.x else 0.0
		var next: = time + delta * speed
		if time < hold_at.y and next >= hold_at.y and _hold_age < GatherTools.RECAST_SECONDS:
			next -= hold_at.y - hold_at.x
		time = fposmod(next, length)
	else:
		time = fposmod(time + delta * speed, length)
	var wrap: = not once
	if fade < 1.0 and prev != "" and anims.has(prev):
		fade = minf(fade + delta / fade_seconds, 1.0)
		var prev_len: = _anim_length(anims[prev])
		if prev_once:
			prev_time = minf(prev_time + delta * prev_speed, prev_len - 0.001)
		else:
			prev_time = fposmod(prev_time + delta * speed, prev_len)
		_pose_a = _pose(current, time, fade, wrap)
		_pose_b = _pose(prev, prev_time, 1.0 - fade, not prev_once)
	else:
		_pose_a = _pose(current, time, 1.0, wrap)
		_pose_b = Vector4.ZERO
	_pose_instance(mi, _pose_a, _pose_b)
	pose_changed.emit()
