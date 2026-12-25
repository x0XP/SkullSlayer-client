extends RefCounted








const INDEX: = "res://assets/bundles.json"
const DIR: = "res://assets/bundles/"

static var _index = null
static var scratch: = ""
static var _mutex: = Mutex.new()


static func _rel(path: String) -> String:
	var i: = path.rfind("/assets/")
	if i >= 0:
		return path.substr(i + 8)

	return path.substr(7) if path.begins_with("assets/") else path


static func _idx() -> Dictionary:
	if _mutex == null:
		_mutex = Mutex.new()

	_mutex.lock()
	if _index == null:
		var t: = FileAccess.get_file_as_string(scratch + "/bundles.json" if scratch != "" else preload("res://asset_path.gd").of(INDEX))
		var d = JSON.parse_string(t) if t != "" else null
		_index = d if d is Dictionary else {}
	var out: Dictionary = _index
	_mutex.unlock()
	return out



static func bundled(path: String) -> bool:
	return _idx().has(_rel(path))



static func has(path: String) -> bool:
	return bundled(path) or FileAccess.file_exists(_loose(path))



static func names_in(dir: String) -> PackedStringArray:
	var prefix: = _rel(dir).trim_suffix("/") + "/"
	var out: = PackedStringArray()
	for k in _idx():
		var rel: = String(k)
		if rel.begins_with(prefix) and rel.find("/", prefix.length()) < 0:
			out.append(rel.substr(prefix.length()))
	return out



static func bytes(path: String) -> PackedByteArray:
	var at = _idx().get(_rel(path))
	if at is Array:
		var bundle: = scratch + "/bundles/%d.bin" % int(at[0]) if scratch != "" else preload("res://asset_path.gd").of(DIR + "%d.bin" % int(at[0]))
		var f: = FileAccess.open(bundle, FileAccess.READ)
		if f != null:
			f.seek(int(at[1]))
			return f.get_buffer(int(at[2]))
	var p: = _loose(path)
	return FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else PackedByteArray()




static func joined(path: String) -> PackedByteArray:
	var p: = _loose(path)
	if FileAccess.file_exists(p):
		return FileAccess.get_file_as_bytes(p)
	var out: = PackedByteArray()
	var i: = 0
	while FileAccess.file_exists(p + ".p%03d" % i):
		out.append_array(FileAccess.get_file_as_bytes(p + ".p%03d" % i))
		i += 1
	return out



static func joined_range(path: String, offset: int, count: int) -> PackedByteArray:
	var p: = _loose(path)
	var out: = PackedByteArray()
	var i: = -1
	var at: = offset
	var left: = count
	while left > 0:
		var part: = p if i < 0 else p + ".p%03d" % i
		i += 1
		if i == 0 and not FileAccess.file_exists(part):
			continue
		if not FileAccess.file_exists(part):
			break
		var f: = FileAccess.open(part, FileAccess.READ)
		if f == null:
			break
		var size: = f.get_length()
		if at < size:
			f.seek(at)
			var got: = f.get_buffer(mini(left, size - at))
			out.append_array(got)
			left -= got.size()
			at = 0
		else:
			at -= size
		if i == 0 and left > 0:
			break
	return out


static func text(path: String) -> String:
	return inflated(bytes(path)).get_string_from_utf8()





static func inflated(b: PackedByteArray) -> PackedByteArray:
	if b.size() > 2 and b[0] == 120 and b[1] == 218:
		var out: = b.decompress_dynamic(-1, FileAccess.COMPRESSION_DEFLATE)
		return out if not out.is_empty() else b
	return b



static func image(path: String) -> Image:
	var b: = bytes(path)
	if b.is_empty():
		return null
	var img: = Image.new()
	var err: = img.load_png_from_buffer(b) if path.ends_with(".png") else img.load_webp_from_buffer(b)
	return img if err == OK else null


static func _loose(path: String) -> String:
	return path if not path.begins_with("res://") else preload("res://asset_path.gd").of(path)
