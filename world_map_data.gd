extends RefCounted



const Bundle: = preload("res://asset_bundle.gd")
const DIR: = "res://assets/worldmap/"
const KEEP: = 220

static var meta: = {}
static var have: = {}
static var beyond: = {}
static var icons_on: = {}
static var spawns: Array = []
static var overview: Texture2D
static var _tex: = {}
static var _used: Array[Vector2i] = []
static var _icon: = {}



static func load_map() -> bool:
	if not meta.is_empty():
		return true
	var path: = preload("res://asset_path.gd").of(DIR + "map.json")
	if not FileAccess.file_exists(path):
		push_warning("world map: %s is missing (run tools/extract/worldmap.py)" % path)
		return false
	meta = JSON.parse_string(FileAccess.get_file_as_string(path))


	var docks = JSON.parse_string(Bundle.text("res://assets/sailing_map/docks.json"))
	if docks is Array:
		for dock in docks:
			var caption: = "%s (%s)" % [dock["name"], "Mooring point" if dock["mooring_point"] else "Sailing dock"]
			meta["icons"].append([dock["x"], dock["y"], - int(dock["sprite"]) - 1, caption])
	for sq in meta["squares"]:
		have[Vector2i(int(sq[0]), int(sq[1]))] = true
	var under = JSON.parse_string(Bundle.text(DIR + "under.json"))
	if under is Dictionary:
		for sq in under["squares"]:
			beyond[Vector2i(int(sq[0]), int(sq[1]))] = true
		meta["icons"].append_array(under["icons"])
	var mobs = JSON.parse_string(Bundle.text(DIR + "spawns.json"))
	if mobs is Array:
		spawns = mobs
	for ic in meta["icons"]:
		var k: = Vector2i(floori(float(ic[0]) / 64.0), floori(float(ic[1]) / 64.0))
		if not icons_on.has(k):
			icons_on[k] = []
		icons_on[k].append(ic)


	var img: = Bundle.image(DIR + "overview.png")
	if img == null:
		push_warning("world map: overview.png could not be read")
		return true
	img.generate_mipmaps()
	overview = ImageTexture.create_from_image(img)
	return true



static func square(k: Vector2i, can_load: bool) -> Texture2D:
	if _tex.has(k):
		_used.erase(k)
		_used.append(k)
		return _tex[k]
	if not can_load or not shown(k):
		return null
	var img: = Bundle.image(DIR + ("sq_under/%d_%d.png" if beyond.has(k) else "sq/%d_%d.png") % [k.x, k.y])
	_tex[k] = ImageTexture.create_from_image(img) if img != null else null
	_used.append(k)
	while _used.size() > KEEP:
		_tex.erase(_used.pop_front())
	return _tex[k]




static var _small: = {}

static func small(k: Vector2i, can_load: bool) -> Texture2D:
	if _small.has(k) or not can_load or not beyond.has(k):
		return _small.get(k)
	var img: = Bundle.image(DIR + "sq_under/%d_%d.png" % [k.x, k.y])
	if img != null:
		img.resize(64, 64, Image.INTERPOLATE_BILINEAR)
		img.generate_mipmaps()
	_small[k] = ImageTexture.create_from_image(img) if img != null else null
	return _small[k]


static func small_loaded(k: Vector2i) -> bool:
	return _small.has(k)



static func shown(k: Vector2i) -> bool:
	return have.has(k) or beyond.has(k)


static func loaded(k: Vector2i) -> bool:
	return _tex.has(k)


static func icon(frame: int) -> Texture2D:
	if not _icon.has(frame):
		var path: = "res://assets/sailing_map/dock_%d.png" % ( - frame - 1) if frame < 0 else "res://assets/ui/sprites/mapfunction_%d.png" % frame
		var img: = Bundle.image(path)
		_icon[frame] = ImageTexture.create_from_image(img) if img != null else null
	return _icon[frame]
