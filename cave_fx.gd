extends Node3D



const EMBER_COUNTS: = [72, 120, 180, 240]
const MOTE_COUNTS: = [0, 12, 20, 28]
const ASH_COUNTS: = [0, 0, 36, 52]

var embers: GPUParticles3D
var motes: GPUParticles3D
var ash: GPUParticles3D
var _quality: = -1


func _ready() -> void :
	embers = _make(EMBER_COUNTS[2], 7.0, Vector3(30, 0.4, 30), 0.07, Vector3(0.18, 0.5, 0.05), 0.5, 1.9, [
		[0.0, Color(1.0, 0.85, 0.35, 0.0)], [0.08, Color(1.0, 0.72, 0.22, 1.0)], [0.55, Color(1.0, 0.32, 0.06, 0.8)], 
		[1.0, Color(0.45, 0.05, 0.0, 0.0)]], true)
	motes = _make(MOTE_COUNTS[2], 10.0, Vector3(30, 0.4, 30), 0.34, Vector3(0.1, 0.1, 0.0), 0.25, 0.7, [
		[0.0, Color(1.0, 0.45, 0.1, 0.0)], [0.3, Color(1.0, 0.4, 0.08, 0.22)], [1.0, Color(0.6, 0.1, 0.0, 0.0)]], true)
	ash = _make(ASH_COUNTS[2], 12.0, Vector3(30, 9.0, 30), 0.05, Vector3(0.3, -0.25, 0.1), 0.0, 0.2, [
		[0.0, Color(0.5, 0.45, 0.42, 0.0)], [0.2, Color(0.55, 0.5, 0.46, 0.55)], [1.0, Color(0.3, 0.27, 0.25, 0.0)]], false)
	for p in [embers, motes, ash]:
		add_child(p)
		p.emitting = false


func _make(amount: int, life: float, extents: Vector3, size: float, gravity: Vector3, v_min: float, v_max: float, 
		ramp: Array, additive: bool) -> GPUParticles3D:
	var p: = GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life

	p.preprocess = 0.0
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-45, -5, -45), Vector3(90, 40, 90))
	p.draw_order = GPUParticles3D.DRAW_ORDER_INDEX
	var pm: = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 28.0
	pm.initial_velocity_min = v_min
	pm.initial_velocity_max = v_max
	pm.gravity = gravity

	pm.turbulence_enabled = false
	pm.scale_min = 0.6
	pm.scale_max = 1.5
	var grad: = Gradient.new()
	var offsets: = PackedFloat32Array()
	var colors: = PackedColorArray()
	for stop in ramp:
		offsets.append(float(stop[0]))
		colors.append(stop[1])
	grad.offsets = offsets
	grad.colors = colors
	var tex: = GradientTexture1D.new()
	tex.gradient = grad
	pm.color_ramp = tex
	p.process_material = pm
	var quad: = QuadMesh.new()
	quad.size = Vector2(size, size)
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_color = Color(1.6, 1.4, 1.2) if additive else Color(1, 1, 1)
	quad.material = mat
	p.draw_pass_1 = quad
	return p


func update(inside: bool, at: Vector3, quality: int) -> void :
	position = at
	if embers == null:
		return
	quality = clampi(quality, 0, 3)
	if quality != _quality:
		_quality = quality

		embers.amount = EMBER_COUNTS[quality]
		motes.amount = maxi(1, MOTE_COUNTS[quality])
		ash.amount = maxi(1, ASH_COUNTS[quality])
	embers.emitting = inside
	motes.emitting = inside and MOTE_COUNTS[quality] > 0
	ash.emitting = inside and ASH_COUNTS[quality] > 0
	embers.visible = inside
	motes.visible = motes.emitting
	ash.visible = ash.emitting
	visible = inside
