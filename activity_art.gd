extends RefCounted

const Bundle: = preload("res://asset_bundle.gd")
static var _textures: = {}
static func texture(key: String, place: = false) -> Texture2D:
	var folder: = "places" if place else "activities"
	var cache_key: = folder + ":" + key
	if not _textures.has(cache_key):
		var path: = "res://assets/ui/%s/%s.png" % [folder, key]

		var later: ImageTexture = preload("res://web_files.gd").picture(path) if OS.has_feature("web") else null
		var image: = Bundle.image(path) if later == null else null
		_textures[cache_key] = later if later != null else (ImageTexture.create_from_image(image) if image != null else null)
		if _textures[cache_key] != null:
			_textures[cache_key].set_meta("art", true)
	return _textures[cache_key]
