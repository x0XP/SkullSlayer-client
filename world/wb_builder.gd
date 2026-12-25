@tool
extends RefCounted






const C: = preload("res://world/wb_coords.gd")
const A: = preload("res://world/wb_assets.gd")
const CHUNK: = 16
const FLIP_SHAPE: = 100


const GROUND_COLOURS: = {
	"grass": Color(0.36, 0.45, 0.24), "stone": Color(0.52, 0.51, 0.48), "dirt": Color(0.45, 0.35, 0.24), 
	"sand": Color(0.74, 0.66, 0.46), "wood": Color(0.45, 0.33, 0.21), "dungeon": Color(0.27, 0.26, 0.28), 
	"arena": Color(0.62, 0.55, 0.42), "snow": Color(0.86, 0.88, 0.9), "water": Color(0.22, 0.4, 0.6), 
}

var _terrain_mat: StandardMaterial3D
var registry
var show_original: = false
var material_resolver: Callable
var ground_resolver: Callable
static var _glb_templates: = {}
var _missing_mat: StandardMaterial3D


func _init() -> void :
	_terrain_mat = StandardMaterial3D.new()
	_terrain_mat.vertex_color_use_as_albedo = true
	_terrain_mat.roughness = 0.95



static func make_root(level) -> Node3D:
	var root: = Node3D.new()
	root.name = "Level_" + str(level.id)
	var o: Vector2i = level.origin_tile()
	root.position = Vector3(o.x, 0, - o.y)
	return root


static func ground_colour(role: String) -> Color:
	return GROUND_COLOURS.get(role, Color(0.5, 0.5, 0.5))



func build_terrain(level, parent: Node3D) -> Node3D:
	var holder: = parent.get_node_or_null("Terrain") as Node3D
	if holder == null:
		holder = Node3D.new()
		holder.name = "Terrain"
		parent.add_child(holder)
	var t: Vector2i = level.tiles()
	for cx in ceili(t.x / float(CHUNK)):
		for cy in ceili(t.y / float(CHUNK)):
			rebuild_chunk(level, holder, Vector2i(cx, cy))
	return holder



static func chunks_of(tiles: Array) -> Array:
	var seen: = {}
	for t in tiles:
		seen[Vector2i(floori(t.x / float(CHUNK)), floori(t.y / float(CHUNK)))] = true
	return seen.keys()


func rebuild_chunk(level, holder: Node3D, chunk: Vector2i) -> void :
	var nm: = "chunk_%d_%d" % [chunk.x, chunk.y]
	var old: = holder.get_node_or_null(nm)
	if old != null:
		holder.remove_child(old)
		old.free()
	var mesh: = chunk_mesh(level, chunk)
	if mesh == null:
		return
	var mi: = MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	holder.add_child(mi)




func chunk_mesh(level, chunk: Vector2i) -> ArrayMesh:
	var t: Vector2i = level.tiles()
	var tools: = {}
	for x in range(chunk.x * CHUNK, mini((chunk.x + 1) * CHUNK, t.x)):
		for y in range(chunk.y * CHUNK, mini((chunk.y + 1) * CHUNK, t.y)):
			var g: int = level.ground_at(Vector2i(x, y))
			if g < 0:
				continue
			if g < level.ground_types.size() and str(level.ground_types[g]) == "invisible":
				continue
			if not tools.has(g):
				var nst: = SurfaceTool.new()
				nst.begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[g] = nst
			var st: SurfaceTool = tools[g]
			var col: = ground_colour(str(level.ground_types[g]) if g < level.ground_types.size() else "")

			var n: = fposmod(sin(x * 12.9898 + y * 78.233) * 43758.5453, 1.0)
			col = col.lightened(n * 0.06) if n > 0.5 else col.darkened(n * 0.06)
			var a: = Vector3(x, level.corner_h(x, y), - y)
			var b: = Vector3(x + 1, level.corner_h(x + 1, y), - y)
			var c: = Vector3(x + 1, level.corner_h(x + 1, y + 1), - (y + 1))
			var d: = Vector3(x, level.corner_h(x, y + 1), - (y + 1))
			st.set_color(col)
			for v in [a, c, b, a, d, c]:
				st.set_uv(Vector2(v.x, - v.z))
				st.add_vertex(v)
	if tools.is_empty():
		return null
	var mesh: = ArrayMesh.new()
	var keys: = tools.keys()
	keys.sort()
	for g in keys:
		var st: SurfaceTool = tools[g]
		st.generate_normals()
		st.commit(mesh)
		var role: = str(level.ground_types[g]) if g < level.ground_types.size() else ""
		mesh.surface_set_name(mesh.get_surface_count() - 1, "ground_" + role)
		var gm: Material = ground_resolver.call(role) if ground_resolver.is_valid() else null
		mesh.surface_set_material(mesh.get_surface_count() - 1, gm if gm != null else _terrain_mat)
	return mesh




func _objects(parent: Node3D) -> Node3D:
	var holder: = parent.get_node_or_null("Objects") as Node3D
	if holder == null:
		holder = Node3D.new()
		holder.name = "Objects"
		parent.add_child(holder)
	return holder


func build_placements(level, parent: Node3D) -> Node3D:
	var holder: = _objects(parent)
	for c in holder.get_children():
		holder.remove_child(c)
		c.free()
	for p in level.placements:
		holder.add_child(build_placement(level, p))
	return holder



func rebuild_placements(level, parent: Node3D, uids: Array) -> void :
	var holder: = _objects(parent)
	for uid in uids:
		var old: = holder.get_node_or_null(NodePath(str(uid)))
		if old != null:
			holder.remove_child(old)
			old.free()
		var i: int = level.find_placement(uid)
		if i >= 0:
			holder.add_child(build_placement(level, level.placements[i]))



func build_placement(level, p: Dictionary) -> Node3D:
	var n: = Node3D.new()
	n.name = str(p.get("uid", "p"))
	var id: = str(p.get("asset", ""))
	var a: Dictionary = registry.get_asset(id) if registry != null else {}
	var t: Array = p.get("tile", [0, 0])
	var tx: = int(t[0])
	var ty: = int(t[1])
	var rot: = int(p.get("rot", 0))
	var fp: Array = a.get("footprint", [1, 1])
	var w: = int(fp[0])
	var l: = int(fp[1])
	var c: = C.footprint(w, l, rot)
	var h: float = level.height_at(tx + c.x * 0.5, ty + c.y * 0.5) + float(p.get("dz", 0.0))
	var src: Dictionary = registry.resolve(id, show_original) if registry != null else {}
	var built: = false
	match str(src.get("type", "")):
		"cache_loc":
			var info: Dictionary = a.get("loc_info", {})
			var shape: = int(src.get("shape", 10))
			var pieces: = [[shape + FLIP_SHAPE, rot], [shape, rot + 1]] if shape == 2 else [[shape, rot]]

			var yaw: = float(p.get("yaw_deg", 0.0))
			var sc: = float(p.get("scale", 1.0))
			var s3: = _scale3(p)
			var pivot: = Transform3D.IDENTITY
			if yaw != 0.0 or sc != 1.0 or s3 != Vector3.ONE:
				var fc: Vector3 = C.footprint_centre(tx, ty, w, l, rot, h)
				var turn: = Basis(Vector3.UP, - deg_to_rad(yaw))
				var stretch: = C.rot_basis(rot) * Basis.from_scale(s3) * C.rot_basis(rot).inverse()
				pivot = Transform3D(Basis.IDENTITY, fc) * Transform3D(turn * stretch * Basis.from_scale(Vector3.ONE * sc), Vector3.ZERO)\
				* Transform3D(Basis.IDENTITY, - fc)
			for piece in pieces:
				var mesh: = A.loc_mesh(int(src.get("loc", 0)), int(piece[0]))
				if mesh == null:
					continue
				var mi: = MeshInstance3D.new()
				mi.mesh = mesh
				mi.transform = pivot * A.loc_transform(int(info.get("width", w)), int(info.get("length", l)), info.get("resize", [128, 128, 128]), 
					info.get("offset", [0, 0, 0]), tx, ty, int(piece[1]), h)
				n.add_child(mi)
				built = true
		"glb", "scene":
			var inst: = glb_instance(str(src.get("path", ""))) if src.get("type") == "glb" else scene_instance(str(src.get("path", "")))
			if inst != null:
				var xf: = C.placement_transform(tx, ty, w, l, rot, h, float(p.get("yaw_deg", 0.0)) + float(src.get("yaw_deg", 0.0)), 
					float(p.get("scale", 1.0)) * float(src.get("scale", 1.0)))
				var off: Array = src.get("offset", [0, 0, 0])
				inst.transform = xf * Transform3D(Basis.from_scale(_scale3(p)), Vector3.ZERO)\
				* Transform3D(Basis.IDENTITY, Vector3(float(off[0]), float(off[1]), float(off[2])))
				n.add_child(inst)
				built = true
	if not built:
		n.add_child(_missing_box(tx, ty, w, l, rot, h))
		n.set_meta("missing", true)
	var off: Array = p.get("offset", [])
	if off.size() == 2:
		n.position = Vector3(float(off[0]), 0.0, - float(off[1]))
	if material_resolver.is_valid():
		apply_materials(n, id, p)
	return n



static func _scale3(p: Dictionary) -> Vector3:
	var s: Array = p.get("scale3", [])
	return Vector3(float(s[0]), float(s[1]), float(s[2])) if s.size() == 3 else Vector3.ONE



func apply_materials(n: Node3D, asset_id: String, p: Dictionary) -> void :
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi: = c as MeshInstance3D
		if mi.mesh == null or mi.has_meta("wb_missing"):
			continue
		for s in mi.mesh.get_surface_count():
			var slot: = surface_slot(mi.mesh, s)
			var m = material_resolver.call(asset_id, p, slot)
			mi.set_surface_override_material(s, m)




static func surface_slot(mesh: Mesh, s: int) -> String:
	var nm: = ""
	if mesh is ArrayMesh:
		nm = (mesh as ArrayMesh).surface_get_name(s)
	if nm.begins_with("cat_"):
		return nm
	var m: = mesh.surface_get_material(s)
	if m != null and m.resource_name != "":
		return m.resource_name
	return nm if nm != "" else "surface_%d" % s


func glb_instance(path: String) -> Node3D:
	if not _glb_templates.has(path):
		_glb_templates[path] = A.glb_scene(path)
	var tpl = _glb_templates[path]
	return (tpl as Node3D).duplicate() as Node3D if tpl != null else null



func scene_instance(path: String) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var ps = load(path)
	if not (ps is PackedScene):
		return null
	var n = (ps as PackedScene).instantiate()
	return n as Node3D if n is Node3D else null


static func forget_glb(path: = "") -> void :
	for key in _glb_templates.keys():
		if path != "" and key != path:
			continue
		var template = _glb_templates[key]
		if is_instance_valid(template):
			(template as Node).free()
		_glb_templates.erase(key)


func _missing_box(tx: int, ty: int, w: int, l: int, rot: int, h: float) -> MeshInstance3D:
	if _missing_mat == null:
		_missing_mat = StandardMaterial3D.new()
		_missing_mat.albedo_color = Color(1.0, 0.0, 1.0, 0.45)
		_missing_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_missing_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var fp: = C.footprint(w, l, rot)
	var b: = BoxMesh.new()
	b.size = Vector3(fp.x - 0.1, 1.0, fp.y - 0.1)
	var mi: = MeshInstance3D.new()
	mi.mesh = b
	mi.material_override = _missing_mat
	mi.position = Vector3(tx + fp.x * 0.5, h + 0.5, - (ty + fp.y * 0.5))
	mi.set_meta("wb_missing", true)
	return mi
