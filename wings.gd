extends Node3D







const SHOULDER: = Vector3(0.05, 1.2, -0.13)
const ONTO: = 0.1
const SEG: = [0.34, 0.56, 0.4]

const ARM_ANGLE: = [[-12.0, 30.0], [66.0, 8.0], [-58.0, -10.0]]
const ARM_BACK: = [[48.0, 22.0], [24.0, 8.0], [58.0, -4.0]]
const ARM_R: = [0.055, 0.05, 0.04, 0.02]
const TIP: = 0.75
const FEATHERS: = 24
const WRIST_AT: = 0.63

const DIR_IN: = [-96.0, -98.0]
const DIR_WRIST: = [-92.0, -66.0]
const DIR_OUT: = [-97.0, -8.0]
const RED: = [Color("42050b"), Color("7a0b12"), Color("ad1519")]
const ROWS: = [[0.62, 1.05, 0.0], [0.4, 1.1, 0.35], [0.24, 1.15, 0.7]]

const NODE: = "Wings"
const STYLES: = {"60052": RED}
const TORSO: = 8
const UNITS: = 0.0078125
const NEAR: = 10.0
const FAR: = 60.0
const FAR_OPEN: = 300.0
const OPEN_TIME: = 0.5
const HOLD: = 0.09
const BEAT: = 0.5
const BEAT_RATE: = 7.0
const BEAT_EVERY: = 4.5
const BEAT_FOR: = 1.5
const IDLE_BREATH: = 2.1
const IDLE_OPEN: = 0.07
const IDLE_SWAY: = 0.06
const RUFFLE_FOR: = 1.1
const RUFFLE_MIN: = 6.0
const RUFFLE_MAX: = 13.0
const RUFFLE_OPEN: = 0.22
const IDLE_FAR: = 25.0
const TUCK: = 0.35

static var _meshes: = {}
static var _mat: StandardMaterial3D

var spread: = 0.0
var flap: = 0.0
var character: Node3D
var style: = ""
var _sk: Skeleton3D
var _flying: = false
var _fpa: = 0.0
var _open: = 0.0
var _since: = 0.0
var _beat: = 0.0
var _phase: = 0.0
var _idle: = randf() * TAU * IDLE_BREATH
var _ruffle: = - randf_range(RUFFLE_MIN, RUFFLE_MAX)
var _wait: = 0.0


func _init(colours: Array = RED) -> void :
	_sk = Skeleton3D.new()
	add_child(_sk)
	var skin: = Skin.new()
	for side in 2:
		for i in FEATHERS + 3:
			skin.add_bind(_sk.add_bone("%d_%d" % [side, i]), Transform3D.IDENTITY)
	for plain in [false, true]:
		var mi: = MeshInstance3D.new()
		mi.name = "Plain" if plain else "Mesh"
		mi.mesh = _mesh(colours, plain)
		mi.skin = skin
		mi.custom_aabb = AABB(Vector3(-3, -1, -2.5), Vector3(6, 4.5, 5))
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.visibility_range_begin = NEAR if plain else 0.0
		mi.visibility_range_end = FAR if plain else NEAR
		_sk.add_child(mi)
		mi.skeleton = NodePath("..")
	pose()



static func apply(visual: Node3D, asset: String) -> void :
	var key: = asset.get_slice(":", 1) if asset.begins_with("wings:") else ""
	var old: = visual.get_node_or_null(NODE)
	if old != null:
		if old.style == key:
			return
		visual.remove_child(old)
		old.take_off()
		old.queue_free()
	if not STYLES.has(key):
		if load("res://wing_styles.gd").LOOKS.has(key):
			load("res://wing_styles.gd").wear(visual, key)
		return
	var w: Node3D = load("res://wings.gd").new(STYLES[key])
	w.name = NODE
	w.style = key
	w.character = visual
	visual.add_child(w)



func take_off() -> void :
	character = null



func fly(fpa: float) -> void :
	_flying = true
	_fpa = fpa


func _step_flight(delta: float) -> void :
	var was: = _open
	_open = clampf(_open + (delta if _flying else - delta) / OPEN_TIME, 0.0, 1.0)
	_since = _since + delta if _flying else 0.0
	if (was > 0.0) != (_open > 0.0):
		(_sk.get_node("Plain") as MeshInstance3D).visibility_range_end = FAR_OPEN if _open > 0.0 else FAR
	if _open <= 0.0:
		if was > 0.0:
			_idle = 0.0
			_ruffle = - RUFFLE_MIN
		_step_idle(delta)
		return
	var want: = HOLD
	if _since < 1.6:
		want = BEAT
	else:
		var level: = 1.0 - smoothstep(0.35, 0.6, - _fpa)
		var burst: = BEAT * 0.8 * level if fmod(_since, BEAT_EVERY) < BEAT_FOR else 0.0
		want = maxf(lerpf(HOLD, BEAT, smoothstep(-0.12, 0.25, _fpa)), burst)
	_beat = lerpf(_beat, want, 1.0 - exp(-3.0 * delta))
	_phase = fmod(_phase + delta * lerpf(1.6, BEAT_RATE, inverse_lerp(HOLD, BEAT, clampf(_beat, HOLD, BEAT))), TAU)
	spread = smoothstep(0.0, 1.0, _open) * (1.0 - TUCK * smoothstep(0.4, 0.9, - _fpa))
	flap = sin(_phase) * _beat * _open
	_flying = false
	pose()



func _step_idle(delta: float) -> void :
	_flying = false
	if character == null:
		return
	_idle += delta
	_ruffle += delta
	if _ruffle > RUFFLE_FOR:
		_ruffle = - randf_range(RUFFLE_MIN, RUFFLE_MAX)
	_wait += delta
	var cam: = get_viewport().get_camera_3d() if is_visible_in_tree() else null
	if cam == null:
		return
	var away: = cam.global_position.distance_to(global_position)
	if away > IDLE_FAR or _wait < (0.1 if away > NEAR else 0.03):
		return
	_wait = 0.0
	var shake: = sin(PI * _ruffle / RUFFLE_FOR) if _ruffle > 0.0 else 0.0
	spread = IDLE_OPEN * (0.5 - 0.5 * cos(_idle / IDLE_BREATH)) + RUFFLE_OPEN * shake
	flap = IDLE_SWAY * sin(_idle / IDLE_BREATH * 0.7) + 0.1 * shake * sin(_ruffle * 26.0)
	pose()


func _process(delta: float) -> void :
	_step_flight(delta)
	if character == null or not is_instance_valid(character):
		return
	visible = character._npc_form == null
	if not is_visible_in_tree():
		return

	var cache: = Transform3D(Basis.from_scale(Vector3(UNITS, - UNITS, - UNITS)), Vector3.ZERO)
	var lift: Vector3 = character.mi.position if character.mi != null else Vector3.ZERO
	_seat(Transform3D(Basis.IDENTITY, lift) * cache * preload("res://weapon_skin_fx.gd").label_transform(character, TORSO) * cache.affine_inverse() * Transform3D(Basis.IDENTITY, Vector3(0, 0, ONTO * (1.0 - clampf(spread, 0.0, 1.0)))))



func _seat(torso: Transform3D) -> void :
	transform = torso


static func _dir(angle: float, back: float, side: float) -> Vector3:
	var a: = deg_to_rad(angle)
	var y: = deg_to_rad(back)
	return Vector3(cos(a) * cos(y) * side, sin(a), - cos(a) * sin(y))



func pose() -> void :
	var s: = clampf(spread, 0.0, 1.0)
	var tips: = []
	for side in 2:
		var sg: = 1.0 if side == 0 else -1.0
		var at: Array[Vector3] = [Vector3(SHOULDER.x * sg, SHOULDER.y, SHOULDER.z)]
		var backs: Array[float] = []
		for k in 3:
			var back: float = lerpf(ARM_BACK[k][0], ARM_BACK[k][1], s) - rad_to_deg(flap) * (0.7 + 0.25 * k)
			var d: = _dir(lerpf(ARM_ANGLE[k][0], ARM_ANGLE[k][1], s), back, sg)
			at.append(at[k] + d * float(SEG[k]))
			backs.append(back)
			_bone(side, FEATHERS + k, at[k], d, back, sg)
		tips.append(at[3] + _dir(lerpf(DIR_OUT[0], DIR_OUT[1], s), backs[2], sg) * TIP)
		for i in FEATHERS:
			var f: = float(i) / (FEATHERS - 1)
			var along: = 0.3 + 2.7 * f
			var k: = mini(int(along), 2)
			var u: = along - k
			var inner: = f < WRIST_AT
			var t: = f / WRIST_AT if inner else (f - WRIST_AT) / (1.0 - WRIST_AT)
			var from: Array = DIR_IN if inner else DIR_WRIST
			var to: Array = DIR_WRIST if inner else DIR_OUT
			var angle: = lerpf(lerpf(from[0], to[0], t), lerpf(from[1], to[1], t), s)

			var back: = lerpf(backs[maxi(k - 1, 0)], backs[k], u + 0.5) if u < 0.5 else lerpf(backs[k], backs[mini(k + 1, 2)], u - 0.5)
			_bone(side, i, at[k].lerp(at[k + 1], u), _dir(angle, back, sg), back, sg, f)


	set_meta("tips", tips)



func _bone(side: int, i: int, p: Vector3, d: Vector3, back: float, sg: float, f: = 0.0) -> void :
	var y: = deg_to_rad(back)
	var n: = Vector3( - sin(y) * sg, 0.0, - cos(y))
	var x: = d.cross(n).normalized()
	_sk.set_bone_pose(side * (FEATHERS + 3) + i, Transform3D(Basis(x, d, x.cross(d)), p + n * 0.03 * f))




static func _mesh(colours: Array, plain: bool) -> ArrayMesh:
	var key: = str(colours) + str(plain)
	if _meshes.has(key):
		return _meshes[key]
	var rng: = RandomNumberGenerator.new()
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for side in 2:
		rng.seed = 7
		var base: = side * (FEATHERS + 3)
		for i in FEATHERS:
			var f: = float(i) / (FEATHERS - 1)
			var length: = lerpf(0.5, 0.82, smoothstep(0.0, 0.5, f)) + 0.26 * smoothstep(0.45, 0.8, f) - 0.3 * smoothstep(0.85, 1.0, f)
			length *= rng.randf_range(0.94, 1.06)
			var width: = lerpf(0.085, 0.07, f)
			_feather(st, rng, base + i, length, width, 0.0, rng.randf_range(0.0, 0.3), colours, rng.randf_range(-0.05, 0.05), 0.0, 0.0)
			for r in (2 if plain else ROWS.size()):
				for face in [1.0, -1.0]:
					for shift in ([0.0] if plain else [-0.03, 0.03]):
						_feather(st, rng, base + i, length * float(ROWS[r][0]) * rng.randf_range(0.85, 1.12), width * float(ROWS[r][1]), 
							face * (0.014 + 0.011 * r), float(ROWS[r][2]) + rng.randf_range(-0.15, 0.2), colours, rng.randf_range(-0.14, 0.14), shift, 0.0)
		for k in 3:
			_limb(st, base + FEATHERS + k, float(SEG[k]), float(ARM_R[k]), float(ARM_R[k + 1]), colours)
			var count: = 4 if plain else (10 if k == 1 else 7)
			for j in count:
				for face in [1.0, -1.0]:
					var start: = float(SEG[k]) * (j + rng.randf()) / count - 0.06
					_feather(st, rng, base + FEATHERS + k, rng.randf_range(0.15, 0.2), 0.05, face * 0.045, rng.randf_range(0.6, 1.0), colours, 
						rng.randf_range(-0.2, 0.2), rng.randf_range(-0.03, 0.03), start)
	st.generate_normals()
	var m: = st.commit()
	m.surface_set_material(0, _material())
	_meshes[key] = m
	return m


static func _material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 1.0
		_mat.metallic_specular = 0.1
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mat



static func _feather(st: SurfaceTool, rng: RandomNumberGenerator, bone: int, length: float, width: float, lift: float, bright: float, colours: Array, lean: float, shift: float, start: float) -> void :
	var sections: = [[0.0, 0.45], [0.3, 0.95], [0.7, 0.85], [0.9, 0.45], [1.0, 0.0]] if length > 0.3 else [[0.0, 0.6], [0.55, 1.0], [1.0, 0.0]]
	var curve: = rng.randf_range(0.03, 0.07) * length
	var rib: = 0.008 * (signf(lift) if lift != 0.0 else 1.0)
	var pts: = []
	var cols: Array[Color] = []
	for sec in sections:
		var v: float = sec[0]
		var c: = Vector3(shift + lean * length * v + curve * v * v * 1.6, start + length * v, lift * (1.0 - 0.45 * v))
		var w: float = width * float(sec[1])
		pts.append([c - Vector3(w, 0, 0), c + Vector3(0, 0, rib), c + Vector3(w, 0, 0)])
		var b: = clampf(0.15 + 0.6 * v * v + 0.45 * bright, 0.0, 1.0)
		var lo: Color = colours[0] if b < 0.5 else colours[1]
		var hi: Color = colours[1] if b < 0.5 else colours[2]
		cols.append(lo.lerp(hi, b * 2.0 if b < 0.5 else b * 2.0 - 1.0))
	for s in sections.size() - 1:
		for h in 2:
			var shade: = 1.0 if h == 0 else 0.86
			for q in [[s, h], [s + 1, h], [s + 1, h + 1], [s, h], [s + 1, h + 1], [s, h + 1]]:
				_vertex(st, bone, pts[q[0]][q[1]], cols[q[0]] * shade)


static func _limb(st: SurfaceTool, bone: int, length: float, r0: float, r1: float, colours: Array) -> void :
	for a in 6:
		var p: = Vector2.from_angle(TAU * a / 6.0)
		var q: = Vector2.from_angle(TAU * (a + 1) / 6.0)
		var quad: = [Vector3(p.x * r0, 0, p.y * r0), Vector3(p.x * r1, length, p.y * r1), Vector3(q.x * r1, length, q.y * r1), Vector3(q.x * r0, 0, q.y * r0)]
		for k in [0, 1, 2, 0, 2, 3]:
			_vertex(st, bone, quad[k], colours[1])


static func _vertex(st: SurfaceTool, bone: int, p: Vector3, c: Color) -> void :
	c.a = 1.0
	st.set_color(c)
	st.set_bones(PackedInt32Array([bone, 0, 0, 0]))
	st.set_weights(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
	st.add_vertex(p)
