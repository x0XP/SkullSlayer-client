extends Node3D





const PUFFS: = 5
const POOL: = 6
const NEAR: = 30.0
const KINDS: = {
	"fire": {"rise": 2.1, "speed": 0.2, "size": 0.2, "opacity": 0.4, "lift": 0.35}, 
	"brazier": {"rise": 1.5, "speed": 0.24, "size": 0.14, "opacity": 0.3, "lift": 0.3}, 
}

const SHADER: = "\r\nshader_type spatial;\r\nrender_mode unshaded, cull_back, blend_mix, depth_draw_never;\r\n\r\nglobal uniform float light_glow;\r\nuniform float rise = 2.0;\r\nuniform float speed = 0.2;\r\nuniform float size = 0.2;\r\nuniform float opacity = 0.4;\r\nvarying float life;\r\nvarying float shade;\r\n\r\nfloat rnd(vec2 p) {\r\n\treturn fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);\r\n}\r\n\r\nvoid vertex() {\r\n\t// UV.x: where this puff is along the column (0..1), UV.y: its own random number. The fire's world spot sets its clock, so two fires side by side never puff together.\r\n\tfloat po = rnd(MODEL_MATRIX[3].xz);\r\n\tfloat seed = UV.y;\r\n\tlife = fract(TIME * speed + UV.x + po);\r\n\tfloat grow = mix(0.45, 1.7, life) * (0.8 + 0.45 * seed);\r\n\tvec3 p = VERTEX * size * grow;\r\n\tp.y += life * rise;\r\n\t// a slow sideways wander, then the wind takes it the higher it gets\r\n\tp.x += (seed - 0.5) * 0.18 + sin(TIME * 0.9 + seed * 37.0) * 0.10 * life + 0.55 * life * life;\r\n\tp.z += (rnd(vec2(seed, 3.1)) - 0.5) * 0.18 + cos(TIME * 0.7 + seed * 23.0) * 0.10 * life + 0.18 * life * life;\r\n\tVERTEX = p;\r\n\t// flat shading, a grey from the sky side: each face of the puff is its own tone\r\n\tshade = 0.70 + 0.30 * clamp(dot(normalize(NORMAL), normalize(vec3(0.35, 0.85, 0.25))), 0.0, 1.0);\r\n}\r\n\r\nvoid fragment() {\r\n\t// warm for the first moments (the fire lights it from below), then ash grey; dimmer at dusk and in the dark\r\n\tvec3 grey = mix(vec3(0.46, 0.43, 0.41), vec3(0.64, 0.63, 0.62), life);\r\n\tgrey = mix(vec3(0.85, 0.52, 0.30), grey, smoothstep(0.0, 0.28, life));\r\n\tALBEDO = grey * shade * mix(1.0, 0.42, clamp(light_glow / 1.2, 0.0, 1.0));\r\n\tfloat dist = length(VERTEX);\r\n\tALPHA = opacity * smoothstep(0.0, 0.12, life) * (1.0 - smoothstep(0.45, 1.0, life)) * (1.0 - smoothstep(NEAR_FADE_START, NEAR_FADE_END, dist));\r\n}\r\n"









































var _mesh: ArrayMesh
var _mats: = {}
var _pool: Array = []
var _slot_src: Array = []


func _init() -> void :
	name = "FireSmoke"
	_mesh = _build_mesh()
	var code: = SHADER.replace("NEAR_FADE_START", "%.1f" % (NEAR - 10.0)).replace("NEAR_FADE_END", "%.1f" % NEAR)
	var sh: = Shader.new()
	sh.code = code
	for k in KINDS:
		var d: Dictionary = KINDS[k]
		var m: = ShaderMaterial.new()
		m.shader = sh
		for p in ["rise", "speed", "size", "opacity"]:
			m.set_shader_parameter(p, float(d[p]))
		m.render_priority = 2
		_mats[k] = m
	for i in POOL:
		var mi: = MeshInstance3D.new()
		mi.mesh = _mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-1.0, -0.5, -1.0), Vector3(3.0, 4.5, 2.5))
		mi.visible = false
		add_child(mi)
		_pool.append(mi)
		_slot_src.append(-1)



func reset() -> void :
	for i in POOL:
		_slot_src[i] = -1



func assign(near: Array, src: Array, on: bool) -> void :
	var want: Array = []
	if on:
		for c in near:
			if float(c[0]) > NEAR * NEAR:
				break
			var s: Dictionary = src[int(c[1])]
			if KINDS.has(s["kind"]) and (s.get("fire", []) as Array).is_empty():
				want.append(int(c[1]))
				if want.size() >= POOL:
					break
	var keep: = {}
	for si in want:
		keep[si] = true
	var open_slots: Array = []
	for i in POOL:
		if _slot_src[i] >= 0 and keep.has(_slot_src[i]):
			keep.erase(_slot_src[i])
		else:
			_slot_src[i] = -1
			open_slots.append(i)
	for si in keep:
		if open_slots.is_empty():
			break
		_slot_src[open_slots.pop_back()] = si
	for i in POOL:
		var mi: MeshInstance3D = _pool[i]
		var si: int = _slot_src[i]
		if si < 0 or si >= src.size():
			mi.visible = false
			_slot_src[i] = -1
			continue
		var s: Dictionary = src[si]
		var d: Dictionary = KINDS[s["kind"]]
		mi.material_override = _mats[s["kind"]]
		mi.global_position = (s["pos"] as Vector3) + Vector3(0, float(d["lift"]), 0)
		mi.visible = true



func _build_mesh() -> ArrayMesh:
	var rng: = RandomNumberGenerator.new()
	rng.seed = 7041
	var t: = (1.0 + sqrt(5.0)) / 2.0
	var base: Array = [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, - t, 0), Vector3(1, - t, 0), Vector3(0, -1, t), Vector3(0, 1, t), 
		Vector3(0, -1, - t), Vector3(0, 1, - t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3( - t, 0, -1), Vector3( - t, 0, 1)]
	var tris: = [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], 
		[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	var pos: = PackedVector3Array()
	var nrm: = PackedVector3Array()
	var uv: = PackedVector2Array()
	for p in PUFFS:
		var verts: Array = []
		for b in base:
			verts.append((b as Vector3).normalized() * rng.randf_range(0.78, 1.15))
		var place: = (float(p) + rng.randf_range(-0.12, 0.12)) / float(PUFFS)
		var puff_seed: = rng.randf()
		for tri in tris:
			var a: Vector3 = verts[tri[0]]
			var b2: Vector3 = verts[tri[1]]
			var c: Vector3 = verts[tri[2]]
			var n: = (b2 - a).cross(c - a).normalized()
			if n.dot(a + b2 + c) > 0.0:
				var sw: = b2
				b2 = c
				c = sw
			else:
				n = - n
			for v in [a, b2, c]:
				pos.append(v)
				nrm.append(n)
				uv.append(Vector2(place, puff_seed))
	var arr: = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_TEX_UV] = uv
	var m: = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
