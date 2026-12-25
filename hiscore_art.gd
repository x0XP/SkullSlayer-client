extends RefCounted




const Bundle: = preload("res://asset_bundle.gd")

static var _tex: = {}
static var _names: = {}




static func icon(parent: Control, tex: Texture2D, rect: Rect2) -> TextureRect:
	var t: = TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = rect.position
	t.size = rect.size
	parent.add_child(t)
	return t




static func boss(key: String, title: String, px: int) -> Texture2D:
	var id: = "boss:%s:%s:%d" % [key, title, px]
	if _tex.has(id):
		return _tex[id]
	if _names.is_empty():
		var raw = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/activities/sources.json"))
		if raw is Dictionary:
			for k in raw:
				_names[str(raw[k].get("name", "")).to_lower()] = k
	if OS.has_feature("web"):

		var shrink: = func(im: Image) -> Image:
			var f: = float(px) / maxf(im.get_width(), im.get_height())
			im.resize(maxi(1, roundi(im.get_width() * f)), maxi(1, roundi(im.get_height() * f)), Image.INTERPOLATE_LANCZOS)
			return im
		var later: ImageTexture = preload("res://web_files.gd").picture("res://assets/ui/activities/%s.png" % key, shrink) if key != "" else null
		if later == null and _names.has(title.to_lower()):
			later = preload("res://web_files.gd").picture("res://assets/ui/activities/%s.png" % str(_names[title.to_lower()]), shrink)
		if later != null:
			_tex[id] = later
			return later
	var img: Image = Bundle.image("res://assets/ui/activities/%s.png" % key) if key != "" else null
	if img == null and _names.has(title.to_lower()):
		img = Bundle.image("res://assets/ui/activities/%s.png" % str(_names[title.to_lower()]))
	var tex: Texture2D = null
	if img != null:
		var s: = float(px) / maxf(img.get_width(), img.get_height())
		img.resize(maxi(1, roundi(img.get_width() * s)), maxi(1, roundi(img.get_height() * s)), Image.INTERPOLATE_LANCZOS)
		tex = ImageTexture.create_from_image(img)
	else:
		tex = sprite("headicons_pk_0")
	_tex[id] = tex
	return tex



static func sprite(name: String) -> Texture2D:
	return preload("res://osrs_window.gd").sprite(name)



static func skill(file: String) -> Texture2D:
	var id: = "skill:" + file
	if not _tex.has(id):
		var img: = Bundle.image("res://assets/ui/%s.png" % (file if file == "total_level" else "skill_" + file))
		_tex[id] = ImageTexture.create_from_image(img) if img != null else null
	return _tex[id]
