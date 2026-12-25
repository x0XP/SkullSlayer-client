extends RefCounted



static var _cache: = {}


static func get_font(kind: String) -> Font:
	if _cache.has(kind):
		return _cache[kind]
	var f: = FontFile.new()
	f.load_bitmap_font(preload("res://asset_path.gd").of("res://assets/ui/fonts/%s.fnt" % kind))
	f.allow_system_fallback = false
	_cache[kind] = f
	return f




static func get_scaled(kind: String) -> Font:
	var key: = kind + "_scaled"
	if _cache.has(key):
		return _cache[key]
	var f: = FontFile.new()
	f.load_bitmap_font(preload("res://asset_path.gd").of("res://assets/ui/fonts/%s.fnt" % kind))
	f.allow_system_fallback = false
	f.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_ENABLED
	_cache[key] = f
	return f



static var large: = false



static func snap(px: float) -> int:
	return maxi(24, int(round(px * 1.2 / 8.0)) * 8) + (8 if large else 0)




static func hud(l: Control, px: int, col: Color) -> void :
	l.add_theme_font_override("font", get_font("b12") if px <= 16 else get_scaled("b12"))
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	resize(l, px)


static func resize(l: Control, px: int) -> void :
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_constant_override("shadow_offset_x", maxi(1, px / 16))
	l.add_theme_constant_override("shadow_offset_y", maxi(1, px / 16))
