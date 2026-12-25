@tool
extends Node3D



















const FX: = preload("res://map_effects.gd")
const Xmas: = preload("res://xmas_fx.gd")

var dir: = "res://assets/original/arena"
var grid: = "skullslayer_arena.txt"
var show_range: = 150.0
var sky_shift: = Vector2.ZERO
var sky_quiet: = false
var light_scale: = Vector2(1.0, 1.0)
var map_scale: = 1.0
var portals: Array = []
var leaves: Array = []
var hides: Array = []
var moves: Array = []
var ground: = true






static var SKY_SHADER: = TEXTURE_SHADER.replace("render_mode cull_disabled;", "render_mode cull_disabled, fog_disabled;").replace("//SKY ", "")
static var _shaders: = {}


static func _texture_shader(sky: bool) -> Shader:
	var k: = "sky" if sky else "ground"
	if not _shaders.has(k):
		var sh: = Shader.new()
		sh.code = SKY_SHADER if sky else TEXTURE_SHADER
		_shaders[k] = sh
	return _shaders[k]


const TEXTURE_SHADER: = "\r\nshader_type spatial;\r\nrender_mode cull_disabled;     // (a hand-edited build has faces turned inside out: both sides drawn, no holes)\r\nuniform sampler2D top_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;\r\nuniform sampler2D side_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;\r\nuniform float metres = 2.0;\r\nuniform vec3 tint : source_color = vec3(1.0);\r\nuniform vec3 sky_haze_col : source_color = vec3(0.5, 0.64, 0.86);\r\nuniform float sky_haze = 0.35;\r\nuniform bool radial = false;              // (a `radial` line: the floor's stones are laid in rings round ring_centre)\r\nuniform vec2 ring_centre = vec2(0.0);     // world x, z\r\nvarying vec3 wpos;\r\nvarying vec3 wnrm;\r\n\r\nvoid vertex() {\r\n\twpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\r\n\twnrm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;\r\n}\r\n\r\nvoid fragment() {\r\n\tvec3 n = normalize(wnrm);\r\n\tvec3 b = pow(abs(n), vec3(8.0));\r\n\tb /= b.x + b.y + b.z;\r\n\tvec3 p = wpos / metres;\r\n\tvec3 sx = texture(side_tex, vec2(p.z, -p.y)).rgb;\r\n\tvec3 sz = texture(side_tex, vec2(p.x, -p.y)).rgb;\r\n\tvec3 ty = mix(texture(side_tex, p.xz).rgb, texture(top_tex, p.xz).rgb, step(0.0, n.y));\r\n\tif (radial && n.y > 0.5) {\r\n\t\t// rows of stones along each ring, columns across it: (distance round the ring, distance out from the middle). The angle\r\n\t\t// jumps by a full turn on one side; its slopes are taken from the same angle turned half round, so no seam shows there.\r\n\t\tvec2 d = wpos.xz - ring_centre;\r\n\t\tfloat r = length(d);\r\n\t\tvec2 uv = vec2(atan(d.y, d.x) * r, r) / metres;\r\n\t\tvec2 uv2 = vec2(atan(-d.y, -d.x) * r, r) / metres;\r\n\t\tvec2 gx = dFdx(uv);\r\n\t\tvec2 gy = dFdy(uv);\r\n\t\tvec2 gx2 = dFdx(uv2);\r\n\t\tvec2 gy2 = dFdy(uv2);\r\n\t\tif (abs(gx2.x) + abs(gy2.x) < abs(gx.x) + abs(gy.x)) { gx = gx2; gy = gy2; }\r\n\t\tty = textureGrad(top_tex, uv, gx, gy).rgb;\r\n\t}\r\n\tALBEDO = (sx * b.x + ty * b.y + sz * b.z) * tint;\r\n\tROUGHNESS = 0.92;\r\n\tSPECULAR = 0.3;\r\n\t//SKY ALBEDO *= 1.0 - sky_haze; EMISSION = sky_haze_col * sky_haze;   // (SKY_SHADER: hanging in the sky, the air between: lit less, the sky's colour over it)\r\n}\r\n"















































var centre: = Vector2(800, 672)
var loaded: = false
var fire_surfaces: = 0
var campfires: = 0
const CAMPFIRE_OVER: = 1.5
const CAMPFIRE_RADIUS: = 0.3
const CAMPFIRE_HEIGHT: = 0.55
var _player: Node
var level_id: = ""
var build: = true
var materials: = {}
var radials: = {}
var light_lines: Array = []
var textured_surfaces: = 0
var _particle_fires: Array = []
var _sky_off: Array = []


var base_material: = Callable()
static var _tex_cache: = {}
var _fires: Array = []
var _lit: = true
var _sprays: Array = []
var _wf_wait: = 0.0
var _wf_tries: = 0
var _unfogged: = false
var _air_wait: = 0.0
var _air_mats: Array = []
var _snow_on: = false
var _snow_swaps: Array = []
var _level = null
var _roofs: Array = []
var _roof_key: = []







func _set_fogless(on: bool) -> void :
	_unfogged = on
	_air_mats = _materials()
	for mat in _air_mats:
		if mat is BaseMaterial3D:
			(mat as BaseMaterial3D).disable_fog = on
		elif mat is ShaderMaterial and ((mat as ShaderMaterial).shader == _texture_shader( not on)):
			(mat as ShaderMaterial).shader = _texture_shader(on)
	_sky_air(on)


var _fog_warm: Array = []
var _fog_warm_frames: = 0





func warm_fogless() -> void :
	if not loaded or _unfogged or not _fog_warm.is_empty():
		return
	if _snow_on:
		_snow(false)
	var copies: = {}
	for mi in find_children("*", "MeshInstance3D", true, false):
		var m: = mi as MeshInstance3D
		if m.has_meta("impostor_internal"):
			continue
		if m.mesh == null:
			continue
		var fresh: = false
		var mats: Array = []
		for i in m.mesh.get_surface_count():
			var mat: Material = m.material_override
			if mat == null:
				mat = m.get_surface_override_material(i)
			if mat == null:
				mat = m.mesh.surface_get_material(i)
			if mat != null and not copies.has(mat):
				copies[mat] = _sky_copy(mat)
				fresh = true
			mats.append(copies.get(mat))
		if not fresh:
			continue
		var p: = MeshInstance3D.new()
		p.mesh = m.mesh
		for i in mats.size():
			if mats[i] != null:
				p.set_surface_override_material(i, mats[i])
		p.top_level = true
		add_child(p)
		_fog_warm.append(p)
	_fog_warm_frames = 6
	_fog_keep = copies.values()




var _fog_keep: Array = []


static func _sky_copy(mat: Material) -> Material:
	if mat is BaseMaterial3D:
		var b: = (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
		b.disable_fog = true
		b.emission_enabled = true
		return b
	if mat is ShaderMaterial and (mat as ShaderMaterial).shader == _texture_shader(false):
		var s: = (mat as ShaderMaterial).duplicate() as ShaderMaterial
		s.shader = _texture_shader(true)
		return s
	return mat


func _fog_warm_step() -> void :
	var cam: = get_viewport().get_camera_3d()
	if _fog_warm_frames <= 0 or cam == null:
		for p in _fog_warm:
			(p as Node).queue_free()
		_fog_warm.clear()
		return
	_fog_warm_frames -= 1
	var at: = cam.global_position - cam.global_transform.basis.z * 10.0
	for p in _fog_warm:
		(p as Node3D).global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.0002), at)




func _snow(on: bool) -> void :
	_snow_on = on
	for s in _snow_swaps:
		if is_instance_valid(s[0]):
			(s[0] as MeshInstance3D).set_surface_override_material(int(s[1]), s[2])
	_snow_swaps.clear()
	if not on:
		return
	var WFX: = preload("res://world_fx.gd")
	for n in find_children("*", "MeshInstance3D", true, false):
		var mi: = n as MeshInstance3D
		if mi.has_meta("impostor_internal"):
			continue
		if mi.mesh == null or mi.material_override != null:
			continue
		for i in mi.mesh.get_surface_count():
			var own: = mi.get_surface_override_material(i)
			var mat: Material = own if own != null else mi.mesh.surface_get_material(i)
			var sn: Material = WFX.snowy(mat)
			if sn != mat:
				_snow_swaps.append([mi, i, own])
				mi.set_surface_override_material(i, sn)




func _roof_step() -> void :
	if _roofs.is_empty():
		return
	var mode = get_parent().get("roof_mode") if get_parent() != null else 0
	var t: = Vector2i(floori(_player.pos.x), floori( - _player.pos.y))
	var key: = [t, mode, _player.level]
	if key == _roof_key:
		return
	_roof_key = key
	var inside: Dictionary = _player.covered_area(t.x, t.y) if mode == 0 and _player.level == 0 else {}
	for r in _roofs:
		if is_instance_valid(r[0]):
			(r[0] as Node3D).visible = mode == 2 or (mode == 0 and not inside.has(r[1]))


const SKY_AIR: = 0.35
const SKY_BLUE: = Color(0.3, 0.47, 0.76)


func _materials() -> Array:
	var out: = []
	for mi in find_children("*", "MeshInstance3D", true, false):
		var m: = mi as MeshInstance3D
		if m.has_meta("impostor_internal"):
			continue
		var mats: Array = [m.material_override]
		if m.mesh != null:
			for i in m.mesh.get_surface_count():
				var sm: = m.get_surface_override_material(i)
				mats.append(sm if sm != null else m.mesh.surface_get_material(i))
		for mat in mats:
			if mat != null and not out.has(mat):
				out.append(mat)
	return out




func _sky_air(on: bool) -> void :
	var env: Environment = get_world_3d().environment if is_inside_tree() and get_world_3d() != null else null
	var fog: Color = env.fog_light_color if env != null else Color(0.7, 0.83, 0.95)
	var k: = clampf(fog.get_luminance() / 0.8, 0.0, 1.1)
	var col: Color = fog.lerp(Color(SKY_BLUE.r * k, SKY_BLUE.g * k, SKY_BLUE.b * k), 0.7)
	for mat in _air_mats:
		if mat is BaseMaterial3D:
			var b: = mat as BaseMaterial3D
			if not b.has_meta("sky_was"):
				b.set_meta("sky_was", [b.albedo_color, b.emission_enabled, b.emission])
			var was: Array = b.get_meta("sky_was")
			if bool(was[1]):
				continue
			var a: Color = was[0]
			b.albedo_color = Color(a.r * (1.0 - SKY_AIR), a.g * (1.0 - SKY_AIR), a.b * (1.0 - SKY_AIR), a.a) if on else a
			b.emission_enabled = on
			b.emission = col * SKY_AIR if on else was[2]
		elif mat is ShaderMaterial and (mat as ShaderMaterial).shader == _texture_shader(true):
			(mat as ShaderMaterial).set_shader_parameter("sky_haze_col", col)
			(mat as ShaderMaterial).set_shader_parameter("sky_haze", SKY_AIR)
var _t: = 0.0



func contains(east: float, north: float, margin: = 30.0) -> bool:
	return loaded and absf(east - centre.x) < margin and absf(north - centre.y) < margin





static func dress(scene: Node3D, lines: Array, holder: Node3D, level = null) -> Node3D:
	var cm = load("res://custom_map.gd").new()
	cm.name = "PlaceLook"
	if level != null:
		cm.base_material = base_materials(level)
	holder.add_child(cm)
	for l in lines:
		var p: = str(l).split(" ", false)
		if p.size() >= 2 and p[0] in ["portal", "leaves", "light", "lights", "material", "radial", "move"]:
			cm._effect_line(p)
	cm._move_parts(scene)
	cm._effects(scene, scene.position, cm.light_lines)
	return cm


var _pending_model: = ""


func setup(player: Node, defer_distant: = false) -> void :
	_player = player
	var f: = FileAccess.open(dir + "/" + grid, FileAccess.READ)
	if f == null:
		print("no ", grid, " (", dir, " missing: run its baker in tools/extract)")
		return
	var square: = Vector2i(12, 10)
	var span: = Vector2i(1, 1)
	var model: = ""
	var level_file: = ""
	var rows: Array = []
	var hrows: Array = []
	var mode: = ""
	while not f.eof_reached():
		var line: = f.get_line().strip_edges()
		if line == "":
			continue
		if mode == "flags":
			rows.append(line)
			if rows.size() == span.y * 64:
				mode = ""
			continue
		if line.begins_with("#"):
			continue
		if mode == "heights":
			hrows.append(line.split(" ", false))
			if hrows.size() == span.y * 64 + 1:
				mode = ""
			continue
		var p: = line.split(" ", false)
		match p[0]:
			"square", "squares":
				square = Vector2i(int(p[1]), int(p[2]))
				if p.size() > 4:
					span = Vector2i(int(p[3]), int(p[4]))
			"centre":
				centre = Vector2(float(p[1]), float(p[2]))
			"level_file":
				level_file = p[1]
			"model":
				model = p[1]
			"show":
				show_range = float(p[1])
			"ground":
				ground = p[1] != "none"
			"scale":
				map_scale = float(p[1])
			"low":
				player.add_low_top(int(p[1]), int(p[2]), float(p[3]))
			"portal", "hide", "leaves", "lights", "radial", "material", "light", "move":
				_effect_line(p)
			"flags", "heights":
				mode = p[0]
	var w: = span.x * 64
	var h: = span.y * 64
	if rows.size() < h or hrows.size() < h + 1:
		push_error(grid + ": short walk grid")
		return
	if level_file != "":
		var lr: Array = load("res://world/wb_level.gd").load_file(level_file)
		_level = lr[0]
		if _level == null:
			push_error("World Builder level %s: %s" % [level_file, lr[1]])
	var roofed: = _roofed_tiles()
	var seasonal: Dictionary = Xmas.tiles()
	for sx in span.x:
		for sy in span.y:
			var flags: Array = []
			flags.resize(64 * 64)
			for lx in 64:
				for ly in 64:
					flags[lx * 64 + ly] = 0 if String(rows[sy * 64 + ly]).substr(sx * 64 + lx, 1) == "." else 16
					var world: = Vector2i((square.x + sx) * 64 + lx, (square.y + sy) * 64 + ly)
					if seasonal.has(world):
						flags[lx * 64 + ly] = 16
						if float(seasonal[world]) >= 0.0:
							player.add_low_top(world.x, world.y, float(seasonal[world]))
			var heights: Array = []
			heights.resize(65 * 65)
			for lx in 65:
				for ly in 65:
					heights[lx * 65 + ly] = float(hrows[sy * 64 + ly][sx * 64 + lx])
			var roof: Array = []
			roof.resize(64 * 64)
			roof.fill(0)
			for lx in 64:
				for ly in 64:
					if roofed.has(Vector2i(sx * 64 + lx, sy * 64 + ly)):
						roof[lx * 64 + ly] = 1
			player._add_region({"rx": square.x + sx, "ry": square.y + sy, "level": 0, "flags": flags, "heights": heights, "roof": roof})
	loaded = true
	if not build:
		return

	if defer_distant and _level == null and model != "" and not contains(player.pos.x, - player.pos.y, show_range):
		_pending_model = model
		visible = false
		return
	if model != "":
		if _level != null:
			base_material = base_materials(_level)
		_build(model, light_lines)
	if _level != null:
		_build_level(_level)



func _roofed_tiles() -> Dictionary:
	var out: = {}
	if _level == null:
		return out
	var reg = load("res://world/wb_registry.gd").shared()
	for p in _level.placements:
		if str(reg.get_asset(str(p.get("asset", ""))).get("category", "")) == "roofs":
			out[Vector2i(int(p["tile"][0]), int(p["tile"][1]))] = true
	return out



static func base_materials(level) -> Callable:
	var mats = load("res://world/wb_materials.gd").shared()
	return func(slot: String) -> Material: return mats.material(mats.resolve_id(level, null, "", {}, slot))




func _build_level(lv) -> void :
	var b = load("res://world/wb_builder.gd").new()
	var reg = load("res://world/wb_registry.gd").shared()
	var mats = load("res://world/wb_materials.gd").shared()
	b.registry = reg
	b.material_resolver = mats.resolver(lv, reg)
	b.ground_resolver = func(role: String) -> Material: return mats.ground_material(lv, role)
	var root: Node3D = b.make_root(lv)
	b.build_terrain(lv, root)
	var holder: Node3D = b.build_placements(lv, root)
	preload("res://magic_tree_fx.gd").dress(root)
	add_child(root)
	if Xmas.on():
		for p in lv.placements:
			var wrap_path: = str(Xmas.WRAPS.get(str(p.get("asset", "")), ""))
			var tree_node: = holder.get_node_or_null(NodePath(str(p.get("uid", "")))) if wrap_path != "" else null
			if tree_node != null and tree_node.get_child_count() > 0 and not tree_node.has_meta("missing"):
				var wrap: Node3D = Xmas.A.glb_scene(wrap_path)
				if wrap != null:
					tree_node.get_child(0).add_child(wrap)
	Xmas.dress(root)
	level_id = str(lv.id)
	var o: Vector2i = lv.origin_square * 64
	var live: = {}
	for p in lv.placements:
		var category: = str(reg.get_asset(str(p.get("asset", ""))).get("category", ""))
		if category in ["roofs", "christmas", "trees", "vegetation"] or str(p.get("asset", "")).begins_with("xmas_") or Xmas.WRAPS.has(str(p.get("asset", ""))):
			var keep: = holder.get_node_or_null(NodePath(str(p.get("uid", ""))))
			if keep != null:
				live[keep] = true
	if OS.has_feature("web"):
		_merge_static(holder, live)
	for p in lv.placements:
		var category: = str(reg.get_asset(str(p.get("asset", ""))).get("category", ""))
		if category == "roofs":
			var n: = holder.get_node_or_null(NodePath(str(p.get("uid", ""))))
			if n != null:
				_roofs.append([n, o + Vector2i(int(p["tile"][0]), int(p["tile"][1]))])
		elif (category == "christmas" or str(p.get("asset", "")).begins_with("xmas_")) and not Xmas.on():
			var deco: = holder.get_node_or_null(NodePath(str(p.get("uid", "")))) as Node3D
			if deco != null:
				deco.visible = false
	preload("res://scene_visibility.gd").imported(root, _texture_shader(false))


func _build(model: String, lights: Array) -> void :
	var at: = Vector3(centre.x, 0.0, - centre.y)
	var doc: = GLTFDocument.new()
	var state: = GLTFState.new()
	var model_path: = model if model.begins_with("res://") else dir + "/" + model
	if doc.append_from_file(preload("res://asset_path.gd").of(model_path), state) != OK:
		push_error("failed to load " + model)
		return
	var scene: = doc.generate_scene(state) as Node3D
	if scene == null:
		return
	for n in scene.find_children("*", "", true, false):
		if String(n.name).contains("colonly"):
			n.get_parent().remove_child(n)
			n.queue_free()
	for nm in hides:
		var part: = scene.get_node_or_null(NodePath(str(nm)))
		if part != null:
			scene.remove_child(part)
			part.queue_free()
	_move_parts(scene)
	scene.position = at
	scene.scale = Vector3.ONE * map_scale
	add_child(scene)
	_effects(scene, at, lights)
	_grass(scene)
	preload("res://scene_visibility.gd").imported(scene, _texture_shader(false))
	preload("res://scenery_impostors.gd").attach(scene)
	if OS.has_feature("web"):
		_merge_static(scene)
	if ground:
		var around: = MeshInstance3D.new()
		var am: = PlaneMesh.new()
		am.size = Vector2(400, 400)
		around.mesh = am
		var dark: = StandardMaterial3D.new()
		dark.albedo_color = Color(0.03, 0.032, 0.04)
		dark.roughness = 1.0
		around.material_override = dark
		around.position = at + Vector3(0, -15.5, 0)
		add_child(around)





const MERGE_CELL: = 32.0
const MERGE_FORMAT: = Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT | Mesh.ARRAY_FORMAT_COLOR | Mesh.ARRAY_FORMAT_TEX_UV | Mesh.ARRAY_FORMAT_TEX_UV2


func _merge_static(scene: Node3D, skip: = {}) -> void :
	var groups: = {}
	var parts: Array = []
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		var mi: = n as MeshInstance3D
		var nm: = String(mi.name)
		if mi.mesh == null or mi.material_override != null or mi.get_child_count() > 0 or mi.skin != null\
		or nm.contains("Water") or nm.contains("Portal") or nm.contains("Fire") or nm.contains("Energy") or radials.has(nm)\
		or nm.begins_with("Distant"):
			continue
		var shown: = true
		var up: Node = mi
		while up != null and up != self:
			if (up is Node3D and not (up as Node3D).visible) or skip.has(up):
				shown = false
			up = up.get_parent()
		if not shown:
			continue
		var mats: Array = []
		for s in mi.mesh.get_surface_count():
			var mat: = mi.get_surface_override_material(s)
			if mat == null:
				mat = mi.mesh.surface_get_material(s)
			var moving: bool = mat is ShaderMaterial and (mat as ShaderMaterial).shader != null and (mat as ShaderMaterial).shader.code.contains("TIME")
			if mat == null or moving or mi.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				mats.clear()
				break
			mats.append(mat)
		if mats.is_empty():
			continue
		var xf: = Transform3D()
		var p: Node = mi
		while p != null and p != self:
			xf = (p as Node3D).transform * xf if p is Node3D else xf
			p = p.get_parent()
		var c: = xf * mi.mesh.get_aabb().get_center()
		var cell: = Vector2i(floori(c.x / MERGE_CELL), floori(c.z / MERGE_CELL))
		for s in mats.size():
			var key: = "%d_%d_%d_%d" % [(mats[s] as Material).get_instance_id(), mi.mesh.surface_get_format(s) & MERGE_FORMAT, cell.x, cell.y]
			if not groups.has(key):
				var st: = SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				groups[key] = [mats[s], st]
			(groups[key][1] as SurfaceTool).append_from(mi.mesh, s, xf)
		parts.append(mi)
	var outs: Array = []
	for key in groups:
		var mesh: ArrayMesh = (groups[key][1] as SurfaceTool).commit()
		if mesh == null or mesh.get_surface_count() == 0:
			push_error("[draws] %s: a merge failed (%s), the parts stay as they are" % [String(scene.name), key])
			return
		mesh.surface_set_material(0, groups[key][0])
		var out: = MeshInstance3D.new()
		out.name = "merged_" + str(key)
		out.mesh = mesh
		outs.append(out)
	for out in outs:
		add_child(out)
	for mi in parts:
		(mi as MeshInstance3D).visible = false
	print("[draws] %s: %d parts merged into %d meshes" % [String(scene.name), parts.size(), groups.size()])




func _effect_line(p: PackedStringArray) -> void :
	match p[0]:
		"portal":
			portals.append([p[1], Vector3(float(p[2]), float(p[3]), float(p[4])), float(p[5]), float(p[6]), Color(float(p[7]), float(p[8]), float(p[9]))])
		"hide":
			hides.append(p[1])
		"move":
			moves.append([p[1], Vector3(float(p[2]), float(p[3]), float(p[4]))])
		"leaves":
			leaves.append([Vector3(float(p[1]), float(p[2]), float(p[3])), float(p[4]), float(p[5]), float(p[6]), int(p[7]), 
				Vector2(float(p[8]), float(p[9])) if p.size() >= 10 else Vector2.ZERO])
		"lights":
			light_scale = Vector2(float(p[1]), float(p[2]))
		"radial":
			radials[p[1]] = Vector2(float(p[2]), float(p[3])) if p.size() > 3 else Vector2.INF
		"material":
			materials[p[1]] = [int(p[2]), int(p[3]), float(p[4]), Color(float(p[5]), float(p[6]), float(p[7]))]
		"light":
			var l: = [float(p[1]), float(p[2]), float(p[3]), float(p[4]), float(p[5])]
			if p.size() >= 9:
				l.append(Color(float(p[6]), float(p[7]), float(p[8])))
			light_lines.append(l)



func _move_parts(scene: Node3D) -> void :
	for m in moves:
		var part: = scene.get_node_or_null(NodePath(str(m[0]))) as Node3D
		if part != null:
			part.position += m[1]






func _effects(scene: Node3D, at: Vector3, lights: Array) -> void :
	lights = _christmas(scene, at, lights)
	for pt in portals:
		var disc: = scene.find_child(String(pt[0]), true, false)
		if disc != null:
			(disc as Node3D).visible = false
		var c: Vector3 = pt[1]
		var portal: Node3D = FX.portal(at + Vector3(c.x, c.z, - c.y), float(pt[2]), float(pt[3]), pt[4])
		add_child(portal)
		_sky_off.append(portal)
	for lv in leaves:
		var t: Vector3 = lv[0]
		var wv: Vector2 = lv[5]
		var fall: Node3D = FX.falling_leaves(at + Vector3(t.x, t.z, - t.y), Vector2(float(lv[1]), float(lv[2])), float(lv[3]), int(lv[4]), Vector3(wv.x, 0.0, - wv.y))
		add_child(fall)
		_sky_off.append(fall)
	_animate_fires(scene)
	_vertex_colours(scene)
	_banners(scene)
	_texture(scene)
	_light(at, lights)






func _christmas(scene: Node3D, at: Vector3, lights: Array) -> Array:
	if not Xmas.on():
		return lights
	if scene.find_child("Ancient_Tree_Trunk*", true, false) != null:
		for strings in [Xmas.hang(), Xmas.deck()]:
			if strings != null:
				(strings as Node3D).transform = scene.transform
				add_child(strings)
	var fire: = scene.find_child("Bonfire", true, false) as Node3D
	if fire == null or fire.get_parent() != scene:
		return lights
	var tree: Node3D = Xmas.tree()
	if tree == null:
		return lights
	var spot: Vector3 = scene.transform * fire.position
	scene.remove_child(fire)
	fire.free()
	tree.position = spot - Vector3(0.0, Xmas.SINK, 0.0)
	add_child(tree)
	for l in Xmas.tree_lights(self, spot):
		_fires.append([l, (l as OmniLight3D).light_energy, -1.0])
	var kept: = []
	for e in lights:
		if Vector2(float(e[0]) - (spot.x - at.x), - float(e[1]) - (spot.z - at.z)).length() > 1.5:
			kept.append(e)
	return kept




func _vertex_colours(scene: Node) -> void :
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		var mi: = n as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m: = mi.mesh.surface_get_material(s) as BaseMaterial3D
			if m != null and not m.vertex_color_use_as_albedo and (mi.mesh.surface_get_format(s) & Mesh.ARRAY_FORMAT_COLOR) != 0:
				m.vertex_color_use_as_albedo = true






const BANNER_TEX: = "res://assets/original/hub/banner_logo.png"
const Bundle: = preload("res://asset_bundle.gd")


func _banners(scene: Node) -> void :
	var img: = Bundle.image(BANNER_TEX)
	if img == null:
		return
	img.generate_mipmaps()
	var mat: = StandardMaterial3D.new()
	mat.resource_name = "M_Banner"
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.9
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		var mi: = n as MeshInstance3D
		if mi.mesh == null or not (mi.mesh is ArrayMesh):
			continue
		var cloth: = -1
		for s in mi.mesh.get_surface_count():
			var sm: = mi.mesh.surface_get_material(s)
			if sm != null and String(sm.resource_name) == "M_Banner":
				cloth = s
		if cloth < 0:
			continue
		var old: = mi.mesh as ArrayMesh
		var mesh: = ArrayMesh.new()
		for s in old.get_surface_count():
			var was: = old.surface_get_material(s)
			if was != null and String(was.resource_name) == "M_Bone":
				continue
			var arrays: = old.surface_get_arrays(s)
			if s == cloth:
				var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var box: = AABB(v[0], Vector3.ZERO)
				for p in v:
					box = box.expand(p)
				var across: = 0 if box.size.x >= box.size.z else 2
				var uv: = PackedVector2Array()
				for p in v:
					uv.append(Vector2((p[across] - box.position[across]) / maxf(box.size[across], 0.0001), (box.end.y - p.y) / maxf(box.size.y, 0.0001)))
				arrays[Mesh.ARRAY_TEX_UV] = uv
			mesh.add_surface_from_arrays(old.surface_get_primitive_type(s), arrays)
			mesh.surface_set_material(mesh.get_surface_count() - 1, mat if s == cloth else was)
		mi.mesh = mesh




func _grass(scene: Node3D) -> void :
	var tris: = PackedVector3Array()
	var cover: = PackedVector3Array()
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		var mi: = n as MeshInstance3D
		if mi.mesh == null or String(mi.name).begins_with("Distant"):
			continue
		var xf: = Transform3D()
		var p: Node = mi
		while p != null and p != self:
			xf = (p as Node3D).transform * xf if p is Node3D else xf
			p = p.get_parent()
		var nm: = String(mi.name)
		var solid: = not (nm.begins_with("Leaf") or nm.contains("Waterfall") or nm.contains("Crown") or nm.contains("Energy"))
		for s in mi.mesh.get_surface_count():
			var m: = mi.mesh.surface_get_material(s)
			var grass: = m != null and String(m.resource_name).begins_with("M_Grass")
			if not grass and not solid:
				continue
			var arrays: = mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var idx = arrays[Mesh.ARRAY_INDEX]


			var points: = xf * verts
			var indices: = idx as PackedInt32Array if idx != null else PackedInt32Array()
			if not indices.is_empty():
				var faces: = PackedVector3Array()
				faces.resize(indices.size())
				for k in indices.size():
					faces[k] = points[indices[k]]
				points = faces
			if grass:
				tris.append_array(points)
			else:
				cover.append_array(points)
	if tris.is_empty():
		return
	var colour: = Color(0.36, 0.52, 0.2)
	if materials.has("M_Grass"):
		var e: Array = materials["M_Grass"]
		var path: = preload("res://asset_path.gd").of("res://assets/tex/%d.png" % int(e[0]))
		if FileAccess.file_exists(path):
			var img: = Image.load_from_file(path)
			img.convert(Image.FORMAT_RGBA8)
			img.resize(1, 1, Image.INTERPOLATE_BILINEAR)
			var t: Color = e[3]
			var c: = img.get_pixel(0, 0)
			colour = Color(c.r * t.r, c.g * t.g, c.b * t.b)
	load("res://world_fx.gd").add_model_grass(tris, colour, cover)





const MINOR_FIRE: = 220.0

func _light(at: Vector3, lights: Array) -> void :
	for i in lights.size():
		var e: Array = lights[i]
		var l: = OmniLight3D.new()
		l.light_color = e[5] if e.size() > 5 else Color(1.0, 0.6, 0.26)
		var energy: = clampf(float(e[3]) / 120.0, 0.25, 2.2) * light_scale.x
		l.light_energy = energy
		l.omni_range = float(e[4]) * 1.6 * light_scale.y
		l.omni_attenuation = 1.2
		l.shadow_enabled = false
		l.position = at + Vector3(float(e[0]), float(e[2]), - float(e[1]))
		if float(e[3]) < MINOR_FIRE:
			l.set_meta("web_minor", true)
		add_child(l)
		_fires.append([l, energy, i * 1.7 if e.size() <= 5 else -1.0])




func _texture(scene: Node) -> void :
	if materials.is_empty() and not base_material.is_valid():
		return
	var sh: = _texture_shader(false)
	var made: = {}
	var texs: = _tex_cache
	for name in materials:
		var e: Array = materials[name]
		var top: = _cache_texture(int(e[0]), texs)
		var side: = _cache_texture(int(e[1]), texs)
		if top == null or side == null:
			continue
		var m: = ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("top_tex", top)
		m.set_shader_parameter("side_tex", side)
		m.set_shader_parameter("metres", float(e[2]))
		m.set_shader_parameter("tint", e[3])
		made[name] = m
	var n_tex: = 0
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		var mi: = n as MeshInstance3D
		if mi.mesh == null:
			continue
		var ring = null
		if radials.has(String(mi.name)):
			var c: Vector2 = radials[String(mi.name)]
			var w: Vector3 = mi.global_position if c == Vector2.INF else (scene as Node3D).to_global(Vector3(c.x, 0.0, - c.y))
			ring = Vector2(w.x, w.z)
		for s in mi.mesh.get_surface_count():
			var sm: = mi.mesh.surface_get_material(s)
			var own: Material = base_material.call(String(sm.resource_name)) if sm != null and base_material.is_valid() else null
			if own != null:
				mi.set_surface_override_material(s, own)
				n_tex += 1
				continue
			if sm != null and made.has(String(sm.resource_name)) and mi.get_surface_override_material(s) == null:
				var mat: ShaderMaterial = made[String(sm.resource_name)]
				if ring != null:
					mat = mat.duplicate()
					mat.set_shader_parameter("radial", true)
					mat.set_shader_parameter("ring_centre", ring)
				mi.set_surface_override_material(s, mat)
				n_tex += 1
	textured_surfaces = n_tex




func _cache_texture(tid: int, cache: Dictionary) -> ImageTexture:
	if cache.has(tid):
		return cache[tid]
	var path: = preload("res://asset_path.gd").of("res://assets/tex/%d.png" % tid)
	if not FileAccess.file_exists(path):
		push_warning("cache texture %d missing (tools/extract/texexport.py)" % tid)
		return null
	var img: = Image.load_from_file(path)
	img.convert(Image.FORMAT_RGBA8)
	var sum: = Color(0, 0, 0)
	var k: = 0
	for y in img.get_height():
		for x in img.get_width():
			var c: = img.get_pixel(x, y)
			if c.a >= 0.5:
				sum += Color(c.r, c.g, c.b)
				k += 1
	var avg: = Color(sum.r / maxf(k, 1), sum.g / maxf(k, 1), sum.b / maxf(k, 1), 1.0)
	for y in img.get_height():
		for x in img.get_width():
			var c: = img.get_pixel(x, y)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0) if c.a >= 0.5 else avg)
	img.generate_mipmaps()
	var t: = ImageTexture.create_from_image(img)
	cache[tid] = t
	return t



func _animate_fires(scene: Node) -> void :
	var boxes: = {}
	var hide_mat: = ShaderMaterial.new()
	var shader: = Shader.new()
	shader.code = "shader_type spatial; render_mode unshaded; void fragment() { discard; }"
	hide_mat.shader = shader
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		var mi: = n as MeshInstance3D
		var mesh: = mi.mesh
		if mesh == null:
			continue
		if not boxes.has(mesh):
			boxes[mesh] = []
			for surface in mesh.get_surface_count():
				var material: = mesh.surface_get_material(surface)
				if material == null or not String(material.resource_name).begins_with("M_Fire"):
					continue
				var verts: PackedVector3Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
				if verts.is_empty():
					continue
				var box: = AABB(verts[0], Vector3.ZERO)
				for v in verts:
					box = box.expand(v)
				boxes[mesh].append([surface, box])
		for entry in boxes[mesh]:
			mi.set_surface_override_material(int(entry[0]), hide_mat)
			var box: AABB = entry[1]
			var xf: = mi.global_transform
			var k: = xf.basis.get_scale().abs()
			var at: Vector3 = xf * Vector3(box.get_center().x, box.position.y, box.get_center().z)
			var r: = maxf(0.04, maxf(box.size.x * k.x, box.size.z * k.z) * CAMPFIRE_RADIUS)
			var h: = maxf(0.12, box.size.y * k.y * CAMPFIRE_HEIGHT)
			var big: = box.size.y * k.y > CAMPFIRE_OVER
			var effect: Node3D
			if big:
				effect = FX.great_fire(to_local(at), maxf(box.size.x * k.x, box.size.z * k.z) * 0.5, box.size.y * k.y)
			else:
				effect = FX.campfire(to_local(at), r, h, true)
			add_child(effect)
			_particle_fires.append(effect)
			fire_surfaces += 1
			if big:
				campfires += 1




var _ponds: = {}
static var _pond_tex: ImageTexture

func _ponds_step() -> void :
	for n in find_children("*Water*", "MeshInstance3D", true, false):
		var mi: = n as MeshInstance3D
		if _ponds.has(mi) or String(mi.name).contains("Waterfall") or mi.mesh == null:
			continue
		_ponds[mi] = true
		if _pond_tex == null:
			var img: = Image.create(4, 4, false, Image.FORMAT_RGB8)
			img.fill(Color(0.22, 0.42, 0.62))
			_pond_tex = ImageTexture.create_from_image(img)
		var wm: ShaderMaterial = preload("res://world_fx.gd").water_material(_pond_tex, Vector2.ZERO)
		wm.render_priority = -8
		mi.material_override = wm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF




func _waterfalls_step(delta: float, near: bool) -> void :
	_wf_wait -= delta
	if _wf_wait > 0.0 or not near:
		return
	_wf_wait = 0.5
	_ponds_step()
	if _sprays.is_empty():
		if _wf_tries >= 60:
			return
		_wf_tries += 1
		_sprays = preload("res://waterfalls.gd").dress(self)
		if _sprays.is_empty():
			_wf_wait = 2.0
			return
	var cam: = get_viewport().get_camera_3d()
	if cam != null:
		preload("res://waterfalls.gd").update(_sprays, cam.global_position, sky_quiet)






const WEB_SHADOW_MIN: = 1.5
var web_small_unshadowed: = 0


func _enter_tree() -> void :
	if OS.has_feature("web") and not get_tree().node_added.is_connected(_web_added):
		get_tree().node_added.connect(_web_added)


func _exit_tree() -> void :
	if get_tree().node_added.is_connected(_web_added):
		get_tree().node_added.disconnect(_web_added)


func _web_added(n: Node) -> void :
	if n is GeometryInstance3D and is_ancestor_of(n):
		_web_small_shadow.call_deferred(n)


func _web_small_shadow(gi) -> void :
	if not is_instance_valid(gi) or not gi.is_inside_tree() or gi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		return
	var box: AABB = gi.global_transform * gi.get_aabb()
	if box.size.length() > 0.0 and maxf(box.size.x, maxf(box.size.y, box.size.z)) < WEB_SHADOW_MIN:
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		web_small_unshadowed += 1


func _process(delta: float) -> void :
	if not loaded or _player == null:
		return
	if not _fog_warm.is_empty():
		_fog_warm_step()
	var near: bool = contains(_player.pos.x - sky_shift.x, - _player.pos.y - sky_shift.y, show_range)
	if not _pending_model.is_empty():
		if not near:
			return
		var model: = _pending_model
		_pending_model = ""
		visible = true
		_build(model, light_lines)
	var lit: = near and not sky_quiet
	var gfx = preload("res://world_fx.gd").gfx
	var snow: bool = near and not sky_quiet and gfx != null and gfx.snow_now() > 0.0
	if _snow_on and not snow:
		_snow(false)
	if sky_quiet != _unfogged:
		_set_fogless(sky_quiet)
	elif sky_quiet:
		_air_wait -= delta
		if _air_wait <= 0.0:
			_air_wait = 2.0
			_sky_air(true)
	if visible != near or _lit != lit:
		visible = near
		_lit = lit
		for effect in _particle_fires:
			for part in effect.get_children():
				if part is CPUParticles3D:
					(part as CPUParticles3D).emitting = lit
				else:
					(part as Node3D).visible = lit
		for f in _fires:
			(f[0] as OmniLight3D).visible = lit
		for fx in _sky_off:
			if is_instance_valid(fx):
				(fx as Node3D).visible = lit
	if snow and not _snow_on:
		_snow(true)
	_waterfalls_step(delta, near)
	if not lit:
		return
	_roof_step()
	_t += delta
	for f in _fires:
		var l: OmniLight3D = f[0]
		var ph: float = f[2]
		if ph < 0.0 or l.light_cull_mask == 0:
			continue
		var k: = 1.0 + 0.14 * (sin(_t * 12.0 + ph) * 0.5 + sin(_t * 7.3 + ph * 2.1) * 0.35 + sin(_t * 27.0 + ph * 0.6) * 0.15)
		l.light_energy = float(f[1]) * k
