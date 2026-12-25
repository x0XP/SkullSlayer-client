extends RefCounted
const VisualTweens: = preload("res://visual_tweens.gd")
const CombatSparks: = preload("res://combat_sparks.gd")





static func slash_arc(parent: Node3D, yaw: float, reach: = 1.9, arc: = 2.44, step: = 0, delay: = 0.0, seconds: = 0.16, offset: = 0.0) -> void :
	if preload("res://weapon_skin_fx.gd").skin_of(parent) != "":
		preload("res://weapon_skin_fx.gd").infernal_arc(parent, yaw, reach, arc, step, delay, seconds, offset)
		return
	var tint: Array = preload("res://blade_skin_fx.gd").arc_tint(parent)
	if not tint.is_empty():
		preload("res://blade_skin_fx.gd").sparkle_arc(parent, yaw, reach, arc, delay, offset)
	var mesh: = ArrayMesh.new()
	var verts: = PackedVector3Array()
	var colors: = PackedColorArray()
	var indices: = PackedInt32Array()
	var steps: = 18
	var full: = arc >= TAU - 0.01
	var span: = arc
	var r_out: = reach
	var r_in: = reach * 0.66
	for i in range(steps + 1):
		var t: = float(i) / steps
		var a: = (t - 0.5) * span
		var thickness: = 1.0 if full else sin(t * PI)
		var ro: = r_out
		var ri: = lerpf(r_out, r_in, thickness)
		var dir: = Vector3(sin(a), 0.0, cos(a))
		verts.append(dir * ro)
		verts.append(dir * ri)
		var alpha: = 0.15 + 0.85 * thickness
		var hot: = Color(1.0, 0.85, 0.45, alpha) if step == 2 else Color(1.0, 1.0, 1.0, alpha)
		var cool: = Color(1.0, 0.45, 0.15, alpha * 0.6) if step == 2 else (Color(0.7, 1.0, 0.8, alpha * 0.5) if step == 1 else Color(0.6, 0.85, 1.0, alpha * 0.5))
		if not tint.is_empty():
			hot = Color(tint[1 if step == 2 else 0], alpha)
			cool = Color(tint[2], alpha * 0.6)
		colors.append(hot)
		colors.append(cool)
	for i in range(steps):
		var b: = i * 2
		indices.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var arrays: = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = false
	if tint.size() > 3 and bool(tint[3]):
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_color = Color(1.6, 1.4, 1.8)

	var mi: = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = Vector3(sin(yaw) * offset, 0.12, cos(yaw) * offset)
	mi.visible = false
	parent.add_child(mi)

	mi.rotation.y = yaw
	seconds = maxf(seconds, 0.03)
	var tw: = VisualTweens.create(mi)
	tw.tween_interval(maxf(delay, 0.001))
	tw.tween_callback( func(): mi.visible = true)
	tw.tween_interval(seconds * 0.5)
	tw.tween_property(mat, "albedo_color:a", 0.0, seconds * 0.5)
	tw.tween_callback(mi.queue_free)




static func hit_cone(parent: Node3D, yaw: float, reach: float, arc: float, delay: float, seconds: float, offset: = 0.0) -> void :
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(1.0, 0.9, 0.3, 0.14)
	var mi: = MeshInstance3D.new()
	mi.mesh = _fan_mesh(arc, 40)
	mi.material_override = mat
	mi.position = Vector3(sin(yaw) * offset, 0.1, cos(yaw) * offset)
	mi.rotation.y = yaw
	mi.scale = Vector3(reach, 1, reach)
	parent.add_child(mi)
	var tw: = VisualTweens.create(mi)
	tw.tween_interval(maxf(delay, 0.001))
	tw.tween_callback( func(): mat.albedo_color = Color(1.0, 0.2, 0.15, 0.5))
	tw.tween_interval(maxf(seconds, 0.03))
	tw.tween_callback(mi.queue_free)



static func damage_number(parent: Node, at: Vector3, text: String, color: Color) -> void :
	callout(parent, at, text, color)




static func callout_sprite(text: String) -> int:
	var t: = text.to_lower()
	if t.contains("perfect"):
		return 42
	if t.contains("dodge"):
		return 0
	if t.contains("parry"):
		return 26
	if t.contains("guard") and (t.contains("break") or t.contains("broken")):
		return 7
	if t.contains("block"):
		return 6
	if t.contains("stack"):
		return 12
	if t.contains("special"):
		return 41
	if t.contains("frozen"):
		return 43
	if t.contains("exposed"):
		return 24
	if t.begins_with("+"):
		return 2
	return -1




static func callout(parent: Node, at: Vector3, text: String, color: Color) -> void :
	if diagnostic_hidden_feedback == "callouts": return
	var px: = SPLAT_PIXEL * 1.25
	var font: = UiFont.get_font("b12")
	var icon: = callout_sprite(text)
	var tex: = _splat_texture(icon) if icon >= 0 else null
	var text_w: = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x * px
	var icon_w: = 25.0 * px if tex != null else 0.0
	var gap: = 3.0 * px if tex != null else 0.0
	var left: = - (icon_w + gap + text_w) * 0.5
	var root: = Node3D.new()
	parent.add_child(root)
	root.global_position = at
	var parts: Array = []
	if tex != null:
		var spr: = Sprite3D.new()
		spr.texture = tex
		spr.pixel_size = px
		spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		spr.no_depth_test = true
		spr.shaded = false
		spr.double_sided = true
		spr.render_priority = 24
		spr.position = Vector3(left + icon_w * 0.5, 0, 0)
		root.add_child(spr)
		parts.append(spr)
	var label: = Label3D.new()
	label.text = text
	label.font = font
	label.font_size = 12
	label.pixel_size = px
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.modulate = color
	label.outline_size = 0
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	label.no_depth_test = true
	label.shaded = false
	label.render_priority = 26
	label.position = Vector3(left + icon_w + gap, 0, 0)
	root.add_child(label)
	var shadow: = _number_shadow(label)
	shadow.modulate = Color(0, 0, 0)
	shadow.render_priority = 25
	shadow.position = label.position + Vector3(px, - px, 0)
	root.add_child(shadow)
	parts.append(label)
	parts.append(shadow)
	root.scale = Vector3(1.35, 1.35, 1.35)
	var tw: = VisualTweens.create(root).set_parallel(true)
	tw.tween_property(root, "scale", Vector3.ONE, 0.08)
	tw.tween_property(root, "global_position:y", at.y + 0.45, 1.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var fade: = VisualTweens.create(root)
	fade.tween_interval(1.0)
	fade.tween_callback( func():
		var out: = VisualTweens.create(root).set_parallel(true)
		for node in parts:
			_fade_number(out, node, 0.25)
		out.chain().tween_callback(root.queue_free))


const UiFont: = preload("res://ui_font.gd")
const OsrsCharacter: = preload("res://character.gd")



static func _number_shadow(label: Label3D) -> Label3D:
	var shadow: = Label3D.new()
	shadow.text = label.text
	shadow.font = label.font
	shadow.font_size = label.font_size
	shadow.pixel_size = label.pixel_size
	shadow.horizontal_alignment = label.horizontal_alignment
	shadow.modulate = label.modulate
	shadow.outline_size = label.outline_size
	shadow.billboard = label.billboard
	shadow.texture_filter = label.texture_filter
	shadow.no_depth_test = label.no_depth_test
	shadow.shaded = label.shaded
	shadow.render_priority = label.render_priority
	shadow.position = label.position
	return shadow

static func _fade_number(tween: Tween, node: GeometryInstance3D, seconds: float) -> void :
	if node is MeshInstance3D or (instance_opacity and RenderingServer.get_current_rendering_method() == "forward_plus"):
		tween.tween_property(node, "transparency", 1.0, seconds)
	else:
		tween.tween_property(node, "modulate:a", 0.0, seconds)
const TeleFx: = preload("res://tele_fx.gd")
const SPLAT_PIXEL: = 0.016
const SPLAT_HOLD: = 1.1


const SPLAT_W: = 0.44
const SPLAT_H: = 0.42


const SPLAT_SLOTS: = [Vector2(0, 0), Vector2( - SPLAT_W, 0.0), Vector2(SPLAT_W, 0.0), Vector2(-2.0 * SPLAT_W, 0.0), Vector2(2.0 * SPLAT_W, 0.0), 
	Vector2(0, SPLAT_H), Vector2( - SPLAT_W, SPLAT_H), Vector2(SPLAT_W, SPLAT_H), Vector2(0, 2.0 * SPLAT_H)]


const HEAD_BAR: = 2.05
const HEAD_SPLAT: = 2.4
const HEAD_PRAYER: = 2.9
const STACK_LIFT: = 1.0
const STACK_SPRITE: = 12
const KIND_POISON: = 2
const KIND_VENOM: = 11




static func splat_kind(e: Array, dmg: int, no_attacker: = false) -> int:
	var named: = str(e[11]) if e.size() > 11 else ""
	if named == "blue":
		return 0
	if named == "venom":
		return KIND_VENOM
	if named == "poison" or no_attacker:
		return KIND_POISON
	return 1 if dmg > 0 else 0



static var splat_mod: GDScript = null



static func splat_kind_for(e: Array, dmg: int, my_slot: int, no_attacker: = false) -> int:
	var kind: = splat_kind(e, dmg, no_attacker)
	return splat_mod.tint(e, kind, my_slot) if splat_mod != null else kind



static func splat_shown(e: Array, my_slot: int) -> bool:
	return splat_mod == null or splat_mod.shown(e, my_slot)


static var _splat_tex: = {}
static var _splat_live: = {}
static var _stack_live: = {}
static var shared_splats: = true
static var pooled_splats: = true
static var diagnostic_hidden_feedback: = ""
static var instance_opacity: = true
static var skip_unchanged_transforms: = true


static func _splat_texture(kind: int) -> Texture2D:
	if not _splat_tex.has(kind):
		var img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/sprites/hitmark_%d.png" % kind))
		_splat_tex[kind] = ImageTexture.create_from_image(img) if img != null else null
	return _splat_tex[kind]



static func _free_slot(target: Variant, now: int) -> int:
	if not _splat_live.has(target):
		var empty: = PackedInt64Array()
		empty.resize(SPLAT_SLOTS.size())
		_splat_live[target] = empty
	var deadlines: PackedInt64Array = _splat_live[target]
	for i in SPLAT_SLOTS.size():
		if deadlines[i] <= now:
			return i
	return SPLAT_SLOTS.size() - 1




static func _splat_node(parent: Node, tex: Texture2D, amount: int, pos: Vector3, offset: Vector2, scale_by: float, native_only: = false, front: = 0) -> Node3D:
	if shared_splats and not native_only and parent.is_inside_tree() and instance_opacity and RenderingServer.get_current_rendering_method() == "forward_plus":
		var cache = preload("res://hitsplat_geometry.gd").for_parent(parent)
		var key: = [tex, amount, scale_by, UiFont.get_font("p12"), front]
		var make_template: = func(owner): return _splat_node(owner, tex, amount, Vector3.ZERO, Vector2.ZERO, scale_by, true, front)
		var shared: Node3D = cache.acquire(parent, key, make_template, pos, offset)
		if shared != null: return shared
	var pool = preload("res://hitsplat_pool.gd").for_parent(parent) if pooled_splats and not native_only else null
	var pool_key: = [tex, amount, scale_by, UiFont.get_font("p12"), front]
	var reused: Node3D = pool.acquire(pool_key, parent) if pool != null else null
	if reused != null:
		reused.global_position = pos
		reused.get_node("sprite").position = Vector3(offset.x, offset.y, 0)
		var number: = reused.get_node("number") as Label3D
		number.position = Vector3(offset.x, offset.y - 0.005, 0)
		reused.get_node("shadow").position = number.position + Vector3(SPLAT_PIXEL * 1.3 * scale_by, - SPLAT_PIXEL * 1.3 * scale_by, 0)
		return reused
	var root: = Node3D.new()
	parent.add_child(root)
	if pool != null:
		root.set_meta("splat_pool", pool)
		root.set_meta("splat_pool_key", pool_key)
	root.global_position = pos
	var spr: = Sprite3D.new()
	spr.name = "sprite"
	spr.texture = tex
	spr.pixel_size = SPLAT_PIXEL * scale_by
	spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spr.no_depth_test = true
	spr.shaded = false
	spr.double_sided = true
	spr.render_priority = 20 + front
	spr.position = Vector3(offset.x, offset.y, 0)
	root.add_child(spr)
	var label: = Label3D.new()
	label.name = "number"
	label.text = str(amount)
	label.font = UiFont.get_font("p12")
	label.font_size = 12
	label.pixel_size = SPLAT_PIXEL * 1.3 * scale_by
	label.modulate = Color(1, 1, 1)
	label.outline_size = 0
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	label.no_depth_test = true
	label.shaded = false
	label.render_priority = 22 + front
	label.position = Vector3(offset.x, offset.y - 0.005, 0)
	root.add_child(label)
	var shadow: = _number_shadow(label)
	shadow.name = "shadow"
	shadow.modulate = Color(0, 0, 0)
	shadow.render_priority = 21 + front
	shadow.position = label.position + Vector3(SPLAT_PIXEL * 1.3 * scale_by, - SPLAT_PIXEL * 1.3 * scale_by, 0)
	root.add_child(shadow)
	return root




static func _splat_life(root: Node3D, follow: Node3D, height: float, hold: float, on_done: Callable) -> void :
	root.scale = Vector3(1.3, 1.3, 1.3)
	if follow != null:
		var follow_ref: WeakRef = weakref(follow)
		VisualTweens.create(root).tween_method( func(_t: float):
			var target = follow_ref.get_ref()
			if target != null and is_instance_valid(root):
				var at: Vector3 = target.global_position + Vector3(0, height, 0)
				if not skip_unchanged_transforms or root.global_position != at:
					root.global_position = at, 0.0, 1.0, hold)
	var tw: = VisualTweens.create(root)
	tw.tween_property(root, "scale", Vector3.ONE, 0.07)
	tw.tween_interval(hold - 0.07)
	tw.tween_callback( func():
		if not is_instance_valid(root):
			return
		var fade: = VisualTweens.create(root).set_parallel(true)
		for node in root.get_children():
			if node is GeometryInstance3D:
				_fade_number(fade, node, 0.18)
		fade.chain().tween_callback( func():
			if on_done.is_valid():
				on_done.call()
			var pool = root.get_meta("splat_pool") if root.has_meta("splat_pool") else null
			if is_instance_valid(pool): pool.recycle(root, root.get_meta("splat_pool_key"))
			else: root.queue_free()))







static func hitsplat(parent: Node, at: Vector3, amount: int, kind: int, target: Variant, follow: Node3D = null, height: = 0.0, hold: = SPLAT_HOLD, mine: = true) -> void :
	if diagnostic_hidden_feedback == "splats": return
	var tex: = _splat_texture(kind)
	if tex == null:
		return
	if splat_mod != null:
		splat_mod.hitsplat(parent, at, tex, amount, target, follow, height, hold, mine)
		return
	var now: = Time.get_ticks_msec()
	var slot_i: = _free_slot(target, now)


	var deadlines: PackedInt64Array = _splat_live[target]
	deadlines[slot_i] = maxi(deadlines[slot_i], now + int(hold * 1000.0))
	_splat_live[target] = deadlines
	var root: = _splat_node(parent, tex, amount, at, SPLAT_SLOTS[slot_i], 1.0)
	_splat_life(root, follow, height, hold, Callable())




static func stack_splat(parent: Node, at: Vector3, total: int, target: Variant, follow: Node3D = null, height: = 0.0) -> void :
	if diagnostic_hidden_feedback == "splats": return
	var tex: = _splat_texture(STACK_SPRITE)
	if tex == null:
		return
	var old = _stack_live.get(target, null)
	if old != null and is_instance_valid(old):
		(old as Node).queue_free()
	if splat_mod != null:
		_stack_live[target] = splat_mod.stack(parent, at, tex, total, target, follow, height)
		return
	var root: = _splat_node(parent, tex, total, at + Vector3(0, STACK_LIFT, 0), Vector2.ZERO, 1.3)
	_stack_live[target] = root
	_splat_life(root, follow, height + STACK_LIFT, SPLAT_HOLD + 0.2, func():
		if _stack_live.get(target) == root: _stack_live.erase(target))







const MARK_LIFT: = 0.1
const MARK_STEP: = 0.5

const MARK_SHADER: = "\r\nshader_type spatial;\r\nrender_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;\r\nuniform vec3 tint = vec3(0.0, 0.0, 0.02);\r\nuniform float band = 0.16;              // the faint shape\r\nuniform float core = 0.3;               // the part that has filled\r\nuniform float line = 0.0;               // a soft rim on the outline, for floors too dark to show a shadow\r\nuniform float soft = 0.4;               // tiles the edges take to fade\r\nuniform float reach = 1.0;\r\nuniform float arc = 6.3;\r\nuniform float width = 0.0;              // above 0: a lane\r\nuniform float inset = 1.0;              // the deepest a point of this shape lies from its outline\r\nuniform float fill = 0.0;               // share of the windup: the core has spread this far\r\nuniform float fade = 1.0;\r\nvarying vec2 lp;\r\nuniform float pull = 0.15;              // tiles drawn toward the camera, so slopes and floor seams between the vertices never cover it\r\nvoid vertex() {\r\n\tlp = UV;\r\n\tvec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);\r\n\tv.xyz -= normalize(v.xyz) * min(pull, length(v.xyz) * 0.5);\r\n\tPOSITION = PROJECTION_MATRIX * v;\r\n}\r\nvoid fragment() {\r\n\tfloat d;\r\n\tif (width > 0.0) {\r\n\t\td = min(width * 0.5 - abs(lp.x), min(lp.y, reach - lp.y));\r\n\t} else {\r\n\t\tfloat r = length(lp);\r\n\t\td = reach - r;\r\n\t\tif (arc < 6.28) {\r\n\t\t\tfloat off = arc * 0.5 - abs(atan(lp.x, lp.y));\r\n\t\t\td = min(d, off < 1.57 ? r * sin(off) : r);\r\n\t\t}\r\n\t}\r\n\tfloat a = smoothstep(0.0, soft, d) * band;\r\n\ta = max(a, smoothstep(-soft, soft, d - (1.0 - fill) * inset) * smoothstep(0.0, soft, d) * core);\r\n\ta = max(a, line * (1.0 - smoothstep(0.0, soft * 0.7, d)) * smoothstep(0.0, 0.04, d));\r\n\ta *= fade;\r\n\tif (a <= 0.001) discard;\r\n\tALBEDO = tint;\r\n\tALPHA = a;\r\n}\r\n"











































static var ember_floor: = false
static var warn_open: = 1.0
static var warn_cave: = 1.0
static var ground_h: = Callable()
static var _mark_shader: Shader


static func _mark_y(x: float, z: float) -> float:
	return (float(ground_h.call(x, z)) if ground_h.is_valid() else 0.0) + MARK_LIFT


static func _mark_material(reach: float, arc: float, width: = 0.0, strength: = 1.0, safe: = false, red: = false) -> ShaderMaterial:
	if _mark_shader == null:
		_mark_shader = Shader.new()
		_mark_shader.code = MARK_SHADER
	var m: = ShaderMaterial.new()
	m.shader = _mark_shader
	m.set_shader_parameter("reach", reach)
	m.set_shader_parameter("arc", arc)
	m.set_shader_parameter("width", width)
	m.set_shader_parameter("fade", 1.0)
	m.set_shader_parameter("inset", width * 0.5 if width > 0.0 else (reach if arc > 6.0 else reach * 0.42))
	if safe:
		m.set_shader_parameter("tint", Color(0.25, 1.0, 0.4))
		m.set_shader_parameter("band", 0.4)
		m.set_shader_parameter("core", 0.6)
		m.render_priority = 1
	elif red:
		m.set_shader_parameter("tint", Color(0.85, 0.06, 0.04))
		m.set_shader_parameter("band", 0.3 * warn_open)
		m.set_shader_parameter("core", 0.55 * warn_open)
		m.set_shader_parameter("line", 0.6 * warn_open)
	elif ember_floor:
		m.set_shader_parameter("tint", Color(0.95, 0.42, 0.1))
		m.set_shader_parameter("band", 0.0504 * strength * warn_cave)
		m.set_shader_parameter("core", 0.1176 * strength * warn_cave)
		m.set_shader_parameter("line", 0.1848 * strength * warn_cave)
	else:
		m.set_shader_parameter("band", 0.192 * strength * warn_open)
		m.set_shader_parameter("core", 0.36 * strength * warn_open)
	return m


static func _mark_put(verts: PackedVector3Array, uvs: PackedVector2Array, at: Vector3, turn: Basis, x: float, z: float) -> void :
	var w: = at + turn * Vector3(x, 0.0, z)
	verts.append(Vector3(w.x, _mark_y(w.x, w.z), w.z))
	uvs.append(Vector2(x, z))




static func _mark_mesh(mesh: ArrayMesh, at: Vector3, yaw: float, reach: float, arc: float, width: = 0.0) -> void :
	mesh.clear_surfaces()
	var turn: = Basis(Vector3.UP, yaw)
	var verts: = PackedVector3Array()
	var uvs: = PackedVector2Array()
	var indices: = PackedInt32Array()
	if width > 0.0:
		var nx: = clampi(ceili(width / MARK_STEP), 2, 24)
		var nz: = clampi(ceili(reach / MARK_STEP), 2, 48)
		for iz in nz + 1:
			for ix in nx + 1:
				_mark_put(verts, uvs, at, turn, (float(ix) / nx - 0.5) * width, float(iz) / nz * reach)
		for iz in nz:
			for ix in nx:
				var a: = iz * (nx + 1) + ix
				indices.append_array([a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1])
	else:
		var rings: = clampi(ceili(reach / MARK_STEP), 2, 24)
		var segs: = clampi(ceili(arc * reach / MARK_STEP), 8, 64)
		_mark_put(verts, uvs, at, turn, 0.0, 0.0)
		for ir in range(1, rings + 1):
			var r: = float(ir) / rings * reach
			for i in segs + 1:
				var a: = (float(i) / segs - 0.5) * arc
				_mark_put(verts, uvs, at, turn, sin(a) * r, cos(a) * r)
		for i in segs:
			indices.append_array([0, i + 2, i + 1])
		for ir in range(1, rings):
			var a0: = 1 + (ir - 1) * (segs + 1)
			var a1: = a0 + segs + 1
			for i in segs:
				indices.append_array([a0 + i, a0 + i + 1, a1 + i, a0 + i + 1, a1 + i + 1, a1 + i])
	var arrays: = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)



static func _mark_node(parent: Node, mesh: ArrayMesh, mat: ShaderMaterial) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	mi.top_level = true
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi



static func telegraph(parent: Node3D, seconds: float) -> MeshInstance3D:
	var mesh: = ArrayMesh.new()
	_mark_mesh(mesh, parent.global_position, 0.0, 1.5, TAU)
	var mat: = _mark_material(1.5, TAU, 0.0, 0.5)
	mat.set_shader_parameter("fill", 0.1)
	var mi: = _mark_node(parent, mesh, mat)
	var tw: = VisualTweens.create(mi)
	tw.tween_property(mat, "shader_parameter/fill", 1.0, seconds)
	tw.tween_property(mat, "shader_parameter/fade", 0.0, 0.12)
	tw.tween_callback(mi.queue_free)
	return mi



static func _fan_mesh(arc: float, steps: = 20) -> ArrayMesh:
	var verts: = PackedVector3Array()
	var indices: = PackedInt32Array()
	verts.append(Vector3.ZERO)
	for i in range(steps + 1):
		var a: = (float(i) / steps - 0.5) * arc
		verts.append(Vector3(sin(a), 0.0, cos(a)))
	for i in range(steps):
		indices.append_array([0, i + 2, i + 1])
	var arrays: = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh: = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh






static func _boss_mark(n: Dictionary, reach: float, arc: float, width: float, seconds: float, track: float, stay: bool, fade: float) -> void :
	var boss: Node3D = n["node"]
	var lane: = width > 0.0
	var min_fill: = 0.03 if lane else 0.05
	var seconds_: = maxf(seconds, 0.1)
	var st: = {"yaw": float(n["yaw"]), "at": boss.global_position, "t": 0.0, "built_yaw": float(n["yaw"]), "built_at": boss.global_position, "locked": false}
	var mesh: = ArrayMesh.new()
	_mark_mesh(mesh, st["at"], st["yaw"], reach, arc, width)
	var mat: = _mark_material(reach, arc, width)
	mat.set_shader_parameter("fill", min_fill)
	var mi: = _mark_node(boss.get_parent(), mesh, mat)
	var advance: = func(t: float) -> void :
		var dt: float = (t - float(st["t"])) * seconds_
		st["t"] = t
		mat.set_shader_parameter("fill", maxf(t, min_fill))
		var turning: = t < track
		if turning:
			st["yaw"] = lerp_angle(float(st["yaw"]), float(n["yaw"]), 1.0 - pow(0.55, dt * 60.0))
		if (turning or not stay) and is_instance_valid(boss):
			st["at"] = boss.global_position
		if absf(angle_difference(float(st["built_yaw"]), float(st["yaw"]))) > 0.01 or (st["built_at"] as Vector3).distance_squared_to(st["at"]) > 0.0004:
			st["built_yaw"] = st["yaw"]
			st["built_at"] = st["at"]
			_mark_mesh(mesh, st["at"], st["yaw"], reach, arc, width)
		if not turning and not st["locked"]:
			st["locked"] = true
			mat.set_shader_parameter("soft", 0.22)
	var tw: = VisualTweens.create(mi)
	tw.tween_method(advance, 0.0, 1.0, seconds_)
	tw.tween_property(mat, "shader_parameter/fade", 0.0, fade)
	tw.tween_callback(mi.queue_free)



static func lane_telegraph(n: Dictionary, length: float, width: float, seconds: float, track: float) -> void :
	_boss_mark(n, length, 0.0, width, seconds, track, true, 0.55)



static func exposed(boss: Node3D, seconds: float) -> void :
	damage_number(boss.get_parent(), boss.global_position + Vector3(0, 2.6, 0), "Exposed!", Color(1.0, 0.9, 0.3))
	var mi: = MeshInstance3D.new()
	var torus: = TorusMesh.new()
	torus.inner_radius = 0.88
	torus.outer_radius = 1.0
	torus.rings = 28
	torus.ring_segments = 6
	mi.mesh = torus
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.85, 0.2, 0.75)
	mi.material_override = mat
	mi.position = Vector3(0, 0.15, 0)
	mi.scale = Vector3(1.6, 0.2, 1.6)
	boss.add_child(mi)
	var tw: = VisualTweens.create(mi)
	var pulses: = maxi(int(seconds / 0.4), 1)
	for i in pulses:
		tw.tween_property(mi, "scale", Vector3(2.1, 0.2, 2.1), seconds / pulses * 0.5)
		tw.tween_property(mi, "scale", Vector3(1.6, 0.2, 1.6), seconds / pulses * 0.5)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.15)
	tw.tween_callback(mi.queue_free)



static func cone_telegraph(n: Dictionary, reach: float, arc: float, seconds: float, track: float) -> void :
	_boss_mark(n, reach, arc, 0.0, seconds, track, false, 0.22)





static func ground_circle(parent: Node, at: Vector3, radius: float, seconds: float, safe: = false, red: = false) -> void :
	var mesh: = ArrayMesh.new()
	_mark_mesh(mesh, at, 0.0, radius, TAU)
	var mat: = _mark_material(radius, TAU, 0.0, 1.0, safe, red)
	mat.set_shader_parameter("fill", 0.1)
	var mi: = _mark_node(parent, mesh, mat)
	var tw: = VisualTweens.create(mi)
	tw.tween_property(mat, "shader_parameter/fill", 1.0, maxf(seconds, 0.1))
	tw.tween_property(mat, "shader_parameter/fade", 0.0, 0.25)
	tw.tween_callback(mi.queue_free)



static func shockwave(parent: Node, at: Vector3, radius: float) -> void :
	var mi: = MeshInstance3D.new()
	var torus: = TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	torus.rings = 24
	torus.ring_segments = 6
	mi.mesh = torus
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.8, 0.45, 0.85)
	mi.material_override = mat
	mi.scale = Vector3(0.3, 0.25, 0.3)
	parent.add_child(mi)
	mi.global_position = at + Vector3(0, 0.12, 0)
	var tw: = VisualTweens.create(mi).set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(radius, 0.25, radius), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.3).set_delay(0.05)
	tw.chain().tween_callback(mi.queue_free)
	var rng: = RandomNumberGenerator.new()
	for i in 10:
		var d: = Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized()
		var m: = MeshInstance3D.new()
		var box: = BoxMesh.new()
		box.size = Vector3(0.16, 0.16, 0.16)
		m.mesh = box
		var dm: = StandardMaterial3D.new()
		dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dm.albedo_color = Color(0.62, 0.5, 0.36)
		m.material_override = dm
		parent.add_child(m)
		m.global_position = at + d * 0.5 + Vector3(0, 0.1, 0)
		var t2: = VisualTweens.create(m).set_parallel(true)
		t2.tween_property(m, "global_position", at + d * rng.randf_range(1.2, radius) + Vector3(0, rng.randf_range(0.3, 0.9), 0), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t2.tween_property(m, "scale", Vector3(0.05, 0.05, 0.05), 0.32)
		t2.chain().tween_callback(m.queue_free)



static var _spark_mesh: BoxMesh
static var _spark_material: StandardMaterial3D
static var gpu_hit_sparks: = true

static func hit_spark(parent: Node, at: Vector3, rng: RandomNumberGenerator = null) -> void :
	if diagnostic_hidden_feedback == "sparks": return
	if _spark_mesh == null:
		_spark_mesh = BoxMesh.new()
		_spark_mesh.size = Vector3(0.05, 0.05, 0.22)
		_spark_material = StandardMaterial3D.new()
		_spark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_spark_material.albedo_color = Color(1.0, 0.9, 0.5)
	if rng == null: rng = RandomNumberGenerator.new()
	if gpu_hit_sparks and RenderingServer.get_current_rendering_method() == "forward_plus":
		if CombatSparks.supports(parent):
			CombatSparks.for_parent(parent, _spark_mesh, _spark_material.albedo_color).burst(parent, at, rng)
			return
	for i in 7:
		var m: = MeshInstance3D.new()
		m.mesh = _spark_mesh
		m.material_override = _spark_material
		parent.add_child(m)
		m.global_position = at
		var dir: = Vector3(rng.randf_range(-1, 1), rng.randf_range(0.2, 1.2), rng.randf_range(-1, 1)).normalized()
		m.look_at(at + dir)
		var tw: = VisualTweens.create(m).set_parallel(true)
		tw.tween_property(m, "global_position", at + dir * rng.randf_range(0.5, 1.1), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(m, "scale", Vector3(0.1, 0.1, 0.1), 0.22)
		tw.chain().tween_callback(m.queue_free)



const LEGACY_GFX: = {0: 15, 1: 27, 2: 28, 3: 276, 10: 118, 11: 121, 12: 124, 13: 127, 14: 1304, 15: 1155}


static func legacy_id(kind: int) -> int:
	return int(LEGACY_GFX.get(kind, kind if kind >= 0 else -1))


const GFX_AT_TARGET: = [1196, 1199, 1200, 1202, 1225, 1254, 2349, 1203, 1303, 1305]

const GFX_IMPACT: = {91: 92, 94: 95, 97: 98, 100: 101, 118: 119, 121: 122, 124: 125, 127: 128, 130: 131, 143: 144, 156: 157, 1314: 1315, 
	2795: 2796, 
	2520: 2551, 2521: 2552, 
	103: 104, 106: 107, 109: 110, 
	2640: 2641, 2642: 2643, 2350: 2351, 
	2356: 2357, 2358: 2359, 
	1242: 1243, 1245: 1244, 
	1259: 305, 554: 305, 
	2853: 2854, 2855: 2856}

const GFX_THEN: = {2518: 2515, 2523: 2524}

const GFX_LIFT: = {2060: 92.0 / 128.0, 2061: 92.0 / 128.0, 2062: 92.0 / 128.0, 2063: 92.0 / 128.0, 2082: 92.0 / 128.0, 2083: 92.0 / 128.0, 2084: 92.0 / 128.0, 3018: 92.0 / 128.0, 410: 92.0 / 128.0, 3529: 1.6, 3530: 1.6, 3533: 2.0, 3534: 2.0, 3544: 2.6, 3545: 2.6, 111: 92.0 / 128.0, 186: 92.0 / 128.0, 725: 0.9, 245: 100.0 / 128.0, 665: 100.0 / 128.0, 1251: 100.0 / 128.0, 1540: 100.0 / 128.0, 1900: 100.0 / 128.0, 1719: 100.0 / 128.0, 1722: 100.0 / 128.0, 1521: 100.0 / 128.0, 2125: 100.0 / 128.0, 2567: 100.0 / 128.0, 2645: 100.0 / 128.0, 3366: 100.0 / 128.0, 199: 124.0 / 128.0, 1388: 124.0 / 128.0, 1389: 124.0 / 128.0}
const GFX_SCALE: = {375: 0.7, 377: 0.7, 15: 1.5, 1120: 1.5, 1384: 1.5, 27: 1.5, 28: 1.4, 276: 1.2, 1155: 1.3, 1227: 1.1}

const GFX_LONGEST: = {1389: 8.5, 1767: 4.8, 2250: 4.2, 1727: 5.2, 2477: 4.2, 2478: 4.2, 2479: 4.2, 2480: 4.2, 4011: 4.8, 4012: 8.4, 1448: 3.0}


static var _overhead_tex: = {}




static func spec_mark(parent: Node3D, on: bool, height: = 3.15) -> void :
	var spr: Sprite3D = parent.get_node_or_null("spec_mark")
	if not on:
		if spr != null:
			spr.visible = false
		return
	if spr == null:
		var path: = preload("res://asset_path.gd").of("res://assets/ui/sprites/orb_icon_4.png")
		if not FileAccess.file_exists(path):
			return
		spr = Sprite3D.new()
		spr.name = "spec_mark"
		spr.texture = ImageTexture.create_from_image(Image.load_from_file(path))
		spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		spr.shaded = false
		spr.no_depth_test = true
		spr.fixed_size = true
		spr.pixel_size = 0.0024
		spr.render_priority = 16
		spr.modulate = Color(1.5, 1.35, 0.5)
		parent.add_child(spr)
		var tw: = VisualTweens.create(spr).set_loops()
		tw.tween_property(spr, "modulate", Color(1.9, 1.7, 0.7), 0.45).set_trans(Tween.TRANS_SINE)
		tw.tween_property(spr, "modulate", Color(1.2, 1.05, 0.4), 0.45).set_trans(Tween.TRANS_SINE)
	spr.position = Vector3(0, height, 0)
	spr.visible = true





const OVERHEAD_TOP: = 40
static func overhead(parent: Node3D, frame: int, height: = 2.7, priority: = 15) -> void :
	var spr: Sprite3D = parent.get_node_or_null("overhead")
	if frame < 0:
		if spr != null:
			spr.visible = false
		return
	if not _overhead_tex.has(frame):
		var path: = preload("res://asset_path.gd").of("res://assets/ui/sprites/headicons_prayer_%d.png" % frame)
		_overhead_tex[frame] = ImageTexture.create_from_image(Image.load_from_file(path)) if FileAccess.file_exists(path) else null
	if _overhead_tex[frame] == null:
		return
	if spr == null:
		spr = Sprite3D.new()
		spr.name = "overhead"
		spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		spr.shaded = false
		spr.no_depth_test = true
		spr.fixed_size = true
		spr.pixel_size = 0.0019
		parent.add_child(spr)
	spr.render_priority = priority
	spr.texture = _overhead_tex[frame]
	spr.position = Vector3(0, height, 0)
	spr.visible = true


static var _skull_tex: Texture2D



static func skull(parent: Node3D, on: bool, y: = 2.14) -> void :
	var spr: Sprite3D = parent.get_node_or_null("skull_icon")
	if not on:
		if spr != null:
			spr.visible = false
		return
	if _skull_tex == null:
		var path: = preload("res://asset_path.gd").of("res://assets/ui/sprites/headicons_pk_0.png")
		if FileAccess.file_exists(path):
			_skull_tex = ImageTexture.create_from_image(Image.load_from_file(path))
	if _skull_tex == null:
		return
	if spr == null:
		spr = Sprite3D.new()
		spr.name = "skull_icon"
		spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		spr.shaded = false
		spr.no_depth_test = true
		spr.fixed_size = true
		spr.pixel_size = 0.0017
		spr.render_priority = 15
		spr.texture = _skull_tex
		parent.add_child(spr)
	spr.position = Vector3(0, y, 0)
	spr.visible = true


static var _missing: = {}




static func missing(kind: String, id: String) -> void :
	var key: = kind + " " + id
	if _missing.has(key):
		return
	_missing[key] = true
	var fix: String = {"gfx": "tools/extract/gfxexport.py", "sound": "tools/extract/sfxexport.py --ids=", "anim": "tools/extract/npc_pack_anims.txt or boss_art.py"}.get(kind, "")
	push_warning("MISSING_ASSET %s %s (%s)" % [kind, id, fix])



static func gfx_node(parent: Node, id: int) -> Node3D:
	var path: = preload("res://asset_path.gd").of("res://assets/gfx/%d.json" % id)
	if not FileAccess.file_exists(path):
		if id >= 0:
			missing("gfx", str(id))
		return null
	var c: Node3D = OsrsCharacter.new()
	parent.add_child(c)
	if not c.load_from(path):
		c.queue_free()
		return null
	c.set_meta("gfx", id)
	c.call("play", "loop")
	if VisualTweens.enabled: c.call("use_elapsed_visual_clock")
	return c



static func _rest_bounds(actor: Node3D) -> AABB:
	var inst = actor.get("mi")
	if not inst is MeshInstance3D or inst.mesh == null or inst.mesh.get_surface_count() == 0:
		return AABB()
	var vertices: PackedVector3Array = inst.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	if vertices.is_empty():
		return AABB()
	var material = inst.mesh.surface_get_material(0)
	var rs: Vector3 = material.get_shader_parameter("rs") if material is ShaderMaterial else Vector3.ONE
	var first: = Vector3(vertices[0].x, - vertices[0].y, - vertices[0].z) * rs
	var bounds: = AABB(first, Vector3.ZERO)
	for vertex in vertices:
		bounds = bounds.expand(Vector3(vertex.x, - vertex.y, - vertex.z) * rs)
	return bounds




const ORB_SLOT_HEIGHT: = {"manticore": [290, 380, 470]}

static func orb_queue(host: Node3D, token: String, graphics: Array, seconds: float) -> void :
	if host == null or not is_instance_valid(host):
		return
	var old: = host.get_node_or_null("OrbQueue")
	if graphics.is_empty() or seconds <= 0.0:
		if old != null and str(old.get_meta("token", "")) == token:
			host.remove_child(old)
			old.queue_free()
		return
	var slots: Array = ORB_SLOT_HEIGHT.get(token, [])
	var order: Array = graphics.duplicate()
	var first: = 0
	if old != null:
		var shown: Array = old.get_meta("order", [])
		if str(old.get_meta("token", "")) == token and graphics.size() < shown.size() and shown.slice(shown.size() - graphics.size()) == graphics:
			order = shown
			first = shown.size() - graphics.size()
		host.remove_child(old)
		old.queue_free()
	var queue: = Node3D.new()
	queue.name = "OrbQueue"
	queue.set_meta("token", token)
	queue.set_meta("order", order)
	host.add_child(queue)
	var head: = _rest_bounds(host).end.y
	var stacked: = 0.0
	for index in graphics.size():
		var effect: = gfx_node(queue, int(graphics[index]))
		if effect == null:
			continue
		effect.name = "orb_%d" % index
		if first + index < slots.size():
			effect.position.y = float(slots[first + index]) / 128.0
			continue
		var bounds: = _rest_bounds(effect)
		var diameter: = maxf(bounds.size.x, bounds.size.z)
		effect.position.y = head + stacked + diameter - bounds.end.y
		stacked += diameter
	var life: = VisualTweens.create(queue)
	life.tween_interval(seconds)
	life.tween_callback(queue.queue_free)

static func orb_queue_hit(host: Node3D, token: String, index: int, launch: int, impact: int) -> void :
	if host == null or not is_instance_valid(host):
		return
	var queue: = host.get_node_or_null("OrbQueue")
	if queue == null or str(queue.get_meta("token", "")) != token:
		return
	var orb: = queue.get_node_or_null("orb_%d" % index) as Node3D
	if orb == null:
		return
	var position: = orb.position
	queue.remove_child(orb)
	orb.queue_free()
	var falling: = gfx_node(host, launch)
	if falling != null:
		falling.position = position
		falling.play_once("loop")
		var life: = VisualTweens.create(falling)
		life.tween_interval(maxf(falling.anim_length("loop"), 0.02))
		life.tween_callback(falling.queue_free)
	gfx_on(host, impact)




static func gfx_on(host: Node3D, id: int, seconds: = 0.0, longest: = 4.0, from: = 0.0, upto: = 0.0) -> bool:
	if id >= TeleFx.BASE:
		return TeleFx.play(host, id)
	var c: = gfx_node(host, id)
	if c == null:
		return false
	c.position = Vector3(0, float(GFX_LIFT.get(id, 0.0)), 0)
	c.scale = Vector3.ONE * GFX_SCALE.get(id, 1.0)
	var length: float = c.call("anim_length", "loop")
	var speed: = 1.0
	if seconds > 0.0 and length > 0.0:
		speed = length / seconds
		length = seconds
	elif id == 111 and host.get("current") == "a714":
		var body_length: float = host.call("anim_length", "a714")
		if body_length > 0.0:
			speed = length / body_length
			length = body_length
	c.call("play_once", "loop", speed)
	if from > 0.0 or upto > 0.0:
		c.set("time", from)
		length = minf(upto, length - from) if upto > 0.0 else maxf(length - from, 0.0)
		longest = maxf(longest, length)
	var tw: = VisualTweens.create(c)
	tw.tween_interval(clampf(length if length > 0.0 else 0.8, 0.25, maxf(longest, float(GFX_LONGEST.get(id, 0.0)))))
	tw.tween_callback(c.queue_free)
	return true



static func gfx_loop(host: Node3D, id: int, seconds: float) -> bool:
	var c: = gfx_node(host, id)
	if c == null:
		return false
	c.position = Vector3(0, float(GFX_LIFT.get(id, 0.0)), 0)
	c.scale = Vector3.ONE * GFX_SCALE.get(id, 1.0)
	var tw: = VisualTweens.create(c)
	tw.tween_interval(maxf(seconds, 0.1))
	tw.tween_callback(c.queue_free)
	return true



static func gfx_burst(parent: Node, id: int, at: Vector3, scale: = 1.0) -> bool:
	var c: = gfx_node(parent, id)
	if c == null:
		return false
	c.global_position = at
	c.scale = Vector3.ONE * scale * GFX_SCALE.get(id, 1.0)
	var length: float = c.call("anim_length", "loop")
	c.call("play_once", "loop", 1.0)
	var tw: = VisualTweens.create(c)
	tw.tween_interval(clampf(length if length > 0.0 else 0.8, 0.25, maxf(2.5, float(GFX_LONGEST.get(id, 0.0)))))
	if GFX_THEN.has(id):
		tw.tween_callback( func(): gfx_burst(parent, int(GFX_THEN[id]), at, scale))
	tw.tween_callback(c.queue_free)
	return true







const LEAP_GFX: = [937, 938, 939, 940, 941, 942, 2800, 2801, 2802, 2803]



static func native_projectile_point(from: Vector3, to: Vector3, u: float, slope: int) -> Vector3:
	var at: = from.lerp(to, u)
	var lift: = Vector2(to.x - from.x, to.z - from.z).length() * tan(float(slope) * PI / 128.0)
	at.y = from.y + lift * u + (to.y - from.y - lift) * u * u
	return at


static func native_projectile_start(from: Vector3, to: Vector3, progress: int) -> Vector3:
	return preload("res://native_projectile_motion.gd").start(from, to, progress)




static func projectile(parent: Node, from: Vector3, to: Vector3, kind: int, seconds: float, impact: = true, slope: = -1, native: = false, progress: = 0, target: = Callable()) -> void :
	var source: = from
	from = native_projectile_start(from, to, progress)
	var id: int = kind if kind >= 100 or native else legacy_id(kind)
	if id >= 0 and not FileAccess.file_exists(preload("res://asset_path.gd").of("res://assets/gfx/%d.json" % id)):
		missing("gfx", str(id))
	if id >= 0 and FileAccess.file_exists(preload("res://asset_path.gd").of("res://assets/gfx/%d.json" % id)):
		if id in GFX_AT_TARGET:
			var ground: = Vector3(to.x, to.y - 1.1, to.z)
			var delay: = VisualTweens.create(parent)
			delay.tween_interval(maxf(seconds - 0.35, 0.0))
			delay.tween_callback( func(): gfx_burst(parent, id, ground))
			return
		if id in LEAP_GFX:
			from.y -= 1.2
			to.y -= 1.0
		var c: = gfx_node(parent, id)
		if c != null:
			c.global_position = from
			c.scale = Vector3.ONE * GFX_SCALE.get(id, 1.0)
			if from.distance_to(to) > 0.05:
				c.look_at(to, Vector3.UP)
				c.rotate_object_local(Vector3.UP, PI)
			var tw: = VisualTweens.create(c)
			var arc: float = 1.6 if id in LEAP_GFX else {1481: 6.0, 1483: 3.0, 1484: 3.0}.get(id, 0.0)
			if native and slope >= 0 and target.is_valid():
				var flight = preload("res://native_projectile_motion.gd").new(source, to, maxf(seconds, 0.05), slope, progress)
				var previous: = [0.0]
				tw.tween_method( func(elapsed: float):
					var destination: Vector3 = flight.target
					if target.is_valid():
						var fresh = target.call()
						if fresh is bool and not fresh:
							c.queue_free()
							tw.kill()
							return
						if fresh is Vector3:
							destination = fresh
					c.global_position = flight.advance(elapsed - previous[0], destination)
					previous[0] = elapsed
					var v: Vector3 = flight.velocity
					if v.length_squared() > 0.0:
						c.global_rotation = Vector3( - atan2(v.y, Vector2(v.x, v.z).length()), atan2(v.x, v.z), 0.0), 
					0.0, maxf(seconds, 0.05), maxf(seconds, 0.05))
			elif slope >= 0:
				tw.tween_method( func(t: float): c.global_position = native_projectile_point(from, to, t, slope), 0.0, 1.0, maxf(seconds, 0.05))
			elif arc > 0.0:
				tw.tween_method( func(t: float): c.global_position = from.lerp(to, t) + Vector3.UP * sin(t * PI) * arc, 
					0.0, 1.0, maxf(seconds, 0.05))
			else:
				tw.tween_property(c, "global_position", to, maxf(seconds, 0.05))
			tw.tween_callback( func():
				if impact:
					var burst_id: int = int(GFX_IMPACT.get(id, -1))
					if burst_id < 0 or not gfx_burst(parent, burst_id, to):
						hit_spark(parent, to)
				c.queue_free())
			return
	_projectile_plain(parent, from, to, kind, seconds)




static func shot(parent: Node, from: Vector3, to: Vector3, kind: int, seconds: float, 
		follow: Node3D = null, turn: = 0.0, home_time: = 0.0, speed: = 0.0) -> Node3D:
	var id: int = kind if kind >= 100 else legacy_id(kind)
	var node: Node3D = null
	if kind == -2:

		node = Node3D.new()
		parent.add_child(node)
		node.global_position = from
	if id >= 0 and not (id in GFX_AT_TARGET) and FileAccess.file_exists(preload("res://asset_path.gd").of("res://assets/gfx/%d.json" % id)):
		node = gfx_node(parent, id)
		if node != null:
			node.global_position = from
			node.scale = Vector3.ONE * GFX_SCALE.get(id, 1.0)
			if from.distance_to(to) > 0.05:
				node.look_at(to, Vector3.UP)
				node.rotate_object_local(Vector3.UP, PI)
	if node == null:
		var mi: = MeshInstance3D.new()
		var mat: = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if kind >= 10:
			var s: = SphereMesh.new()
			s.radius = 0.2
			s.height = 0.4
			mi.mesh = s
			var colours: = [Color(0.85, 0.95, 1.0), Color(0.25, 0.55, 1.0), Color(0.45, 0.8, 0.25), Color(1.0, 0.5, 0.1), Color(0.6, 0.15, 0.7), Color(1.0, 0.35, 0.05)]
			colours.append_array([Color(0.62, 0.9, 1.0), Color(0.75, 0.05, 0.08)])
			mat.albedo_color = colours[clampi(kind - 10, 0, 7)] if kind < 100 else Color(0.6, 0.85, 1.0)
			if kind >= 16:
				s.radius = 0.28
				s.height = 0.56
		else:
			var box: = BoxMesh.new()
			box.size = Vector3(0.05, 0.05, 0.6 if kind != 2 else 0.35)
			mi.mesh = box
			mat.albedo_color = Color(0.85, 0.8, 0.65) if kind == 0 else Color(0.7, 0.7, 0.75)
		mi.material_override = mat
		parent.add_child(mi)
		mi.global_position = from
		if from.distance_to(to) > 0.05:
			mi.look_at(to, Vector3.UP)
		node = mi
	if follow != null and turn > 0.0 and speed > 0.0:

		var flight: = preload("res://homing_flight.gd").new()
		node.add_child(flight)
		flight.setup(node, follow, from, to, speed, turn, home_time, seconds + 0.6)
		return node
	var tw: = VisualTweens.create(node)
	tw.tween_property(node, "global_position", to, maxf(seconds, 0.05))
	tw.tween_callback(node.queue_free)
	return node



static func cast_end(caster: Node3D, burst: bool) -> void :
	if caster == null or not is_instance_valid(caster):
		return
	var g: = caster.get_node_or_null("CastCharge") as Node3D
	if g == null:
		return
	var at: = g.global_position
	g.name = "CastChargeOld"
	g.queue_free()
	if not burst:
		return
	var mi: = MeshInstance3D.new()
	var s: = SphereMesh.new()
	s.radius = 0.3
	s.height = 0.6
	mi.mesh = s
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.75, 0.92, 1.0, 0.9)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	caster.get_tree().current_scene.add_child(mi)
	mi.global_position = at
	var tw: = VisualTweens.create(mi)
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * 2.4, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.18)
	tw.chain().tween_callback(mi.queue_free)



static func timer_bar(host: Node3D, seconds: float, color: Color, height: = 2.45) -> void :
	if host == null or not is_instance_valid(host) or seconds <= 0.0:
		return
	var root: = Node3D.new()
	root.set_meta("timer_bar", true)
	host.add_child(root)
	root.position = Vector3(0, height, 0)
	for i in 2:
		var mi: = MeshInstance3D.new()
		var q: = QuadMesh.new()
		q.size = Vector2(0.9, 0.09) if i == 0 else Vector2(0.86, 0.06)
		mi.mesh = q
		var mat: = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.no_depth_test = true
		mat.render_priority = 2 + i
		mat.albedo_color = Color(0.05, 0.08, 0.12, 0.85) if i == 0 else color
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		if i == 1:

			q.center_offset = Vector3(0.43, 0, 0)
			mi.position = Vector3(-0.43, 0, 0.001)
			var tw: = VisualTweens.create(mi)
			tw.tween_property(mi, "scale", Vector3(0.001, 1, 1), seconds)
	var t: = VisualTweens.create(root)
	t.tween_interval(seconds)
	t.tween_callback(root.queue_free)



static func clear_timer_bars(host: Node3D) -> void :
	if host == null or not is_instance_valid(host):
		return
	for c in host.get_children():
		if c.has_meta("timer_bar"):
			c.queue_free()



static func cast_charge(caster: Node3D, seconds: float) -> void :
	if caster == null or not is_instance_valid(caster) or seconds <= 0.0:
		return
	var mi: = MeshInstance3D.new()
	var s: = SphereMesh.new()
	s.radius = 0.16
	s.height = 0.32
	mi.mesh = s
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.55, 0.8, 1.0, 0.85)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light: = OmniLight3D.new()
	light.light_color = Color(0.5, 0.75, 1.0)
	light.omni_range = 2.5
	light.light_energy = 0.0
	mi.add_child(light)
	mi.name = "CastCharge"
	var old: = caster.get_node_or_null("CastCharge")
	if old != null:
		old.name = "CastChargeOld"
		old.queue_free()
	caster.add_child(mi)
	mi.position = Vector3(0, 1.35, 0)
	mi.scale = Vector3.ONE * 0.2
	var tw: = VisualTweens.create(mi)
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * 1.1, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(light, "light_energy", 2.5, seconds)
	tw.chain().tween_callback(mi.queue_free)



static func shot_end(parent: Node, node: Variant, at: Vector3, kind: int, impact: int, hit: bool) -> void :
	if is_instance_valid(node):
		node.queue_free()
	if not hit:
		return
	if impact in ICE_IMPACTS:
		ice_hit(parent, at - Vector3(0, 1.1, 0), impact)
		return
	if impact >= 0 and gfx_burst(parent, impact, at - Vector3(0, 1.1, 0)):
		return
	var id: int = kind if kind >= 100 else legacy_id(kind)
	var burst_id: int = int(GFX_IMPACT.get(id, -1))
	if burst_id < 0 or not gfx_burst(parent, burst_id, at):
		hit_spark(parent, at)



static func _projectile_plain(parent: Node, from: Vector3, to: Vector3, kind: int, seconds: float) -> void :
	var mi: = MeshInstance3D.new()
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if kind >= 10:
		var s: = SphereMesh.new()
		s.radius = 0.2
		s.height = 0.4
		mi.mesh = s
		var colours: = [Color(0.85, 0.95, 1.0), Color(0.25, 0.55, 1.0), Color(0.45, 0.8, 0.25), Color(1.0, 0.5, 0.1), Color(0.6, 0.15, 0.7), Color(1.0, 0.35, 0.05)]
		mat.albedo_color = colours[clampi(kind - 10, 0, 5)]
		if kind == 15:
			s.radius = 0.45
			s.height = 0.9
	else:
		var box: = BoxMesh.new()
		box.size = Vector3(0.05, 0.05, 0.6 if kind != 2 else 0.35)
		if kind == 3:
			box.size = Vector3(0.22, 0.22, 1.1)
		mi.mesh = box
		mat.albedo_color = Color(0.85, 0.8, 0.65) if kind == 0 else Color(0.7, 0.7, 0.75)
		if kind == 3:
			mat.albedo_color = Color(0.35, 0.12, 0.08)
	mi.material_override = mat
	parent.add_child(mi)
	mi.global_position = from
	if from.distance_to(to) > 0.05:
		mi.look_at(to, Vector3.UP)
	var tw: = VisualTweens.create(mi)
	tw.tween_property(mi, "global_position", to, maxf(seconds, 0.05))
	tw.tween_callback( func():
		if kind >= 10:
			hit_spark(parent, to)
		mi.queue_free())








const ICE_IMPACTS: = [361, 363, 367, 369]
const ICE_SAME_SPOT: = 0.5
const ICE_SAME_HIT: = 800
static var _ice_hits: Array = []




static func ice_freeze(parent: Node, host: Node3D) -> void :
	var t0: = Time.get_ticks_msec()
	await parent.get_tree().create_timer(ICE_SAME_HIT / 1000.0).timeout
	if not is_instance_valid(parent) or not is_instance_valid(host):
		return
	var here: = Vector2(host.global_position.x, host.global_position.z)
	for h in _ice_hits:
		if int(h[0]) >= t0 - ICE_SAME_HIT and (h[1] as Vector2).distance_to(here) < ICE_SAME_SPOT:
			return
	ice_hit(parent, host.global_position, 369)



static func ice_hit(parent: Node, at: Vector3, id: = 369) -> void :
	var now: = Time.get_ticks_msec()
	var here: = Vector2(at.x, at.z)
	for k in range(_ice_hits.size() - 1, -1, -1):
		if now - int(_ice_hits[k][0]) > ICE_SAME_HIT:
			_ice_hits.remove_at(k)
		elif (_ice_hits[k][1] as Vector2).distance_to(here) < ICE_SAME_SPOT:
			return
	_ice_hits.append([now, here])
	gfx_burst(parent, id, at)
