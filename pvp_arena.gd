extends Node3D






const ORIGIN: = Vector2i(672, 672)
const SIZE: = 24
const REGION: = Vector2i(10, 10)
const WALL_H: = 0.7


const ROOMS: = 16
const ROOM_STEP: = 128

const FLOOR_SHADER: = "\r\nshader_type spatial;\r\n// Worn stone slabs, two tiles wide, a ring and a centre mark like a duelling floor. All procedural (no texture files).\r\nvarying vec3 wp;\r\n\r\nfloat hash(vec2 p) {\r\n\treturn fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);\r\n}\r\n\r\nfloat noise(vec2 p) {\r\n\tvec2 i = floor(p);\r\n\tvec2 f = fract(p);\r\n\tf = f * f * (3.0 - 2.0 * f);\r\n\treturn mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);\r\n}\r\n\r\nuniform vec2 centre = vec2(0.0);\r\nuniform float half_size = 12.0;\r\n\r\nvoid vertex() {\r\n\twp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\r\n}\r\n\r\nvoid fragment() {\r\n\tvec2 p = wp.xz;\r\n\tvec2 slab = floor(p * 0.5);\r\n\tvec2 f = fract(p * 0.5);\r\n\tfloat edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));\r\n\tfloat joint = smoothstep(0.0, 0.035, edge);                 // the gaps between the slabs\r\n\tfloat tone = 0.80 + 0.30 * hash(slab) + 0.16 * (noise(p * 3.1) - 0.5) + 0.10 * (noise(p * 13.0) - 0.5);\r\n\tvec3 stone = vec3(0.150, 0.145, 0.160) * tone;\r\n\tfloat r = length(p - centre);\r\n\tfloat ring = smoothstep(0.10, 0.0, abs(r - half_size * 0.78)) + smoothstep(0.08, 0.0, abs(r - 2.2));\r\n\tstone = mix(stone, vec3(0.34, 0.24, 0.10), clamp(ring, 0.0, 1.0) * 0.75);\r\n\tALBEDO = stone * mix(0.35, 1.0, joint);\r\n\tROUGHNESS = mix(0.95, 0.72, joint * (0.5 + 0.5 * noise(p * 2.0)));\r\n\tSPECULAR = 0.4;\r\n}\r\n"







































var _fires: Array = []
var _t: = 0.0
var _player: Node
var _floor_mat: ShaderMaterial
var _mid: = Vector3.ZERO
var _room: = 0


static func centre_tile() -> Vector2:
	return Vector2(ORIGIN.x + SIZE * 0.5, ORIGIN.y + SIZE * 0.5)



static func contains(east: float, north: float, margin: = 40.0) -> bool:
	var room: = room_of(north)
	if room < 0 or room >= ROOMS:
		return false
	var n: = north - room * ROOM_STEP
	return east > ORIGIN.x - margin and east < ORIGIN.x + SIZE + margin and n > ORIGIN.y - margin and n < ORIGIN.y + SIZE + margin



static func room_of(north: float) -> int:
	return floori((north - 640.0) / float(ROOM_STEP))


func setup(player: Node) -> void :
	_player = player

	var flags: Array = []
	flags.resize(64 * 64)
	for lx in 64:
		for ly in 64:
			var tx: = REGION.x * 64 + lx
			var ty: = REGION.y * 64 + ly
			var inside: = tx >= ORIGIN.x and tx < ORIGIN.x + SIZE and ty >= ORIGIN.y and ty < ORIGIN.y + SIZE
			flags[lx * 64 + ly] = 0 if inside else 16
	var heights: Array = []
	heights.resize(65 * 65)
	heights.fill(0.0)
	for room in ROOMS:
		player._add_region({"rx": REGION.x, "ry": REGION.y + room * (ROOM_STEP / 64), "level": 0, "flags": flags, "heights": heights})


func _build() -> void :
	var c: = centre_tile()
	var mid: = Vector3(c.x, 0.0, - c.y)

	var floor_mesh: = PlaneMesh.new()
	floor_mesh.size = Vector2(SIZE, SIZE)
	var fm: = ShaderMaterial.new()
	var sh: = Shader.new()
	sh.code = FLOOR_SHADER
	fm.shader = sh
	fm.set_shader_parameter("centre", Vector2(mid.x, mid.z))
	_floor_mat = fm
	_mid = mid
	fm.set_shader_parameter("half_size", SIZE * 0.5)
	var floor_mi: = MeshInstance3D.new()
	floor_mi.mesh = floor_mesh
	floor_mi.material_override = fm
	floor_mi.position = mid
	add_child(floor_mi)

	var around: = MeshInstance3D.new()
	var am: = PlaneMesh.new()
	am.size = Vector2(240, 240)
	around.mesh = am
	var dark: = StandardMaterial3D.new()
	dark.albedo_color = Color(0.035, 0.035, 0.045)
	dark.roughness = 1.0
	around.material_override = dark
	around.position = mid + Vector3(0, -0.06, 0)
	add_child(around)

	var stone: = StandardMaterial3D.new()
	stone.albedo_color = Color(0.15, 0.145, 0.16)
	stone.roughness = 0.9
	var half: = SIZE * 0.5
	for side in 4:
		var wall: = MeshInstance3D.new()
		var box: = BoxMesh.new()
		box.size = Vector3(SIZE + 1.0, WALL_H, 0.5)
		wall.mesh = box
		wall.material_override = stone
		var off: = Vector3(0, WALL_H * 0.5, half + 0.25).rotated(Vector3.UP, side * PI * 0.5)
		wall.position = mid + off
		wall.rotation.y = side * PI * 0.5
		add_child(wall)
	var metal: = StandardMaterial3D.new()
	metal.albedo_color = Color(0.1, 0.09, 0.09)
	metal.roughness = 0.5
	metal.metallic = 0.7
	var flame: = StandardMaterial3D.new()
	flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.albedo_color = Color(3.2, 1.15, 0.22)
	for k in 8:
		var ang: = k * PI * 0.25
		var reach: = (half + 0.25) / maxf(absf(cos(ang)), absf(sin(ang)))
		var at: = mid + Vector3(sin(ang), 0, cos(ang)) * reach
		var pillar: = MeshInstance3D.new()
		var pb: = BoxMesh.new()
		pb.size = Vector3(0.9, 2.2, 0.9)
		pillar.mesh = pb
		pillar.material_override = stone
		pillar.position = at + Vector3(0, 1.1, 0)
		add_child(pillar)
		var bowl: = MeshInstance3D.new()
		var cyl: = CylinderMesh.new()
		cyl.top_radius = 0.55
		cyl.bottom_radius = 0.3
		cyl.height = 0.35
		bowl.mesh = cyl
		bowl.material_override = metal
		bowl.position = at + Vector3(0, 2.38, 0)
		add_child(bowl)
		var fire: = MeshInstance3D.new()
		var sph: = SphereMesh.new()
		sph.radius = 0.26
		sph.height = 0.75
		fire.mesh = sph
		fire.material_override = flame
		fire.position = at + Vector3(0, 2.85, 0)
		fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fire)
		var l: = OmniLight3D.new()
		l.light_color = Color(1.0, 0.62, 0.28)
		l.light_energy = 2.2
		l.omni_range = 17.0
		l.omni_attenuation = 1.3
		l.shadow_enabled = k % 2 == 0 and not (RenderingServer.get_current_rendering_method() == "gl_compatibility")
		l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		l.position = at + Vector3(0, 3.0, 0) - Vector3(sin(ang), 0, cos(ang)) * 0.6
		add_child(l)
		_fires.append([l, 2.2, k * 1.7, fire])

	var key: = SpotLight3D.new()
	key.light_color = Color(0.62, 0.72, 1.0)
	key.light_energy = 1.3
	key.spot_range = 70.0
	key.spot_angle = 38.0
	key.spot_attenuation = 0.6
	key.shadow_enabled = not (RenderingServer.get_current_rendering_method() == "gl_compatibility")
	key.shadow_blur = 1.5
	key.position = mid + Vector3(14, 30, 10)
	add_child(key)
	key.look_at_from_position(key.position, mid, Vector3.UP)


func _process(delta: float) -> void :

	if _player == null or not contains(_player.pos.x, - _player.pos.y):
		visible = false
		return
	visible = true
	if _floor_mat == null:
		_build()
	_t += delta
	var room: = clampi(room_of( - _player.pos.y), 0, ROOMS - 1)
	if room != _room:
		_room = room
		position = Vector3(0, 0, - float(room * ROOM_STEP))
		if _floor_mat != null:
			_floor_mat.set_shader_parameter("centre", Vector2(_mid.x, _mid.z + position.z))
	for f in _fires:
		var l: OmniLight3D = f[0]
		var ph: float = f[2]
		var k: = 1.0 + 0.14 * (sin(_t * 12.0 + ph) * 0.5 + sin(_t * 7.3 + ph * 2.1) * 0.35 + sin(_t * 27.0 + ph * 0.6) * 0.15)
		l.light_energy = float(f[1]) * k
		(f[3] as MeshInstance3D).scale = Vector3(1.0, 0.85 + 0.3 * k * 0.5, 1.0)
