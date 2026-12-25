extends RefCounted




static func dump(root: Node) -> void :
	var cats: = {}
	var lights: = {"omni": 0, "spot": 0, "shadowed_lights": 0}
	var other: = {}
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is OmniLight3D:
			lights["omni"] += 1
			if (n as Light3D).shadow_enabled:
				lights["shadowed_lights"] += 1
		elif n is SpotLight3D:
			lights["spot"] += 1
		var is_mesh: = n is MeshInstance3D
		var is_multi: = n is MultiMeshInstance3D
		if not is_mesh and not is_multi:
			var cls: = n.get_class()
			other[cls] = int(other.get(cls, 0)) + 1
			continue
		var gi: = n as GeometryInstance3D
		var key: = _category(String(n.name), is_multi)
		var c: Dictionary = cats.get(key, {"n": 0, "visible": 0, "surf": 0, "tris": 0, "inst_tris": 0, "shadow": 0, "mats": {}, "big": 0, "meshes": {}})
		c["n"] += 1
		if gi.is_visible_in_tree():
			c["visible"] += 1
		if gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			c["shadow"] += 1
		var mesh: Mesh = null
		var mult: = 1
		if is_mesh:
			mesh = (n as MeshInstance3D).mesh
		else:
			var mm: = (n as MultiMeshInstance3D).multimesh
			if mm != null:
				mesh = mm.mesh
				mult = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
		if mesh != null:
			c["meshes"][mesh.get_rid()] = true
			for si in mesh.get_surface_count():
				c["surf"] += 1
				var verts: int = (mesh as ArrayMesh).surface_get_array_len(si) if mesh is ArrayMesh else 0
				var idx: int = (mesh as ArrayMesh).surface_get_array_index_len(si) if mesh is ArrayMesh else 0
				var tris: int = (idx if idx > 0 else verts) / 3
				c["tris"] += tris
				c["inst_tris"] += tris * mult
				var mat: Material = (n as GeometryInstance3D).material_override
				if mat == null:
					mat = mesh.surface_get_material(si)
				c["mats"][mat.get_rid() if mat != null else RID()] = true
			var ab: = mesh.get_aabb()
			if gi.custom_aabb.size.length() > 0.0:
				ab = gi.custom_aabb
			if maxf(ab.size.x, ab.size.z) > 40.0:
				c["big"] += 1
		cats[key] = c
	print("DUMP category                 instances visible surfaces  tris(k) drawn-tris(k) shadowcasters materials meshes oversize(>40)")
	var keys: = cats.keys()
	keys.sort()
	var tot_surf: = 0
	var tot_tris: = 0
	for k in keys:
		var c: Dictionary = cats[k]
		tot_surf += int(c["surf"])
		tot_tris += int(c["inst_tris"])
		print("DUMP %-26s %8d %7d %8d %8d %12d %12d %9d %6d %6d" % [k, c["n"], c["visible"], c["surf"], c["tris"] / 1000, c["inst_tris"] / 1000, c["shadow"], 
			(c["mats"] as Dictionary).size(), (c["meshes"] as Dictionary).size(), c["big"]])
	print("DUMP total surfaces %d, triangles drawn once (all instances) %dk" % [tot_surf, tot_tris / 1000])
	print("DUMP lights ", lights)
	print("DUMP other nodes ", other)


static func _category(nm: String, multi: bool) -> String:
	if multi:
		return "multimesh:" + nm.get_slice("_", 0).left(14)
	var head: = nm.get_slice("_", 0)
	if nm.ends_with("_inst"):
		return "instanced:" + head
	match head:
		"terrtex", "terr", "objtex", "objects", "resa", "resd", "locd", "doorc", "dooro", "water", "floor":
			return head
	return "other:" + head.left(14)
