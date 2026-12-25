extends RefCounted






static var path: = "user://friend_notes.cfg"
const LIMIT: = 128
const ICON: = "res://assets/ui/sprites/friend_note.png"

static var account: = ""
static var _cfg: ConfigFile
static var _icon: Texture2D


static func _file() -> ConfigFile:
	if _cfg == null:
		_cfg = ConfigFile.new()
		_cfg.load(path)
	return _cfg


static func _key(name: String) -> String:
	return name.strip_edges().replace(" ", "_").to_lower()


static func note_of(name: String) -> String:
	if account == "":
		return ""
	return str(_file().get_value(_key(account), _key(name), ""))




static func set_note(name: String, note: String) -> void :
	if account == "":
		return
	var cfg: = _file()
	var clean: = RegEx.create_from_string("<[^>]*>").sub(note, "", true).strip_edges().left(LIMIT)
	if clean == "":
		if cfg.has_section_key(_key(account), _key(name)):
			cfg.erase_section_key(_key(account), _key(name))
	else:
		cfg.set_value(_key(account), _key(name), clean)
	cfg.save(path)



static func rename_account(to: String) -> void :
	var cfg: = _file()
	if account != "" and _key(account) != _key(to) and cfg.has_section(_key(account)):
		for k in cfg.get_section_keys(_key(account)):
			cfg.set_value(_key(to), k, cfg.get_value(_key(account), k))
		cfg.erase_section(_key(account))
		cfg.save(path)
	account = to


static func icon() -> Texture2D:
	if _icon == null:
		var img: = Image.load_from_file(preload("res://asset_path.gd").of(ICON))
		_icon = ImageTexture.create_from_image(img) if img != null else null
	return _icon



class Row extends Control:
	var note: = ""

	func _make_custom_tooltip(for_text: String) -> Object:
		if note == "":
			return null
		return preload("res://skin_tooltip.gd").tip(note, Color(0, 0, 0, 0), 180.0 * preload("res://ui_scale.gd").s if note.length() > 30 else 0.0)
