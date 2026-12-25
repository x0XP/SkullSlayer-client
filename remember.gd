extends RefCounted




const PATH: = "user://view.cfg"

static var _cf: ConfigFile = null


static func _file() -> ConfigFile:
	if _cf == null:
		_cf = ConfigFile.new()
		_cf.load(PATH)
	return _cf


static func value(key: String, default: Variant) -> Variant:
	var v: Variant = _file().get_value("remember", key, default)
	return v if typeof(v) == typeof(default) else default


static func keep(key: String, v: Variant) -> void :
	var cf: = _file()
	if cf.has_section_key("remember", key) and cf.get_value("remember", key) == v:
		return
	var disk: = ConfigFile.new()
	disk.load(PATH)
	disk.set_value("remember", key, v)
	disk.save(PATH)
	cf.set_value("remember", key, v)
