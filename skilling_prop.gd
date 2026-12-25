extends RefCounted

const PATH: = "res://assets/skilling/props.bin"
const Asset: = preload("res://asset_path.gd")
const SHADER: = "\r\nshader_type spatial;\r\nrender_mode cull_disabled, shadows_disabled;\r\nuniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;\r\nuniform bool textured = false;\r\nuniform float heat = 0.0;\r\nuniform float gold = 0.0;\r\nvoid fragment() {\r\n vec4 c = COLOR * (textured ? texture(tex, UV) : vec4(1.0));\r\n ALBEDO = mix(c.rgb, vec3(1.0, 0.68, 0.08), gold * 0.75);\r\n EMISSION = vec3(1.0, 0.18, 0.015) * heat * 1.4 + vec3(0.35, 0.2, 0.01) * gold;\r\n ROUGHNESS = 0.85;\r\n ALPHA = c.a;\r\n ALPHA_SCISSOR_THRESHOLD = 0.05;\r\n if (!FRONT_FACING) NORMAL = -NORMAL;\r\n}\r\n"
















static var _index: = {}
static var _tried: = false
static var _cache: = {}
static var _materials: = {}
static var _shader: Shader

static func _load_index() -> void :
	if _tried: return
	_tried = true
	var f: = FileAccess.open(Asset.of(PATH), FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "ISKP": return
	var count: = f.get_32()
	if count > 100000: return
	for i in count:
		var id: = f.get_32()
		_index[id] = [f.get_32(), f.get_32(), f.get_32()]

static func material(tid: int) -> ShaderMaterial:
	if _materials.has(tid): return _materials[tid]
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var mat: = ShaderMaterial.new()
	mat.shader = _shader
	if tid >= 0:
		var img: = Image.load_from_file(Asset.of("res://assets/tex/%d.png" % tid))
		if img != null:
			mat.set_shader_parameter("tex", ImageTexture.create_from_image(img))
			mat.set_shader_parameter("textured", true)
	_materials[tid] = mat
	return mat

static func mesh_for(id: int) -> ArrayMesh:
	_load_index()
	if _cache.has(id): return _cache[id]
	if not _index.has(id): return null
	var row: Array = _index[id]
	var f: = FileAccess.open(Asset.of(PATH), FileAccess.READ)
	if f == null: return null
	f.seek(int(row[0]))
	var bytes: = f.get_buffer(int(row[1])).decompress(int(row[2]), FileAccess.COMPRESSION_DEFLATE)
	var groups = JSON.parse_string(bytes.get_string_from_utf8())
	if not groups is Dictionary: return null
	var mesh: = ArrayMesh.new()
	for tid in groups:
		var g: Array = groups[tid]
		var st: = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in g[0].size() / 3:
			st.set_color(Color(g[1][i * 4], g[1][i * 4 + 1], g[1][i * 4 + 2], g[1][i * 4 + 3]))
			st.set_uv(Vector2(g[2][i * 2], g[2][i * 2 + 1]))
			st.add_vertex(Vector3(g[0][i * 3], g[0][i * 3 + 1], g[0][i * 3 + 2]))
		st.generate_normals()
		st.set_material(material(int(tid)))
		st.commit(mesh)
	if mesh.get_surface_count() == 0: return null
	if _cache.size() >= 64: _cache.erase(_cache.keys()[0])
	_cache[id] = mesh
	return mesh

static func create(id: int, size: = 0.45) -> Node3D:
	var mesh: = mesh_for(id)
	if mesh == null: return null
	var root: = Node3D.new()
	var mi: = MeshInstance3D.new()
	mi.mesh = mesh
	for i in mesh.get_surface_count():
		mi.set_surface_override_material(i, mesh.surface_get_material(i).duplicate())
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var box: = mesh.get_aabb()
	var extent: = maxf(box.size.x, maxf(box.size.y, box.size.z))
	mi.scale = Vector3.ONE * size / maxf(extent, 0.01)
	mi.position = - (box.position + box.size * Vector3(0.5, 0.0, 0.5)) * mi.scale.x
	root.add_child(mi)
	return root
