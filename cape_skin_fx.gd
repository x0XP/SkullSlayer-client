extends Node3D









const W: = preload("res://weapon_skin_fx.gd")
const FAR: = 25.0
const MOVING: = 0.4
const JUMP: = 2.5


const STYLES: = {
	"reaper": {"amount": 16, "life": 1.2, "size": 0.11, "speed": [0.01, 0.07], "rise": 0.05, 
		"steps": [[0.0, Color(0.45, 0.75, 1.0, 0.0)], [0.15, Color(0.5, 0.8, 1.0, 0.5)], [0.6, Color(0.3, 0.55, 1.0, 0.28)], 
			[1.0, Color(0.15, 0.3, 0.9, 0.0)]]}, 
}

var mi: MeshInstance3D
var character: Node3D
var style: = ""
var _p: GPUParticles3D
var _level: = -2
var _last: = Vector3.ZERO
var _have_last: = false


func setup(model: MeshInstance3D, owner_character: Node3D, cape_style: String) -> void :
	mi = model
	character = owner_character
	style = cape_style
	var s: Dictionary = STYLES.get(style, STYLES["reaper"])
	_p = GPUParticles3D.new()
	_p.amount = int(s["amount"])
	_p.lifetime = float(s["life"])
	_p.local_coords = false
	_p.emitting = false
	_p.position = Vector3(0, 0.66, -0.2)
	_p.visibility_aabb = AABB(Vector3(-4, -2, -4), Vector3(8, 6, 8))
	_p.draw_order = GPUParticles3D.DRAW_ORDER_INDEX
	var pm: = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.19, 0.4, 0.03)
	pm.direction = Vector3(0, 1, -0.4)
	pm.spread = 40.0
	pm.initial_velocity_min = float(s["speed"][0])
	pm.initial_velocity_max = float(s["speed"][1])
	pm.gravity = Vector3(0, float(s["rise"]), 0)
	pm.scale_min = 0.7
	pm.scale_max = 1.3
	var grad: = Gradient.new()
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
	_p.process_material = pm
	var quad: = QuadMesh.new()
	quad.size = Vector2(float(s["size"]), float(s["size"]))
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_texture = W._soft()
	mat.albedo_color = Color(0.9, 1.0, 1.3)
	quad.material = mat
	_p.draw_pass_1 = quad
	add_child(_p)



func cape_skin() -> String:
	return style



static func _quality(n: Node) -> int:
	var scene: = n.get_tree().current_scene if n.is_inside_tree() else null
	var gfx = scene.get("gfx") if scene != null else null
	return int(gfx.quality) if gfx != null else 2


func _process(delta: float) -> void :
	if mi == null or not is_instance_valid(mi) or _p == null or delta <= 0.0:
		return
	var here: = mi.global_position
	var step: = here.distance_to(_last) if _have_last else 0.0
	_last = here
	_have_last = true
	var cam: = get_viewport().get_camera_3d()
	var far: = cam != null and cam.global_position.distance_to(here) > FAR
	var level: = -1 if ( not mi.is_visible_in_tree() or far) else _quality(self)
	if level != _level:
		_level = level
		_p.amount_ratio = 0.4 if level == 0 else 1.0
	_p.emitting = level >= 0 and step < JUMP and step / delta > MOVING
