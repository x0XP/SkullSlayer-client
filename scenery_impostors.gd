extends Node3D


const MAX_PIXELS: = 180.0
const MIN_DISTANCE: = 80.0
const DISTANCE_RADII: = 10.0
const RESOLUTION: = 256
static var enabled: = true
static var _bake_frame: = -1
static var _world_views: = 0
const MAX_WORLD_VIEWS: = 8
const MINIMAP_ONLY: = 1 << 17
var world_mode: = false
var rows: Array = []
var _state_wait: = 0.0
var _light_signature: Array = []
var _previous_camera: = Transform3D()
var _previous_host: = Transform3D()
var _previous_enabled: = false
var _previous_view: = Vector4.ZERO
var _pending: = false
var _world_idle: = 0.0

static func attach(scene: Node3D) -> Node3D:
	if not enabled or DisplayServer.get_name() == "headless":
		return null
	return attach_sources(scene, scene.find_children("Distant_*", "MeshInstance3D", true, false))

static func attach_sources(scene: Node3D, sources: Array, world: = false) -> Node3D:
	var host: = new()
	host.world_mode = world
	scene.add_child(host)
	for mi: MeshInstance3D in sources:
		if mi.mesh == null or mi.skin != null or ( not world and not mi.visible):
			continue
		var triangles: = 0
		for s in mi.mesh.get_surface_count():
			triangles += maxi(mi.mesh.surface_get_array_index_len(s), mi.mesh.surface_get_array_len(s)) / 3
		if triangles < 500 and not world:
			continue
		host.rows.append({"source": mi, "bounds": mi.mesh.get_aabb(), "radius": 0.0, "vp": null, 
			"card": null, "pending": false, "ready": false, "direction": Vector3.ZERO, 
			"transform": Transform3D(), "signature": [], "look": [], "active": false, "captures": 0, "last_seen": 0, "shadow": mi.cast_shadow})
		if world:
			mi.visibility_changed.connect(host._source_visibility.bind(host.rows[-1]))
	if host.rows.is_empty():
		host.queue_free()
		return null
	if world:
		var gfx = preload("res://world_fx.gd").gfx
		if gfx != null:
			gfx.changed.connect(host._world_settings)
		host._world_settings()
	return host

func _world_settings() -> void :
	_state_wait = 0.0
	var possible: = false
	for row in rows:
		row.ready = false
		row.look = []
		var source: MeshInstance3D = row.source
		if not is_instance_valid(source): continue
		var radius: float = (source.global_transform * row.bounds).size.length() * 0.5
		possible = possible or source.visibility_range_end <= 0.0 or source.visibility_range_end > radius + 70.0
	if not possible:
		for row in rows:
			_original(row)
	set_process(possible)

const DEPTH_CARD: = "\r\nshader_type spatial;\r\nrender_mode unshaded, cull_disabled;\r\nuniform sampler2D color_image : source_color, filter_linear;\r\nuniform sampler2D depth_image : filter_nearest;\r\nuniform mat4 capture_world;\r\nuniform float range_near;\r\nuniform float range_size;\r\nuniform float half_fov;\r\nvoid fragment() {\r\n\tvec4 d = texture(depth_image, UV);\r\n\tif (d.a < 0.99) { discard; }\r\n\tfloat z = range_near + d.r * range_size;\r\n\tvec3 p = vec3((UV.x * 2.0 - 1.0) * z * half_fov, (1.0 - UV.y * 2.0) * z * half_fov, -z);\r\n\tvec4 view = VIEW_MATRIX * capture_world * vec4(p, 1.0);\r\n\tLIGHT_VERTEX = view.xyz;\r\n\tvec4 clip = PROJECTION_MATRIX * view;\r\n\tDEPTH = clip.z / clip.w;\r\n\tALBEDO = texture(color_image, UV).rgb;\r\n}\r\n"




















static var _depth_shader: Shader
static var _card_shader: Shader

func _depth_view(row: Dictionary) -> void :
	_world_views += 1
	row.vp.use_hdr_2d = true
	row.vp.size = Vector2i(512, 512)
	row.vp.msaa_3d = Viewport.MSAA_DISABLED
	var vp: = SubViewport.new()
	vp.size = Vector2i(512, 512)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.use_hdr_2d = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var proxy: = MeshInstance3D.new()
	proxy.mesh = row.source.mesh
	var mat: = ShaderMaterial.new()
	if _depth_shader == null:
		_depth_shader = Shader.new()

		var source_code: String = row.source.material_override.shader.code
		_depth_shader.code = source_code.substr(0, source_code.find("void fragment() {")).replace("render_mode cull_disabled;", "render_mode cull_disabled, unshaded, fog_disabled;") + "\nuniform float range_near;\nuniform float range_size;\nvoid fragment() {\nif (!FRONT_FACING && paired_face(COLOR.a)) { discard; }\nALBEDO = vec3(clamp((-VERTEX.z - range_near) / range_size, 0.0, 1.0));\n}\n"
	mat.shader = _depth_shader
	proxy.material_override = mat
	proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vp.add_child(proxy)
	var camera: = Camera3D.new()
	vp.add_child(camera)
	var env: = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	vp.add_child(env)
	var card_mat: = ShaderMaterial.new()
	if _card_shader == null:
		_card_shader = Shader.new()
		_card_shader.code = DEPTH_CARD
	card_mat.shader = _card_shader
	card_mat.set_shader_parameter("color_image", row.vp.get_texture())
	card_mat.set_shader_parameter("depth_image", vp.get_texture())
	row.card.material_override = card_mat
	row.card.layers = 1 << 19
	var map_copy: = MeshInstance3D.new()
	map_copy.mesh = row.source.mesh
	map_copy.material_override = row.source.material_override
	map_copy.layers = MINIMAP_ONLY
	map_copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	map_copy.visible = false
	map_copy.name = "impostor_minimap"
	map_copy.set_meta("impostor_internal", true)
	add_child(map_copy)
	row.map_copy = map_copy
	row.merge({"depth_vp": vp, "depth_proxy": proxy, "depth_camera": camera}, true)

func _environment(cam: Camera3D) -> Environment:
	return cam.environment if cam.environment != null else cam.get_world_3d().environment

func _lighting(cam: Camera3D) -> Array:
	var gfx = preload("res://world_fx.gd").gfx
	var env: = _environment(cam)
	var signature: Array = [env]
	if env != null:
		signature.append_array([_color_key(env.ambient_light_color), snappedf(env.ambient_light_energy, 0.02), env.ambient_light_source])
	if gfx != null and is_instance_valid(gfx.sun):
		signature.append_array([gfx.sun.global_basis.z.snapped(Vector3.ONE * 0.01), _color_key(gfx.sun.light_color), snappedf(gfx.sun.light_energy, 0.02), snappedf(gfx.snow_now(), 0.1)])
		if world_mode:
			var rain = gfx.sun.get_parent().get("rain")
			if rain != null:
				signature.append(snappedf(float(rain.wet), 0.05))
	return signature

func _color_key(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b).snapped(Vector3.ONE * 0.02)

func _create(row: Dictionary) -> void :
	var vp: = SubViewport.new()
	vp.size = Vector2i(RESOLUTION, RESOLUTION)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	var proxy: = MeshInstance3D.new()
	var source: MeshInstance3D = row.source
	proxy.mesh = source.mesh
	proxy.set_meta("impostor_internal", true)
	proxy.material_override = source.material_override
	for s in source.mesh.get_surface_count():
		proxy.set_surface_override_material(s, source.get_surface_override_material(s))
	proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vp.add_child(proxy)
	var camera: = Camera3D.new()
	vp.add_child(camera)
	var world_env: = WorldEnvironment.new()
	vp.add_child(world_env)
	var sun: = DirectionalLight3D.new()
	sun.shadow_enabled = false
	vp.add_child(sun)
	var card: = MeshInstance3D.new()
	card.mesh = QuadMesh.new()
	card.set_meta("impostor_internal", true)
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.1
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mat.albedo_texture = vp.get_texture()
	card.material_override = mat
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	card.layers = source.layers
	card.visible = false
	add_child(card)
	card.top_level = true
	row.merge({"vp": vp, "proxy": proxy, "camera": camera, "environment": world_env, 
		"sun": sun, "card": card}, true)
	if world_mode:
		_depth_view(row)

func _capture(row: Dictionary, cam: Camera3D, center: Vector3, direction: Vector3, radius: float, signature: Array) -> void :
	if row.vp == null:
		_create(row)
	var source: MeshInstance3D = row.source
	var proxy: MeshInstance3D = row.proxy
	proxy.global_transform = source.global_transform
	proxy.material_override = source.material_override
	for s in source.mesh.get_surface_count():
		proxy.set_surface_override_material(s, source.get_surface_override_material(s))
	var fogless: = true
	for s in source.mesh.get_surface_count():
		var mat: = source.get_active_material(s)
		fogless = fogless and ((mat is BaseMaterial3D and mat.disable_fog) or (mat is ShaderMaterial and mat.shader != null and mat.shader.code.contains("fog_disabled")))
	if not world_mode:
		(row.card.material_override as StandardMaterial3D).disable_fog = fogless
	var env: = _environment(cam)
	if env != null:
		var copy: = env.duplicate() as Environment
		copy.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		copy.tonemap_exposure = 1.0
		copy.adjustment_enabled = false
		copy.glow_enabled = false
		copy.fog_enabled = false
		copy.volumetric_fog_enabled = false
		copy.ssao_enabled = false
		copy.ssil_enabled = false
		row.environment.environment = copy
	var gfx = preload("res://world_fx.gd").gfx
	if gfx != null and is_instance_valid(gfx.sun):
		row.sun.global_basis = gfx.sun.global_basis
		row.sun.light_color = gfx.sun.light_color
		row.sun.light_energy = gfx.sun.light_energy
		row.sun.visible = gfx.sun.visible
		if world_mode:
			row.sun.shadow_enabled = gfx.sun.shadow_enabled
			row.sun.directional_shadow_max_distance = gfx.sun.directional_shadow_max_distance
			row.sun.shadow_bias = gfx.sun.shadow_bias
			row.sun.shadow_normal_bias = gfx.sun.shadow_normal_bias
			row.proxy.cast_shadow = row.shadow
	else:
		row.sun.visible = false
	var camera: Camera3D = row.camera
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = radius * 2.1
	camera.near = maxf(radius * 0.01, 0.01)
	camera.far = radius * 6.0
	camera.look_at_from_position(center + direction * radius * 3.0, center, cam.global_basis.y)
	if world_mode:
		var distance: = cam.global_position.distance_to(center)
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = rad_to_deg(2.0 * asin(clampf(radius / distance, 0.001, 0.99))) * 1.05
		camera.near = maxf(distance - radius * 1.1, 0.01)
		camera.far = distance + radius * 1.1
		camera.look_at_from_position(cam.global_position, center, cam.global_basis.y)
		var depth_camera: Camera3D = row.depth_camera
		depth_camera.global_transform = camera.global_transform
		depth_camera.fov = camera.fov
		depth_camera.near = camera.near
		depth_camera.far = camera.far
		row.depth_proxy.global_transform = source.global_transform
		var depth_mat: ShaderMaterial = row.depth_proxy.material_override
		depth_mat.set_shader_parameter("range_near", camera.near)
		depth_mat.set_shader_parameter("range_size", camera.far - camera.near)
		var card_mat: ShaderMaterial = row.card.material_override
		card_mat.set_shader_parameter("range_near", camera.near)
		card_mat.set_shader_parameter("range_size", camera.far - camera.near)
		card_mat.set_shader_parameter("half_fov", tan(deg_to_rad(camera.fov) * 0.5))
		card_mat.set_shader_parameter("capture_world", camera.global_transform)
		row.depth_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		row.picture_size = distance * tan(deg_to_rad(camera.fov) * 0.5) * 2.0
	row.direction = direction
	row.transform = source.global_transform
	row.signature = signature
	row.radius = radius
	row.center = center
	row.pending = true
	_pending = true
	row.captures += 1
	row.vp.render_target_update_mode = SubViewport.UPDATE_ONCE

func _original(row: Dictionary) -> void :
	if row.active:
		if world_mode:
			row.source.cast_shadow = row.shadow
			row.map_copy.visible = false
		else:
			row.source.visible = true
		row.card.visible = false
		row.active = false

func _source_visibility(row: Dictionary) -> void :
	if not row.source.is_visible_in_tree():
		_original(row)

func _allowed(source: MeshInstance3D, cam: Camera3D) -> bool:
	if not source.is_visible_in_tree(): return false
	var bounds: = source.custom_aabb if source.custom_aabb.size != Vector3.ZERO else source.mesh.get_aabb()
	return source.visibility_range_end <= 0.0 or cam.global_position.distance_to(source.global_transform * bounds.get_center()) < source.visibility_range_end

func _expire(row: Dictionary) -> void :
	if not world_mode or row.vp == null or Time.get_ticks_msec() - int(row.last_seen) < 3000: return
	_original(row)
	row.vp.queue_free()
	row.depth_vp.queue_free()
	row.card.queue_free()
	row.map_copy.queue_free()
	row.vp = null
	row.card = null
	row.ready = false
	row.pending = false
	_world_views -= 1

func _process(delta: float) -> void :
	_update(delta)

func _update(delta: float) -> void :
	var cam: = get_viewport().get_camera_3d()
	if cam == null:
		return
	if world_mode:
		if (cam.cull_mask & MINIMAP_ONLY) != 0:
			cam.cull_mask &= ~ MINIMAP_ONLY
		if cam.global_position.distance_squared_to(_previous_camera.origin) > 1e-06 or global_transform != _previous_host:
			_world_idle = 0.0
		else:
			_world_idle += delta
	_state_wait -= delta
	var check_state: = _state_wait <= 0.0
	var screen: = get_viewport().get_visible_rect().size
	var view: = Vector4(cam.fov, screen.x, screen.y, float(cam.projection))

	if not check_state and not _pending and cam.global_transform == _previous_camera and global_transform == _previous_host and enabled == _previous_enabled and view == _previous_view:
		return
	_previous_camera = cam.global_transform
	_previous_host = global_transform
	_previous_enabled = enabled
	_previous_view = view
	_pending = false
	if check_state:
		_state_wait = 0.25
		_light_signature = _lighting(cam)
	var planes: = cam.get_frustum()
	for row in rows:
		var source: MeshInstance3D = row.source
		if not is_instance_valid(source):
			if is_instance_valid(row.card):
				row.card.visible = false
			if world_mode and row.vp != null:
				row.active = false
				row.last_seen = -3000
				_expire(row)
			continue
		if world_mode and row.vp != null and (check_state or row.pending):
			row.map_copy.global_transform = source.global_transform
			row.map_copy.material_override = source.material_override
			row.map_copy.visibility_range_end = source.visibility_range_end
			row.map_copy.custom_aabb = source.custom_aabb
			row.map_copy.visible = row.active
		if world_mode and not _allowed(source, cam):
			_original(row)
			_expire(row)
			continue
		if row.pending:

			row.pending = false
			row.ready = true
			var card: MeshInstance3D = row.card
			(card.mesh as QuadMesh).size = Vector2.ONE * (float(row.picture_size) if world_mode else row.radius * 2.1)
			card.global_transform = Transform3D(row.camera.global_basis, row.center)
			if world_mode:
				card.ignore_occlusion_culling = true
				card.custom_aabb = card.global_transform.affine_inverse() * source.global_transform * row.bounds
		var bounds: AABB = source.global_transform * row.bounds
		var center: = bounds.get_center()
		var radius: = bounds.size.length() * 0.5
		var distance: = cam.global_position.distance_to(center)
		var pixels: = radius * screen.y / maxf(distance * tan(deg_to_rad(cam.fov) * 0.5), 0.01)
		var minimum: = 65.0 if world_mode else MIN_DISTANCE
		var radii: = 1.6 if world_mode else DISTANCE_RADII
		var limit: = 480.0 if world_mode else MAX_PIXELS
		var distant: = distance > maxf(minimum, radius * (radii - (0.05 if row.active else 0.0))) and pixels < limit * (1.05 if row.active else 1.0)
		if world_mode:

			distant = distant and distance - radius > 70.0
		if not enabled or not distant or not source.get_parent().is_visible_in_tree() or cam.projection != Camera3D.PROJECTION_PERSPECTIVE:
			_original(row)
			_expire(row)
			continue
		var seen: = true
		for plane in planes:
			if plane.distance_to(center) > radius:
				seen = false
				break
		if not seen:
			if world_mode:
				_original(row)
				_expire(row)
			continue
		row.last_seen = Time.get_ticks_msec()
		var direction: = (cam.global_position - center).normalized()
		if check_state or row.look.is_empty():
			row.look = _light_signature.duplicate()
			for s in source.mesh.get_surface_count():
				var mat: = source.get_active_material(s)
				row.look.append(mat)
				if mat is ShaderMaterial:
					row.look.append(mat.shader)
		var look: Array = row.look
		var outdated: bool = not row.ready or direction.dot(row.direction) < cos(deg_to_rad(2.0)) or row.transform != source.global_transform or row.signature != look
		if world_mode and row.ready:
			outdated = outdated or cam.global_position.distance_squared_to(row.camera.global_position) > 1e-06
		if outdated:
			_original(row)
			if world_mode and _world_idle < 0.25:
				_pending = true
				continue
			if world_mode and row.vp == null and _world_views >= MAX_WORLD_VIEWS:
				continue
			var frame: = Engine.get_process_frames()
			if _bake_frame != frame:
				_bake_frame = frame
				_capture(row, cam, center, direction, radius, look)
			continue
		if not row.active:
			if world_mode:
				source.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			else:
				source.visible = false
			row.card.visible = true
			row.active = true
			if world_mode: row.map_copy.visible = true

func _exit_tree() -> void :
	for row in rows:
		if is_instance_valid(row.source) and row.active:
			if world_mode: row.source.cast_shadow = row.shadow
			else: row.source.visible = true
		if world_mode and row.vp != null:
			_world_views -= 1
