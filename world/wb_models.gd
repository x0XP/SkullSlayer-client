@tool
extends RefCounted









const A: = preload("res://world/wb_assets.gd")
const MODELS_DIR: = "res://world/models"

var models_dir: = MODELS_DIR



static func instance_source(src: Dictionary) -> Node3D:
	match str(src.get("type", "")):
		"glb":
			return A.glb_scene(str(src.get("path", "")))
		"scene":
			var p: = str(src.get("path", ""))
			if not ResourceLoader.exists(p):
				return null
			var ps = load(p)
			if ps is PackedScene:
				var n = (ps as PackedScene).instantiate()
				return n as Node3D if n is Node3D else null
	return null



static func measure(root: Node3D) -> AABB:
	return A.node_bounds(root)



static func centring_offset(b: AABB) -> Vector3:
	var c: = b.get_center()
	return Vector3( - c.x, - b.position.y, - c.z)




func import_model(src_path: String, id: String, name_: String, category: String, provenance: Dictionary, registry) -> Array:
	if not id.is_valid_identifier():
		return ["", "ids are letters, digits and _", {}]
	if registry.has(id):
		return ["", "an asset called %s exists already" % id, {}]
	var ext: = src_path.get_extension().to_lower()
	var src: = {}
	var root: Node3D = null
	match ext:
		"glb", "gltf":
			var doc: = GLTFDocument.new()
			var state: = GLTFState.new()
			var err: = doc.append_from_file(src_path, state) if ext == "gltf" else doc.append_from_buffer(FileAccess.get_file_as_bytes(src_path), src_path.get_base_dir(), state)
			if err != OK:
				return ["", "could not read %s (%s)" % [src_path, error_string(err)], {}]
			DirAccess.make_dir_recursive_absolute(preload("res://asset_path.gd").of(models_dir))
			var hash: = FileAccess.get_sha256(src_path).left(12)
			var dst: = models_dir.path_join("%s_%s.glb" % [src_path.get_file().get_basename().to_snake_case().validate_filename(), hash])
			if not FileAccess.file_exists(dst):
				if ext == "glb":
					var e2: = DirAccess.copy_absolute(src_path, preload("res://asset_path.gd").of(dst))
					if e2 != OK:
						return ["", "could not copy into %s (%s)" % [dst, error_string(e2)], {}]
				else:
					var e3: = doc.write_to_filesystem(state, preload("res://asset_path.gd").of(dst))
					if e3 != OK:
						return ["", "could not write %s (%s)" % [dst, error_string(e3)], {}]
			src = {"type": "glb", "path": dst}
		"tscn", "scn":
			if not src_path.begins_with("res://"):
				return ["", "a Godot scene must be inside the project (res://)", {}]
			src = {"type": "scene", "path": src_path}
		_:
			return ["", "only GLB, glTF and Godot scenes (.tscn, .scn) can be imported (%s)" % ext, {}]
	root = instance_source(src)
	if root == null:
		return ["", "the model in %s could not be loaded" % src_path, {}]
	var b: = measure(root)
	root.free()
	if b.size == Vector3.ZERO:
		return ["", "the model has no meshes", {}]
	var off: = centring_offset(b)
	var placed: = AABB(b.position + off, b.size)
	var prov: = provenance.duplicate(true)
	prov["source_path"] = src_path
	registry.register_glb(id, name_, category, str(src["path"]), placed, prov)
	var a: Dictionary = registry.assets[id]
	src["scale"] = 1.0
	src["yaw_deg"] = 0.0
	src["offset"] = [snappedf(off.x, 0.0001), snappedf(off.y, 0.0001), snappedf(off.z, 0.0001)]
	a["source"] = src
	registry.assets[id] = a
	return [id, "", {"bounds": placed, "footprint": a["footprint"], "offset": off, "path": src["path"]}]




static func drawn_bounds(registry, id: String, original: = false) -> Array:
	var a: Dictionary = registry.get_asset(id)
	var src: Dictionary = registry.resolve(id, original)
	if src.get("type") == "cache_loc":
		return a.get("bounds", [])
	var root: = instance_source(src)
	if root == null:
		return []
	var b: = measure(root)
	root.free()
	var off: Array = src.get("offset", [0, 0, 0])
	var s: = float(src.get("scale", 1.0))
	b = AABB((b.position + Vector3(float(off[0]), float(off[1]), float(off[2]))) * s, b.size * s)
	return [b.position.x, b.end.x, b.position.y, b.end.y, - b.end.z, - b.position.z]




static func replace_with(registry, id: String, with_id: String) -> Array:
	var w: Dictionary = registry.get_asset(with_id)
	if w.is_empty():
		return ["no asset " + with_id]
	var src: Dictionary = (w.get("source", {}) as Dictionary).duplicate(true)
	src["from_asset"] = with_id
	var b: Array = drawn_bounds(registry, with_id)
	var warns: Array = registry.set_replacement(id, src, b)
	var col: Dictionary = registry.get_asset(id).get("collision", {})
	warns.append("collision is kept as it was (%s%s): check it fits the new model" % [col.get("kind", "?"), ", tall" if col.get("tall", false) else ""])
	return warns
