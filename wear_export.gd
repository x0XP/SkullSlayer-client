extends RefCounted




static var _pid: = -1
static var _tries: = {}


static func busy() -> bool:
	return _pid > 0 and OS.is_process_running(_pid)



static func _script() -> String:
	return preload("res://asset_path.gd").of("res://").path_join("../tools/extract/wearexport.py").simplify_path()


static func can_export() -> bool:
	return not OS.has_feature("web") and FileAccess.file_exists(_script())



static func gave_up(id: int) -> bool:
	if not can_export():
		return true
	return int(_tries.get(id, 0)) >= 3 and not busy()



static func start(id: int, path: String) -> bool:
	if not can_export() or busy() or int(_tries.get(id, 0)) >= 3:
		return false
	_tries[id] = int(_tries.get(id, 0)) + 1
	_pid = OS.create_process("python", [_script(), str(id), path])
	return true
