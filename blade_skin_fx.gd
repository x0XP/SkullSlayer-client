extends Node3D












const W: = preload("res://weapon_skin_fx.gd")
const FAR: = 20.0
const HAND_LABEL: = 50
const EDGE_POINTS: = 6


const STYLES: = {
	"hexstone": {"amount": 10, "life": 0.8, "size": 0.035, "speed": [0.04, 0.16], "gravity": 0.05, 
		"steps": [[0.0, Color(0.95, 0.85, 1.0)], [0.25, Color(0.72, 0.42, 1.0)], [0.6, Color(0.45, 0.15, 0.85)]], 
		"arc": [Color(0.82, 0.62, 1.0), Color(1.0, 0.78, 1.0), Color(0.5, 0.16, 0.95)]}, 
}

var mi: MeshInstance3D
var character: Node3D
var style: = ""
var _points: Array = []
var _p: GPUParticles3D
var _level: = -2
var _at: = 0




static func points(data: Dictionary) -> Array:
	var pos: Array = data.get("pos", [])
	var n: = pos.size() / 3
	if n == 0:
		return []
	var z0: = 1000000000.0
	var z1: = -1000000000.0
	for i in n:
		z0 = minf(z0, float(pos[i * 3 + 2]))
		z1 = maxf(z1, float(pos[i * 3 + 2]))
	var blade_from: = z1 - (z1 - z0) * 0.4
	var best: = []
	best.resize(EDGE_POINTS)
	for i in n:
		var z: = float(pos[i * 3 + 2])
		if z > blade_from:
			continue
		var k: = clampi(int((blade_from - z) / maxf(blade_from - z0, 1.0) * EDGE_POINTS), 0, EDGE_POINTS - 1)
		var p: = Vector3(float(pos[i * 3]), float(pos[i * 3 + 1]), z)
		if best[k] == null or p.y > (best[k] as Vector3).y:
			best[k] = p
	return best.filter( func(p): return p != null)


func setup(model: MeshInstance3D, owner_character: Node3D, skin_style: String, edge: Array) -> void :
	mi = model
	character = owner_character
	style = skin_style
	_points = edge
	var s: Dictionary = STYLES.get(style, STYLES["hexstone"])
	_p = _emitter(int(s["amount"]), float(s["life"]), float(s["size"]), s["speed"], float(s["gravity"]), s["steps"])
	_p.local_coords = false
	_p.emitting = false
	add_child(_p)



func blade_skin() -> String:
	return style



static func _twinkle() -> CurveTexture:
	var c: = Curve.new()
	c.add_point(Vector2(0.0, 0.2))
	c.add_point(Vector2(0.15, 1.0))
	c.add_point(Vector2(0.4, 0.35))
	c.add_point(Vector2(0.6, 0.85))
	c.add_point(Vector2(1.0, 0.0))
	var t: = CurveTexture.new()
	t.curve = c
	return t


static func _ramp(steps: Array) -> GradientTexture1D:
	var grad: = Gradient.new()
	grad.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offs: = PackedFloat32Array()
	var cols: = PackedColorArray()
	for st in steps:
		offs.append(float(st[0]))
		cols.append(st[1])
	grad.offsets = offs
	grad.colors = cols
	var ramp: = GradientTexture1D.new()
	ramp.gradient = grad
	return ramp


static func _quad(size: float) -> QuadMesh:
	var quad: = QuadMesh.new()
	quad.size = Vector2(size, size)
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_texture = W._soft()
	mat.albedo_color = Color(1.5, 1.3, 1.6)
	quad.material = mat
	return quad


static func _emitter(amount: int, life: float, size: float, speed: Array, gravity: float, steps: Array) -> GPUParticles3D:
	var p: = GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.visibility_aabb = AABB(Vector3(-4, -3, -4), Vector3(8, 7, 8))
	var pm: = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.02
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = float(speed[0])
	pm.initial_velocity_max = float(speed[1])
	pm.gravity = Vector3(0, gravity, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	pm.color_ramp = _ramp(steps)
	pm.scale_curve = _twinkle()
	p.process_material = pm
	p.draw_pass_1 = _quad(size)
	return p



static func _quality(n: Node) -> int:
	var scene: = n.get_tree().current_scene if n.is_inside_tree() else null
	var gfx = scene.get("gfx") if scene != null else null
	return int(gfx.quality) if gfx != null else 2


func _process(_delta: float) -> void :
	if mi == null or not is_instance_valid(mi) or character == null or _points.is_empty():
		return
	var cam: = get_viewport().get_camera_3d()
	var far: = cam != null and cam.global_position.distance_to(mi.global_position) > FAR
	var level: = -1 if ( not mi.is_visible_in_tree() or far) else _quality(self)
	if level != _level:
		_level = level
		_p.emitting = level >= 0
		_p.amount_ratio = 0.35 if level == 0 else 1.0
	if level < 0:
		return
	_at = (_at + 1) % _points.size()
	var q: Vector3 = W.label_transform(character, HAND_LABEL) * (_points[_at] as Vector3)
	var mat: = mi.get_active_material(0) as ShaderMaterial
	var rs: Vector3 = mat.get_shader_parameter("rs") if mat != null else Vector3(0.0078125, 0.0078125, 0.0078125)
	_p.global_position = mi.global_transform * (Vector3(q.x, - q.y, - q.z) * rs)



static func blade_of(node: Object) -> String:
	if node == null:
		return ""
	var ch: Object = node if node.has_method("blade_skin") else node.get("character")
	return str(ch.blade_skin()) if ch != null and ch.has_method("blade_skin") else ""





static func arc_tint(node: Object) -> Array:
	var style: = blade_of(node)
	if style == "" or not (node is Node) or not (node as Node).is_inside_tree():
		return []
	var scene: = (node as Node).get_tree().current_scene
	var items_ui = scene.get("items_ui") if scene != null else null
	if items_ui != null and bool(items_ui.get("cos_off")):
		return []
	var a: Array = (STYLES.get(style, STYLES["hexstone"]) as Dictionary)["arc"]
	return [a[0], a[1], a[2], _quality(node as Node) >= 1]




static func sparkle_arc(parent: Node3D, yaw: float, reach: float, arc: float, delay: float, offset: float) -> void :
	var cam: = parent.get_viewport().get_camera_3d() if parent.is_inside_tree() else null
	if cam != null and cam.global_position.distance_to(parent.global_position) > FAR:
		return
	var n: = 3 if _quality(parent) == 0 else 8
	var s: Dictionary = STYLES["hexstone"]
	var pts: = PackedVector3Array()
	var dirs: = PackedVector3Array()
	var turn: = yaw + parent.global_rotation.y
	var thrust: = arc < 1.3
	for i in n:
		var t: = (float(i) + 0.5) / n
		var a: = turn + (t - 0.5) * arc
		var d: = Vector3(sin(a), 0, cos(a))
		if thrust:
			d = Vector3(sin(turn), 0, cos(turn))
			pts.append(parent.global_position + Vector3(0, 0.9, 0) + d * lerpf(offset * 0.5 + 0.3, reach, t))
			dirs.append((d + Vector3(0, 0.4, 0)).normalized())
		else:
			pts.append(parent.global_position + Vector3(sin(turn) * offset, 0.9, cos(turn) * offset) + d * reach * 0.8)
			dirs.append((d.cross(Vector3.UP) + Vector3(0, 0.3, 0)).normalized())
	var p: = CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = n
	p.lifetime = 0.6
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_DIRECTED_POINTS
	p.emission_points = pts
	p.emission_normals = dirs
	p.spread = 25.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.1
	p.gravity = Vector3(0, -0.4, 0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.4
	p.color_ramp = _ramp(s["steps"]).gradient
	p.scale_amount_curve = _twinkle().curve
	p.mesh = _quad(float(s["size"]))
	p.emitting = false
	parent.add_child(p)
	p.global_position = Vector3.ZERO
	p.global_rotation = Vector3.ZERO
	p.finished.connect(p.queue_free)
	var tw: = p.create_tween()
	tw.tween_interval(maxf(delay, 0.001))
	tw.tween_callback( func(): p.emitting = true)
