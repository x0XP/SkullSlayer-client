extends Node3D










const W: = preload("res://weapon_skin_fx.gd")
const FAR: = 20.0
const LASH: = [51, 53, 54, 55, 64, 63, 62, 61]


const STYLES: = {
	"dread": {"amount": 8, "life": 1.3, "size": 0.12, "speed": [0.03, 0.12], "gravity": 0.18, "add": false, 
		"steps": [[0.0, Color(0.32, 0.02, 0.04, 0.55)], [0.5, Color(0.16, 0.02, 0.03, 0.4)], [0.8, Color(0.06, 0.02, 0.03, 0.25)]]}, 
	"bone": {"amount": 8, "life": 1.5, "size": 0.025, "speed": [0.02, 0.1], "gravity": -0.25, "add": false, 
		"steps": [[0.0, Color(0.88, 0.84, 0.74, 0.9)], [0.6, Color(0.7, 0.66, 0.58, 0.6)]]}, 
	"arcane": {"amount": 12, "life": 1.0, "size": 0.04, "speed": [0.08, 0.25], "gravity": 0.12, "add": true, 
		"steps": [[0.0, Color(0.85, 0.7, 1.0)], [0.3, Color(0.55, 0.2, 1.0)], [0.7, Color(0.3, 0.08, 0.7)]]}, 
	"venom": {"amount": 10, "life": 0.6, "size": 0.03, "speed": [0.0, 0.05], "gravity": -2.4, "add": true, 
		"steps": [[0.0, Color(0.7, 1.0, 0.3)], [0.4, Color(0.35, 0.9, 0.08)], [0.8, Color(0.15, 0.45, 0.04)]]}, 
	"magma": {"amount": 14, "life": 0.9, "size": 0.03, "speed": [0.2, 0.6], "gravity": 0.6, "add": true, 
		"steps": [[0.0, Color(1.0, 0.75, 0.3)], [0.3, Color(1.0, 0.42, 0.06)], [0.65, Color(0.9, 0.1, 0.03)]]}, 
	"void": {"amount": 10, "life": 1.2, "size": 0.045, "speed": [0.05, 0.18], "gravity": 0.0, "add": false, 
		"steps": [[0.0, Color(0.6, 0.35, 1.0, 0.9)], [0.35, Color(0.25, 0.1, 0.5, 0.8)], [0.75, Color(0.06, 0.03, 0.1, 0.6)]]}, 
}

var mi: MeshInstance3D
var character: Node3D
var _points: = {}
var _p: GPUParticles3D
var _level: = -2
var _at: = 0



static func points(data: Dictionary) -> Dictionary:
	var pos: Array = data.get("pos", [])
	var lab: Array = data.get("label", [])
	var sums: = {}
	var counts: = {}
	for i in lab.size():
		var l: = int(lab[i])
		if not (l in LASH) or i * 3 + 2 >= pos.size():
			continue
		sums[l] = sums.get(l, Vector3.ZERO) + Vector3(float(pos[i * 3]), float(pos[i * 3 + 1]), float(pos[i * 3 + 2]))
		counts[l] = int(counts.get(l, 0)) + 1
	var out: = {}
	for l in sums:
		out[l] = sums[l] / float(counts[l])
	return out


func setup(model: MeshInstance3D, owner_character: Node3D, style: String, joint_points: Dictionary) -> void :
	mi = model
	character = owner_character
	_points = joint_points
	var s: Dictionary = STYLES.get(style, STYLES["arcane"])
	_p = GPUParticles3D.new()
	_p.amount = int(s["amount"])
	_p.lifetime = float(s["life"])
	_p.local_coords = false
	_p.visibility_aabb = AABB(Vector3(-4, -3, -4), Vector3(8, 7, 8))
	var pm: = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.04
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = float(s["speed"][0])
	pm.initial_velocity_max = float(s["speed"][1])
	pm.gravity = Vector3(0, float(s["gravity"]), 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	var grad: = Gradient.new()
	grad.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offs: = PackedFloat32Array()
	var cols: = PackedColorArray()
	for st in s["steps"]:
		offs.append(float(st[0]))
		cols.append(st[1])
	grad.offsets = offs
	grad.colors = cols
	var ramp: = GradientTexture1D.new()
	ramp.gradient = grad
	pm.color_ramp = ramp
	var fade: = Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(0.7, 0.8))
	fade.add_point(Vector2(1, 0))
	var fade_tex: = CurveTexture.new()
	fade_tex.curve = fade
	pm.scale_curve = fade_tex
	_p.process_material = pm
	var quad: = QuadMesh.new()
	quad.size = Vector2(float(s["size"]), float(s["size"]) * (1.8 if style == "venom" else 1.0))
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if s["add"] else BaseMaterial3D.BLEND_MODE_MIX
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_texture = W._soft()
	mat.albedo_color = Color(1.5, 1.3, 1.5) if s["add"] else Color(1, 1, 1)
	quad.material = mat
	_p.draw_pass_1 = quad
	_p.emitting = false
	add_child(_p)



func _quality() -> int:
	var scene: = get_tree().current_scene if is_inside_tree() else null
	var gfx = scene.get("gfx") if scene != null else null
	return int(gfx.quality) if gfx != null else 2


func _process(_delta: float) -> void :
	if mi == null or not is_instance_valid(mi) or character == null or _points.is_empty():
		return
	var cam: = get_viewport().get_camera_3d()
	var far: = cam != null and cam.global_position.distance_to(mi.global_position) > FAR
	var level: = -1 if ( not mi.is_visible_in_tree() or far) else _quality()
	if level != _level:
		_level = level
		_p.emitting = level >= 0
		_p.amount_ratio = 0.35 if level == 0 else 1.0
	if level < 0:
		return
	_at = (_at + 1) % LASH.size()
	var label: int = LASH[_at]
	if not _points.has(label):
		return
	var q: Vector3 = W.label_transform(character, label) * (_points[label] as Vector3)
	var mat: = mi.get_active_material(0) as ShaderMaterial
	var rs: Vector3 = mat.get_shader_parameter("rs") if mat != null else Vector3(0.0078125, 0.0078125, 0.0078125)
	_p.global_position = mi.global_transform * (Vector3(q.x, - q.y, - q.z) * rs)
