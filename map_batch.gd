extends Node







const WIDTH: = 256

var _proxies: Array = []
var _dirty: = {}
static var _owner: = {}
var _shown: = PackedByteArray()
var _proc: = {}
var _img: Image
var _tex: ImageTexture




var cost: = {}


func setup(root: Node3D, ids: Dictionary, gfx, extra: Array = []) -> void :
	var t_part: = Time.get_ticks_usec()
	var t_mats: = 0
	var count: = 0
	for prefix in ids:
		count = maxi(count, int(ids[prefix]) + 1)
	_img = Image.create(WIDTH, maxi(1, ceili(float(count) / WIDTH)), false, Image.FORMAT_R8)
	_img.fill(Color(1, 0, 0))
	_shown.resize(count)
	_shown.fill(1)
	_tex = ImageTexture.create_from_image(_img)
	_proc = root.get_meta("proc_ids", {})
	for mi in root.get_children() + extra:
		if mi is MultiMeshInstance3D and String(mi.name).begins_with("proctree_"):

			var pn: = String(mi.name)
			var leaves: = pn[9] == "l"
			var WFX: = preload("res://world_fx.gd")
			var pmat: ShaderMaterial
			if pn[9] == "s":

				pmat = WFX.copy_material(WFX.sparkle_tree_material(WFX.tree_material(preload("res://world/wb_assets.gd").cache_texture(34))))
				pmat.set_shader_parameter("proc_billboard", true)
			else:
				pmat = WFX.copy_material(WFX.tree_material(preload("res://proc_trees.gd").leaf_texture(int(pn.get_slice("_", 2))) if leaves else null))
			pmat.set_shader_parameter("hide_on", true)
			pmat.set_shader_parameter("hide_mask", _tex)
			pmat.set_shader_parameter("hide_width", WIDTH)
			pmat.set_shader_parameter("proc_inst", true)
			(mi as MultiMeshInstance3D).material_override = pmat
			if gfx != null and gfx.has_method("track_clouds"):
				gfx.track_clouds(pmat)
			continue
		if not (mi is MeshInstance3D):
			continue
		var m: = mi as MeshInstance3D
		var nm: = String(m.name)
		if nm.begins_with("mapbatch_") or nm.begins_with("treebatch_"):
			var t_mat: = Time.get_ticks_usec()
			if m.material_override is ShaderMaterial:
				var mat: = preload("res://world_fx.gd").copy_material(m.material_override as ShaderMaterial)
				mat.set_shader_parameter("hide_on", true)
				mat.set_shader_parameter("hide_mask", _tex)
				mat.set_shader_parameter("hide_width", WIDTH)
				if nm.begins_with("treebatch_"):
					mat.set_shader_parameter("tree_vertex", true)
				m.material_override = mat
				if gfx != null and gfx.has_method("track_clouds"):
					gfx.track_clouds(mat)
			t_mats += Time.get_ticks_usec() - t_mat
			continue
		var prefix: = nm.substr(0, nm.rfind("_"))
		if ids.has(prefix):
			var i: = _proxies.size()
			_proxies.append([m, int(ids[prefix]), int(m.get_meta("batch_layers", m.layers)), 0])
			set_layers(m, 0)


			m.visibility_changed.connect(_mark.bind(i))
			m.tree_entered.connect(_mark.bind(i))
			m.tree_exited.connect(_mark.bind(i))
			_owner[m.get_instance_id()] = [self, i]
	cost = {"b_mats": t_mats, "b_proxies": Time.get_ticks_usec() - t_part - t_mats, "b_n": _proxies.size() * 1000}
	t_part = Time.get_ticks_usec()
	for i in _proxies.size():
		_dirty[i] = true
	_sync()
	cost["b_sync"] = Time.get_ticks_usec() - t_part







static func set_layers(vi: VisualInstance3D, layers: int) -> void :
	if vi.layers == layers:
		return
	var rid: = vi.get_instance()
	var shown: = vi.is_visible_in_tree()
	if shown:
		RenderingServer.instance_set_visible(rid, false)
	vi.layers = layers
	if shown:
		RenderingServer.instance_set_visible(rid, true)



static func touch(m: Object) -> void :
	if m == null:
		return
	var o = _owner.get(m.get_instance_id())
	if o != null and is_instance_valid(o[0]):
		(o[0] as Node)._mark(o[1])



func _detailed_here(m: MeshInstance3D) -> bool:
	var d: float = preload("res://proc_trees.gd").distance
	var cam: = get_viewport().get_camera_3d() if is_inside_tree() else null
	if d <= 0.0 or cam == null:
		return false
	return (m.global_transform * m.get_aabb().get_center()).distance_to(cam.global_position) < d


func _mark(i: int) -> void :
	_dirty[i] = true


func _exit_tree() -> void :
	for p in _proxies:
		if is_instance_valid(p[0]):
			_owner.erase((p[0] as Object).get_instance_id())


func _process(_delta: float) -> void :
	if not _dirty.is_empty():
		_sync()


func _sync() -> void :
	var dirty: = false
	for i in _dirty:
		var p: Array = _proxies[i]
		var m: MeshInstance3D = p[0]
		if not is_instance_valid(m):
			continue
		var id: int = p[1]
		var lit: = m.material_overlay != null or m.has_meta("chop_home")
		if lit and _proc.has(id) and _detailed_here(m):
			lit = false
		var on: = m.visible and m.is_inside_tree()
		var want: = 1 if on and not lit else 0
		var layers: int = p[2] if lit and on else 0
		if layers != int(p[3]):
			p[3] = layers
			set_layers(m, layers)
		if _shown[id] != want:
			_shown[id] = want
			_img.set_pixel(id % WIDTH, id / WIDTH, Color(want, 0, 0))
			dirty = true
	_dirty.clear()
	if dirty:
		_tex.update(_img.duplicate())
