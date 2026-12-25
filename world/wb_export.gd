@tool
extends RefCounted






const B: = preload("res://world/wb_builder.gd")
const A: = preload("res://world/wb_assets.gd")
const MK: = preload("res://world/wb_markers.gd")



static func build(level, registry, mats) -> Node3D:
	var b = B.new()
	b.registry = registry
	if mats != null:
		b.material_resolver = mats.resolver(level, registry)
		b.ground_resolver = func(role: String) -> Material: return mats.ground_material(level, role)
	var root: = Node3D.new()
	root.name = str(level.id)
	b.build_terrain(level, root)
	b.build_placements(level, root)
	var path: = str(level.base.get("model", ""))
	if path != "":
		var scene = A.glb_scene(path)
		if scene != null:
			scene.name = "Base"
			load("res://world/wb_split.gd").hide_parts(scene, level.base.get("hide", []))
			var c: Array = level.base.get("centre", [0, 0])
			var o: Vector2i = level.origin_tile()
			scene.position = Vector3(int(c[0]) - o.x, 0, - (int(c[1]) - o.y))
			scene.scale = Vector3.ONE * float(level.base.get("scale", 1.0))
			root.add_child(scene)
	var holder: = Node3D.new()
	holder.name = "Markers"
	root.add_child(holder)
	for m in level.markers:
		var mk: = Marker3D.new()
		mk.name = "%s_%s" % [str(m.get("type", "marker")), str(m.get("uid", ""))]
		mk.position = MK.position(level, m)
		mk.rotation.y = - deg_to_rad(float(m.get("rot_deg", 0.0)))
		mk.set_meta("type", str(m.get("type", "marker")))
		mk.set_meta("uid", str(m.get("uid", "")))
		mk.set_meta("props", (m.get("props", {}) as Dictionary).duplicate(true))
		if MK.is_area(str(m.get("type", ""))):
			mk.set_meta("size", [MK.size_of(m).x, MK.size_of(m).y])
		holder.add_child(mk)
	root.set_meta("skullslayer_level", {"id": level.id, "name": level.name, "type": level.type, "origin_tile": [level.origin_tile().x, level.origin_tile().y], 
		"note": "1 unit = 1 tile; x east, y up, -z north; the level's south-west corner at the origin"})
	return root



static func export_scene(level, registry, mats, path: String) -> String:
	var root: = build(level, registry, mats)
	_own(root, root)
	var ps: = PackedScene.new()
	var e: = ps.pack(root)
	root.free()
	if e != OK:
		return "could not pack the scene (error %d)" % e
	DirAccess.make_dir_recursive_absolute(preload("res://asset_path.gd").of(path.get_base_dir()))
	e = ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
	return "" if e == OK else "could not save %s (error %d)" % [path, e]


static func _own(n: Node, root: Node) -> void :
	for c in n.get_children():
		c.owner = root
		_own(c, root)
