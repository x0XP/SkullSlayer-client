extends Node3D













const W: = preload("res://weapon_skin_fx.gd")
const HelmFx: = preload("res://helm_skin_fx.gd")
const FAR: = 20.0
const HEAD_LABEL: = 1



const KINDS: = {
	"inferno": [
		[36, 0.6, 0.055, "tips", 0.12, 0.26, 25.0, 0.3, [Color(1.0, 0.86, 0.42), Color(1.0, 0.55, 0.12), Color(0.95, 0.22, 0.03, 0.8), Color(0.5, 0.05, 0.01, 0.0)]], 
		[14, 1.6, 0.014, "tips", 0.25, 0.45, 30.0, 0.15, [Color(1.0, 0.85, 0.4), Color(1.0, 0.45, 0.08), Color(1.0, 0.3, 0.05, 0.0)]], 
	], 
	"frost": [
		[24, 4.0, 0.022, "cap", 0.04, 0.1, 20.0, -0.02, [Color(0.85, 0.95, 1.0, 0.0), Color(0.85, 0.95, 1.0, 0.9), Color(0.85, 0.95, 1.0, 0.9), Color(0.85, 0.95, 1.0, 0.0)]], 
	], 
	"storm": [
		[20, 0.35, 0.014, "tips", 0.12, 0.3, 180.0, 0.0, [Color(0.8, 0.95, 1.0), Color(0.6, 0.9, 1.0), Color(0.3, 0.6, 1.0, 0.0)]], 
	], 
	"galaxy": [
		[24, 6.0, 0.03, "ring", 0.0, 0.02, 180.0, 0.0, [Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 0.95, 1.0), Color(0.8, 0.6, 1.0, 0.3), Color(1.0, 1.0, 1.0), Color(0.8, 0.6, 1.0, 0.0)]], 
	], 
	"spirit": [
		[24, 2.0, 0.05, "tips", 0.06, 0.12, 20.0, 0.04, [Color(0.5, 1.0, 0.92, 0.0), Color(0.5, 1.0, 0.92, 0.7), Color(0.2, 0.75, 0.75, 0.4), Color(0.2, 0.75, 0.75, 0.0)]], 
	], 
}

var mi: MeshInstance3D
var character: Node3D
var kind: = ""
var tint: = Vector3(-1.0, -1.0, -1.0)
var _centre: = Vector3.ZERO
var _tips: = PackedVector3Array()
var _parts: Array[CPUParticles3D] = []
var _counts: Array[int] = []
var _arcs: MeshInstance3D
var _arc_mesh: ImmediateMesh
var _arc_next: = 0.0
var _level: = -2
var _rs: = 0.0078125
var _t: = 0.0


func setup(model: MeshInstance3D, owner_character: Node3D, fx_kind: String, centre: Vector3, tip_points: PackedVector3Array, fx_tint: = Vector3(-1.0, -1.0, -1.0)) -> void :
	tint = fx_tint
	mi = model
	character = owner_character
	kind = fx_kind
	_centre = centre
	_tips = tip_points
	var mat: = mi.get_active_material(0) as ShaderMaterial
	var rs = mat.get_shader_parameter("rs") if mat != null else null
	_rs = (rs as Vector3).x if rs is Vector3 else 0.0078125
	for e in KINDS.get(kind, []):
		_parts.append(_emitter(e))
		_counts.append(int(e[0]))
	if kind == "storm":
		_arc_mesh = ImmediateMesh.new()
		_arcs = MeshInstance3D.new()
		_arcs.mesh = _arc_mesh
		_arcs.top_level = true
		_arcs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m: = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(0.62, 0.86, 1.0)
		_arcs.material_override = m
		add_child(_arcs)



func _emitter(e: Array) -> CPUParticles3D:
	var p: = CPUParticles3D.new()
	p.amount = maxi(int(e[0]), 1)
	p.lifetime = float(e[1])
	p.randomness = 0.5
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match str(e[3]):
		"tips":
			var pts: = PackedVector3Array()
			for t in _tips:
				pts.append((t - _centre) * _rs)
			if pts.is_empty():
				pts.append(Vector3.ZERO)
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
			p.emission_points = pts
		"cap":
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			p.emission_box_extents = Vector3(0.16, 0.03, 0.16)
			p.position = Vector3(0, -0.22, 0)
		"ring":
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			p.emission_ring_axis = Vector3(0, 1, 0)
			p.emission_ring_radius = 0.24
			p.emission_ring_inner_radius = 0.19
			p.emission_ring_height = 0.22
	p.direction = Vector3(0, 1, 0) if str(e[3]) == "cap" else Vector3(0, -1, 0)
	p.spread = float(e[6])
	p.initial_velocity_min = float(e[4])
	p.initial_velocity_max = float(e[5])
	p.gravity = Vector3(0, float(e[7]), 0)
	p.damping_min = 0.1
	p.damping_max = 0.4
	if kind == "galaxy":
		p.tangential_accel_min = 0.05
		p.tangential_accel_max = 0.12
	var grad: = Gradient.new()
	var cols: Array = e[8]
	var offs: = PackedFloat32Array()
	for k in cols.size():
		offs.append(k / float(cols.size() - 1))
	grad.offsets = offs
	grad.colors = PackedColorArray(cols.map(_tinted))
	p.color_ramp = grad
	var curve: = Curve.new()
	curve.add_point(Vector2(0, 0.5))
	curve.add_point(Vector2(0.2, 1.0))
	curve.add_point(Vector2(1, 0.3))
	p.scale_amount_curve = curve
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var quad: = QuadMesh.new()
	quad.size = Vector2.ONE * float(e[2])
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX if kind in ["frost", "spirit"] else BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_texture = HelmFx._spark()
	quad.material = mat
	p.mesh = quad
	add_child(p)
	return p



func _tinted(c: Color) -> Color:
	if tint.x < 0.0:
		return c
	var t: = Color(tint.x, tint.y, tint.z)
	var k: = c.get_luminance() / maxf(t.get_luminance(), 0.08)
	return Color(t.r * k, t.g * k, t.b * k, c.a)



func _quality() -> int:
	var scene: = get_tree().current_scene if is_inside_tree() else null
	var gfx = scene.get("gfx") if scene != null else null
	return int(gfx.quality) if gfx != null else 2


func _process(delta: float) -> void :
	if mi == null or not is_instance_valid(mi) or character == null or not mi.is_visible_in_tree():
		return
	_t += delta
	var cam: = get_viewport().get_camera_3d()
	var dist: = cam.global_position.distance_to(mi.global_position) if cam != null else 3.0
	var level: = 0 if dist > FAR else _quality()
	if level != _level:
		_level = level
		for i in _parts.size():
			_parts[i].emitting = level >= 1
			_parts[i].amount = maxi(1, int(_counts[i] * (0.4 if level == 1 else (0.7 if level == 2 else 1.0))))
		if _arcs != null:
			_arcs.visible = level >= 2
	if level < 1:
		return

	var t: = mi.global_transform * Transform3D(Basis.from_scale(Vector3(_rs, - _rs, - _rs)), Vector3.ZERO) * W.label_transform(character, HEAD_LABEL)
	global_transform = Transform3D(t.basis.orthonormalized(), t * _centre)
	if _arcs != null and level >= 2 and _t >= _arc_next:
		_arc_next = _t + 0.05 + randf() * 0.12
		_arc(t)



func _arc(t: Transform3D) -> void :
	_arc_mesh.clear_surfaces()
	if _tips.size() < 2 or randf() > 0.7:
		return
	var drawn: = false
	for k in 2:
		var a: Vector3 = t * _tips[randi() % _tips.size()]
		var b: = Vector3.INF
		for o in _tips:
			var q: Vector3 = t * o
			var d: = q.distance_to(a)
			if d > 0.05 and d < 0.3 and randf() < 0.5:
				b = q
				break
		if b == Vector3.INF:
			continue
		if not drawn:
			_arc_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
			drawn = true
		var prev: = a
		for i in range(1, 7):
			var p: = a.lerp(b, i / 6.0)
			if i < 6:
				p += Vector3(randf() - 0.5, randf() - 0.5 + 0.5, randf() - 0.5) * 0.04
			_arc_mesh.surface_add_vertex(prev)
			_arc_mesh.surface_add_vertex(p)
			prev = p
	if drawn:
		_arc_mesh.surface_end()
