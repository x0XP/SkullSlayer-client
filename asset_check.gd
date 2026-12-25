extends Node




const AssetPath: = preload("res://asset_path.gd")
const MANIFEST: = "res://assets/manifest.json"
const PREFIX: = "godot-viewer/"
const SHOWN: = 30

var _thread: Thread
var _stop: = false
var _sweep: Thread



const ANDROID_PACKS: = ["/storage/emulated/0/Android/data/online.skullslayer.client/files/assets.pck", "user://assets.pck"]


func _init() -> void :
	if not OS.has_feature("android"):
		_mount_desktop_packs()
		return
	add_child(preload("res://phone_textures.gd").new())
	for p: String in ANDROID_PACKS:
		if FileAccess.file_exists(p):
			print("assets: mounting %s: %s" % [p, ProjectSettings.load_resource_pack(p)])
			return
	printerr("assets: no assets.pck in %s" % [ANDROID_PACKS])






func _mount_desktop_packs() -> void :
	if OS.has_feature("editor"):
		return

	var dir: = String(load("res://updater.gd").install_dir()).path_join("packs")
	if not DirAccess.dir_exists_absolute(dir):
		return
	var names: = Array(DirAccess.get_files_at(dir)).filter( func(n: String) -> bool: return n.ends_with(".pck"))
	names.sort()
	if names.has("patch.pck"):
		names.erase("patch.pck")
		names.append("patch.pck")
	var bad: Array = []
	for n: String in names:
		if not ProjectSettings.load_resource_pack(dir.path_join(n), true):
			bad.append(n)
	if not bad.is_empty():
		printerr("assets: could not mount %s from %s" % [bad, dir])
	AssetPath.packed = names.size() > bad.size()
	print("assets: %d packs mounted from %s" % [names.size() - bad.size(), dir])
	var stale: = (["assets", "world"] as Array).map( func(n: String) -> String: return dir.get_base_dir().path_join(n))\
	.filter( func(p: String) -> bool: return DirAccess.dir_exists_absolute(p))
	if AssetPath.packed and not stale.is_empty():
		_sweep = Thread.new()
		_sweep.start(_remove_stale.bind(stale), Thread.PRIORITY_LOW)





func _remove_stale(paths: Array) -> void :
	var n: = 0
	for p: String in paths:
		n += _remove_tree(p)
	print("assets: removed %d old loose files from before the packs" % n)


func _remove_tree(path: String) -> int:
	var parent: = DirAccess.open(path.get_base_dir())
	if parent == null or parent.is_link(path.get_file()):
		DirAccess.remove_absolute(path)
		return 0
	var n: = 0
	for d: String in DirAccess.get_directories_at(path):
		if _stop:
			return n
		n += _remove_tree(path.path_join(d))
	for f: String in DirAccess.get_files_at(path):
		if DirAccess.remove_absolute(path.path_join(f)) == OK:
			n += 1
	DirAccess.remove_absolute(path)
	return n


func _ready() -> void :
	if not (OS.is_debug_build() and OS.has_feature("editor")):
		return
	_thread = Thread.new()
	_thread.start(_check, Thread.PRIORITY_LOW)


func _exit_tree() -> void :
	_stop = true
	if _thread != null:
		_thread.wait_to_finish()
	if _sweep != null:
		_sweep.wait_to_finish()



func _studio_key() -> String:
	var root: = ProjectSettings.globalize_path("res://")
	var run: = OS.get_environment("SKULL_STUDIO_RUN")
	if run.is_empty() or OS.get_environment("SKULL_STUDIO_EDITOR") != root:
		return ""
	var digest: = FileAccess.get_sha256(MANIFEST)
	return run + ":" + digest if not digest.is_empty() else ""


func _studio_audit() -> Dictionary:
	var root: = ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir()
	var script: = root.path_join("tools/studio_assets.py")
	var output: = []
	if not FileAccess.file_exists(script) or OS.execute("python", [script], output) != 0:
		return {}
	var result: Variant = JSON.parse_string("".join(output))
	if result is Dictionary and result.has("count") and result.has("errors") and result.get("lines") is Array:
		return result
	return {}


func _checked(key: String, cache: String, count: int) -> void :
	print("assets ok: %d files" % count)
	if not _stop and key != "" and _studio_key() == key:
		var marker: = FileAccess.open(cache, FileAccess.WRITE)
		if marker != null:
			marker.store_string(key)


func _check() -> void :
	if not FileAccess.file_exists(MANIFEST):
		_shout(["assets/manifest.json itself"], 1)
		return
	var key: = _studio_key()
	var cache: = ProjectSettings.globalize_path("res://.godot/studio-assets.ok")
	if key != "" and FileAccess.file_exists(cache) and FileAccess.get_file_as_string(cache) == key:
		print("Studio assets already checked in this editor session")
		return
	if key != "":

		var audit: = _studio_audit()
		if not audit.is_empty():
			if audit.errors:
				_shout(audit.lines, int(audit.errors))
			else:
				_checked(key, cache, int(audit.count))
			return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if not (data is Dictionary) or not (data.get("files") is Dictionary):
		_shout(["assets/manifest.json can't be read"], 1)
		return
	var bad: Array[String] = []
	var count: = 0
	for path: String in data["files"]:
		if _stop:
			return
		var row: Dictionary = data["files"][path]
		if row["needs"] == "server" or not path.begins_with(PREFIX):
			continue
		count += 1
		var res: = "res://" + path.substr(PREFIX.length())
		if not FileAccess.file_exists(res):
			bad.append(path + "  (missing)")
			continue
		var file: = FileAccess.open(res, FileAccess.READ)
		if file == null or file.get_length() != int(row["size"]):
			bad.append(path + "  (wrong size, %d bytes, expected %d)" % [0 if file == null else file.get_length(), int(row["size"])])
	if bad.is_empty():
		_checked(key, cache, count)
	else:
		_shout(bad, bad.size())


func _shout(lines: Array, total: int) -> void :
	printerr("")
	printerr("################ MISSING GAME FILES: %d ################" % total)
	for i in mini(SHOWN, lines.size()):
		printerr("  " + str(lines[i]))
		push_error("Asset check: " + str(lines[i]))
	if lines.size() > SHOWN:
		printerr("  ... and %d more" % (lines.size() - SHOWN))
	printerr("Fix: git lfs install; git lfs pull   (then: python tools/check_assets.py --client)")
	printerr("########################################################")
