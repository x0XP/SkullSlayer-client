extends Node3D


const Character: = preload("res://character.gd")
const WorldFx: = preload("res://world_fx.gd")
var placements: = {}
var links: = {}
var slopes: = {}
var _batches: = {}
static var _contour_shaders: = {}
var _shown: = {}
var level: = 0
static var _roof_shaders: = {}
static var _depth_shaders: = {}
static var _rapids_shader: Shader

static func _scenery_material(source: ShaderMaterial, rapids: = false) -> ShaderMaterial:
	if rapids:


		if _rapids_shader == null:
			_rapids_shader = Shader.new()
			var code: = source.shader.code.replace(", fog_disabled", "")
			code = code.insert(code.rfind("}"), "\n\tALBEDO = mix(ALBEDO, vec3(0.94, 0.98, 1.0), 0.65);\n\tALPHA = min(ALPHA * 1.65, 0.92);\n")
			_rapids_shader.code = code
		var foam: = WorldFx.copy_material(source)
		foam.shader = _rapids_shader
		foam.render_priority = 1
		return foam



	var depth: Shader = _depth_shaders.get(source.shader)
	if depth == null and _depth_shaders.values().has(source.shader):
		depth = source.shader
	if depth == null:
		depth = Shader.new()
		depth.code = source.shader.code.replace("depth_draw_never", "depth_prepass_alpha").replace(", fog_disabled", "")


		depth.code = depth.code.replace(", unshaded", "").replace(", shadows_disabled", "")
		if not depth.code.contains("normalize(cross(dFdx(VERTEX), dFdy(VERTEX)))"):
			depth.code = depth.code.replace("void fragment() {", """void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(n, VIEW) < 0.0) { n = -n; }
	NORMAL = n;
	ROUGHNESS = 1.0;""")
		_depth_shaders[source.shader] = depth
	var material: = WorldFx.copy_material(source)
	material.shader = depth
	material.render_priority = -1
	return material




static func _contoured(m: ShaderMaterial) -> ShaderMaterial:
	var code: String = m.shader.code if m.shader != null else ""
	var at: = "\tvec4 vp = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);"
	if not code.contains(at):
		return m
	var cut: Shader = _contour_shaders.get(m.shader)
	if cut == null:
		cut = Shader.new()
		cut.code = code.replace(at, """	if (INSTANCE_CUSTOM.w > 0.5) {
		vec3 cw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - MODEL_MATRIX[3].xyz;
		VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(0.0, INSTANCE_CUSTOM.x * cw.x + INSTANCE_CUSTOM.y * cw.z, 0.0);
	}
""" + at)
		_contour_shaders[m.shader] = cut
	m.shader = cut
	return m




static func _roof_cut(m: ShaderMaterial, floor_level: int) -> ShaderMaterial:
	var code: String = m.shader.code if m.shader != null else ""
	if not code.contains("void fragment() {"):
		return m
	var cut: Shader = _roof_shaders.get(m.shader)
	if cut == null:
		cut = Shader.new()
		cut.code = WorldFx.roof_cut_code(code)
		_roof_shaders[m.shader] = cut
	m.shader = cut
	m.set_shader_parameter("roof_cut_mask", WorldFx._roof_texture())
	m.set_shader_parameter("roof_floor", float(floor_level))
	return m



static var draw_range: = 0.0




static var _surfaces: = {}

static func _copy_mesh(src: ArrayMesh) -> ArrayMesh:
	var surfaces: Array = _surfaces.get(src, [])
	var kept: Array = src.get_meta("surface_arrays", [])
	if surfaces.is_empty() and kept.size() == src.get_surface_count():
		surfaces = kept
		_surfaces[src] = surfaces
	if not _surfaces.has(src):
		for s in src.get_surface_count():

			var flags: = src.surface_get_format(s) & ~ ((1 << Mesh.ARRAY_MAX) - 1)
			surfaces.append([src.surface_get_primitive_type(s), src.surface_get_arrays(s), flags])
		_surfaces[src] = surfaces
	var out: = ArrayMesh.new()
	for e in surfaces:
		out.add_surface_from_arrays(e[0], e[1], [], {}, e[2])
	out.custom_aabb = src.custom_aabb
	return out
var flames: = {}
var square: = false


const FLAME_PRIORITY: = 1
const BUILD_BUDGET_USEC: = 2500
var _todo: Array = []


func _ready() -> void :



	_todo = placements.keys()
	set_process( not _todo.is_empty())


func _build_one(gfx) -> void :
	var controller: = Character.new()
	add_child(controller)
	Character.keep_arrays = true
	var loaded: = controller.load_from(preload("res://asset_path.gd").of("res://assets/gfx/%d.json" % int(gfx)))
	Character.keep_arrays = false
	if not loaded:
		push_error("Missing animated sea scenery %s" % gfx)
		controller.queue_free()
		return

	controller.stepped = int(gfx) >= 400000
	controller.play("loop")
	var offset: = float((int(gfx) * 17 + int(global_position.x) * 11 + int(global_position.z) * 7) % 997) / 997.0
	controller.time = fposmod(float(Time.get_ticks_msec()) / 1000.0 + offset, controller.anim_length("loop"))
	controller._process(0.0)
	controller.set_process(false)
	_controllers.append(controller)
	controller.mi.visible = false

	for source in controller._pose_mats.keys():
		var scenery: = _scenery_material(controller._pose_mats[source], int(gfx) in range(360352, 360356))
		controller._pose_mats[source] = _roof_cut(scenery, level) if level > 0 else scenery
		if flames.has(gfx):


			(controller._pose_mats[source] as Material).render_priority = FLAME_PRIORITY
	for surface in controller.mi.mesh.get_surface_count():
		var source: = controller.mi.mesh.surface_get_material(surface)
		controller.mi.set_surface_override_material(surface, controller._pose_mats[source])

	var mesh: = _copy_mesh(controller.mi.mesh as ArrayMesh)
	for surface in mesh.get_surface_count():

		mesh.surface_set_material(surface, controller.mi.get_active_material(surface))
	var batch: = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = slopes.has(gfx)
	batch.mesh = mesh
	batch.instance_count = placements[gfx].size()
	for i in batch.instance_count:
		batch.set_instance_transform(i, placements[gfx][i])
	if slopes.has(gfx):
		for i in slopes[gfx]:
			var sl: Vector2 = slopes[gfx][i]
			batch.set_instance_custom_data(int(i), Color(sl.x, sl.y, 0.0, 1.0))
		for surface in mesh.get_surface_count():
			var m: = mesh.surface_get_material(surface)
			if m is ShaderMaterial:
				mesh.surface_set_material(surface, _contoured(m))
	var bounds: = AABB((placements[gfx][0] as Transform3D).origin - Vector3.ONE * 16, Vector3.ONE * 32)
	for pose in placements[gfx]:
		bounds = bounds.expand((pose as Transform3D).origin + Vector3.ONE * 16).expand((pose as Transform3D).origin - Vector3.ONE * 16)
	batch.custom_aabb = bounds
	var instance: = MultiMeshInstance3D.new()
	instance.name = "sea_effect_%s" % gfx
	instance.multimesh = batch
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visibility_range_end = draw_range
	if square:
		instance.custom_aabb = AABB(Vector3(0.0, bounds.position.y, -64.0), Vector3(64.0, maxf(bounds.size.y, 1.0), 64.0))
	add_child(instance)
	_box = (instance.custom_aabb if square else bounds) if _box.size == Vector3.ZERO else _box.merge(instance.custom_aabb if square else bounds)
	_batches[gfx] = batch
	for link in links.get(gfx, []):
		for mi in link[1]:
			if is_instance_valid(mi):
				preload("res://map_batch.gd").set_layers(mi, 0)


var _sync_in: = 0.0
var _controllers: Array = []
var _box: = AABB()
var _owed: = 0.0





const STEP_SECONDS: = 0.02

func _step_controllers(delta: float) -> void :
	_owed += delta
	if _controllers.is_empty() or _owed < STEP_SECONDS and _all_stepped():
		return
	if not _seen():
		_owed = minf(_owed, 60.0)
		return
	for c in _controllers:
		if is_instance_valid(c):
			c._process(_owed)
	_owed = 0.0


var _stepped_only: = -1

func _all_stepped() -> bool:
	if _stepped_only < 0 and _todo.is_empty():
		_stepped_only = 1
		for c in _controllers:
			if is_instance_valid(c) and not c.stepped:
				_stepped_only = 0
				break
	return _stepped_only == 1



func _seen() -> bool:
	if not is_visible_in_tree():
		return false
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return true
	var box: AABB = global_transform * _box
	if draw_range > 0.0 and cam.global_position.distance_to(box.get_center()) > draw_range + box.size.length() * 0.5:
		return false
	for plane in cam.get_frustum():
		var out: = true
		for i in 8:
			if not plane.is_point_over(box.get_endpoint(i)):
				out = false
				break
		if out:
			return false
	return true


func _process(delta: float) -> void :
	if not _todo.is_empty():
		var t0: = Time.get_ticks_usec()
		while not _todo.is_empty():
			_build_one(_todo.pop_front())
			if Time.get_ticks_usec() - t0 > BUILD_BUDGET_USEC:
				break
		_sync_links()
		return
	_step_controllers(delta)
	if links.is_empty():
		return
	_sync_in -= delta
	if _sync_in <= 0.0:
		_sync_in = 0.1
		_sync_links()



func _sync_links() -> void :
	for gfx in links:
		var batch: MultiMesh = _batches.get(gfx)
		if batch == null:
			continue
		var list: Array = links[gfx]
		for k in list.size():
			var on: = false
			for mi in list[k][1]:
				if is_instance_valid(mi) and (mi as Node3D).visible:
					on = true
					break
			var key: = Vector2i(int(gfx), k)
			if _shown.get(key, null) == on:
				continue
			_shown[key] = on
			for i in list[k][0]:
				batch.set_instance_transform(i, placements[gfx][i] if on else Transform3D(Basis.from_scale(Vector3.ZERO), (placements[gfx][i] as Transform3D).origin))
